part of 'provider_options.dart';

/// Образец для единственного диалога. Содержимое строк серверов нужно
/// только до подтверждения. Ссылки не попадают в настройки или подписи.
final class ProviderRouteReview {
  const ProviderRouteReview._(
    this.name,
    this._encoded,
    this.policy,
    this.groups,
    this.targets,
  );
  final String name;
  final String _encoded;
  final SelectorPolicy policy;
  final List<SiteSelector> groups;
  final Map<int, ServerNodeRow> targets;

  Future<void> verify(AppDatabase db) async {
    final current = ProviderRoutes.read({
      for (final k in [SelectorProfiles.key, SelectorPolicies.key])
        if (await db.settingsDao.get(k) case final String raw) k: raw,
    }, name);
    if (current.encoded != _encoded || current.policy != policy) {
      throw const FormatException();
    }
    final fresh = await ProviderRoutes._targets(db, groups);
    for (final item in fresh.entries) {
      final before = targets[item.key];
      if (before == null ||
          before.rawSource != item.value.rawSource ||
          before.name != item.value.name ||
          before.subscriptionId != item.value.subscriptionId) {
        throw const FormatException();
      }
    }
  }
}

abstract final class ProviderRoutes {
  static final _emptyGroups = RegExp(r'^\s*\[\s*\]\s*$');

  static Map<String, String> paused(Map<String, String> values) => {
    ...values,
    SelectorPolicies.enabledKey: 'off',
    SelectorPolicies.directKey: 'off',
    SiteSelector.key: '[]',
  };

  static ({String encoded, SelectorPolicy policy}) read(
    Map<String, String> settings,
    String name,
  ) {
    final saved = SelectorProfiles.read(settings[SelectorProfiles.key]);
    final entry = saved[name];
    if (entry == null || entry.isEmpty || _emptyGroups.hasMatch(entry)) {
      throw const FormatException();
    }
    final policy =
        SelectorPolicies.decode(settings[SelectorPolicies.key])[name] ??
        SelectorPolicies.fallback;
    return (encoded: entry, policy: policy);
  }

  static Future<Map<int, ServerNodeRow>> _targets(
    AppDatabase db,
    List<SiteSelector> groups,
  ) async {
    final ids = groups.map((g) => g.target).whereType<int>().toSet();
    if (ids.isEmpty) return {};
    final targets = await (db.select(
      db.serverNodes,
    )..where((n) => n.id.isIn(ids))).get();
    if (targets.length != ids.length ||
        targets.any((row) => selectorEndpoint(row) == null)) {
      throw const FormatException();
    }
    return {for (final row in targets) row.id: row};
  }

  static Future<ProviderRouteReview> review(
    AppDatabase db,
    Map<String, String> settings,
    String name,
  ) async {
    final snapshot = read(settings, name);
    final groups = SiteSelector.decode(snapshot.encoded);
    if (groups.isEmpty || groups.any((g) => g.enabled && g.missingCategory)) {
      throw const FormatException();
    }
    return ProviderRouteReview._(
      name,
      snapshot.encoded,
      snapshot.policy,
      List.unmodifiable(groups),
      Map.unmodifiable(await _targets(db, groups)),
    );
  }

  static Future<void> clearDelays(AppDatabase db, int id) async {
    await (db.update(
      db.serverNodes,
    )..where((n) => n.subscriptionId.equals(id))).write(
      const ServerNodesCompanion(
        lastDelayMs: Value(null),
        lastDelayAt: Value(null),
      ),
    );
  }

  /// Снимок для предупреждения перед перезаписью или удалением набора.
  /// Проверяем идентификаторы и названия, а не только их количество.
  static Future<Map<int, String>> bound(AppDatabase db, {String? name}) async {
    final rows = await (db.select(
      db.appSettings,
    )..where((s) => s.key.like('subs.provider.%'))).get();
    final result = <int, String>{};
    for (final row in rows) {
      final id = ProviderOptions.idFor(row.key);
      if (id == null) continue;
      final assigned = ProviderOptions.decode(
        row.value,
      )[ProviderOptions.profile];
      if (assigned != null && (name == null || name == assigned)) {
        result[id] = assigned;
      }
    }
    return result;
  }

  /// Вызывается в той же транзакции, что и изменение профиля.
  static Future<void> detachConfirmed(
    AppDatabase db,
    Map<int, String> confirmed, {
    required Future<void> Function()? invalidateProfile,
    String? name,
  }) async {
    final assigned = await bound(db, name: name);
    if (!mapEquals(assigned, confirmed)) throw const FormatException();
    if (assigned.isEmpty) return;
    if (invalidateProfile == null) throw const FormatException();
    await _pause(db, assigned.keys);
    await invalidateProfile();
  }

  static Future<void> _pause(AppDatabase db, Iterable<int> ids) async {
    for (final id in ids) {
      final key = ProviderOptions.key(id);
      final prefs = ProviderOptions.decodeChecked(await db.settingsDao.get(key))
        ..remove(ProviderOptions.profile)
        ..[SelectorPolicies.enabledKey] = 'off';
      await db.settingsDao.put(key, ProviderOptions.encode(prefs));
      await db.settingsDao.put(ProviderOptions.detachedKey(id), 'on');
      await clearDelays(db, id);
      db.serverNodesDao.invalidateMeasurements(id);
    }
  }

  /// До фиксации обновления сравниваем только связанные наборы и только
  /// изменившиеся адреса. Старая ссылка не переходит к новому серверу.
  static Future<void> targetsChanged(
    AppDatabase db,
    Set<int> ids, {
    Future<void> Function()? invalidateProfile,
  }) async {
    final affected = await affectedBy(db, ids);
    if (affected.isEmpty) return;
    await _pause(db, affected.keys);
    await invalidateProfile?.call();
  }

  /// Предпросмотр смены адреса и сама синхронизация учитывают одни
  /// и те же привязки, включая ссылки на серверы из другой подписки.
  static Future<Map<int, String>> affectedBy(
    AppDatabase db,
    Set<int> ids,
  ) async {
    if (ids.isEmpty) return {};
    final assigned = await bound(db);
    if (assigned.isEmpty) return {};
    final affected = <String>{};
    try {
      final saved = SelectorProfiles.read(
        await db.settingsDao.get(SelectorProfiles.key),
      );
      for (final name in assigned.values.toSet()) {
        try {
          final groups = SiteSelector.decode(saved[name]);
          if (groups.isEmpty || groups.any((g) => ids.contains(g.target))) {
            affected.add(name);
          }
        } on FormatException {
          affected.add(name);
        }
      }
    } on FormatException {
      affected.addAll(assigned.values);
    }
    return {
      for (final item in assigned.entries)
        if (affected.contains(item.value)) item.key: item.value,
    };
  }
}
