part of 'routing_import.dart';

/// Совпадение имени позволяет предложить замену. Оно не даёт разрешения
/// менять профиль, его привязки или общие правила.
final class RoutingUpdate {
  const RoutingUpdate._({
    required this.name,
    required this.previous,
    required this.previousPolicy,
    required this.replacement,
    required this.changed,
    required this.policyChanged,
    required this.previousName,
    required this.canApply,
    required this.canStore,
    required this._encoded,
    required this._assigned,
    required this._identities,
  });

  final String name;
  final List<SiteSelector> previous;
  final SelectorPolicy previousPolicy;
  final List<SiteSelector> replacement;
  final List<int> changed;
  final bool policyChanged;
  final String? previousName;
  final bool canApply;
  final bool canStore;
  final String _encoded;
  final Map<int, String> _assigned;
  final Map<int, String> _identities;

  bool get unchanged => changed.isEmpty && !policyChanged;
  int get affected => unchanged ? 0 : _assigned.length;

  static bool _same(SiteSelector a, SiteSelector b) =>
      a.action == b.action &&
      a.enabled == b.enabled &&
      a.target == b.target &&
      a.entries == b.entries;

  static Future<Map<int, String>> _sources(
    AppDatabase db,
    Map<int, String> assigned,
  ) async {
    if (assigned.isEmpty) return const {};
    // Если между просмотром и подтверждением сменили адрес этой же строки,
    // один и тот же id уже представляет другой источник. Ссылку не читаем.
    return {
      for (final source in await db.subscriptionsDao.all())
        if (assigned.containsKey(source.id)) source.id: source.urlSecretKey,
    };
  }

  Future<void> _verify(AppDatabase db) async {
    final actual = await ProviderRoutes.bound(db, name: name);
    if (!mapEquals(actual, _assigned) ||
        !mapEquals(_identities, await _sources(db, actual))) {
      throw RoutingImportIssue.outdated;
    }
  }

  static Future<RoutingUpdate?> _preview(
    AppDatabase db, {
    required RoutingImport source,
    required Map<String, String> saved,
    required Map<String, SelectorPolicy> policies,
    required List<SiteSelector> imported,
    required List<SiteSelector> active,
    required SelectorPolicy policy,
    required String beforeName,
  }) async {
    final desired = source.name?.trim().toLowerCase();
    if (desired == null || desired.isEmpty) return null;
    final name = saved.keys
        .where((v) => v.toLowerCase() == desired)
        .singleOrNull;
    if (name == null) return null;
    final encoded = saved[name]!;
    final List<SiteSelector> original;
    try {
      original = List.unmodifiable(SiteSelector.decode(encoded));
      if (original.isEmpty) return null;
    } on FormatException {
      // Повреждённую запись нельзя перезаписывать без сравнения.
      return null;
    }
    final previousPolicy = policies[name] ?? SelectorPolicies.fallback;
    final changed = <int>[];
    final next = <SiteSelector>[];
    for (var i = 0; i < max(original.length, imported.length); i++) {
      if (i < original.length &&
          i < imported.length &&
          _same(original[i], imported[i])) {
        // Поле имени группы создаётся в языке интерфейса и не входит в
        // формат обмена. При тех же правилах оставляем личное название.
        next.add(original[i]);
      } else {
        changed.add(i);
        if (i < imported.length) next.add(imported[i]);
      }
    }
    final policyChanged = previousPolicy != source.policy;
    final unchanged = changed.isEmpty && !policyChanged;
    final replacement = unchanged ? encoded : SiteSelector.encode(next);
    final after = {...saved, name: replacement};
    final current = SiteSelector.encode(active);
    final preserve =
        active.isNotEmpty &&
        (current != SiteSelector.encode(next) || policy != source.policy) &&
        !after.entries.any(
          (item) =>
              item.value == current &&
              (item.key == name
                      ? source.policy
                      : policies[item.key] ?? SelectorPolicies.fallback) ==
                  policy,
        );
    bool fits() =>
        after.length <= SelectorProfiles.maxProfiles &&
        utf8.encode(jsonEncode(after)).length <= SelectorProfiles.maxBytes;
    final canStore = fits();
    final previousName = preserve
        ? RoutingPlan._available(
            beforeName,
            saved.keys.map((k) => k.toLowerCase()).toSet(),
          )
        : null;
    if (previousName != null) after[previousName] = current;
    final assigned = await ProviderRoutes.bound(db, name: name);
    return RoutingUpdate._(
      name: name,
      encoded: encoded,
      previous: original,
      previousPolicy: previousPolicy,
      replacement: List.unmodifiable(next),
      changed: List.unmodifiable(changed),
      policyChanged: policyChanged,
      previousName: previousName,
      canStore: canStore,
      canApply: canStore && (previousName == null || fits()),
      assigned: Map.unmodifiable(assigned),
      identities: Map.unmodifiable(await _sources(db, assigned)),
    );
  }
}
