import 'dart:convert';

import 'package:pvpnass/data/settings/routing_source.dart';

enum AppListAction { add, replace, invert }

/// Это разбор вручную выбранного фрагмента, отдельный от импорта подписки.
/// Никогда не меняет режим и не получает разрешение на запрос из заголовка.
final class AndroidAppList {
  const AndroidAppList._(this.ids, this.action, this.url);
  factory AndroidAppList.parse(
    String input, {
    required String mode,
    bool external = false,
  }) {
    if (mode != 'allow' && mode != 'deny' ||
        input.length > RoutingSource.packageLimit ||
        utf8.encode(input).length > RoutingSource.packageLimit ||
        RegExp(
          r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F-\x9F\u202A-\u202E\u2066-\u2069]',
        ).hasMatch(input)) {
      throw const FormatException();
    }
    var value = input.replaceFirst(RegExp(r'^\uFEFF'), '').trim();
    var action = AppListAction.add;
    if (value.startsWith(RegExp('#?per-app-proxy-', caseSensitive: false))) {
      // Документ, полученный с сайта, может содержать только сами имена.
      if (external) throw const FormatException();
      String? list;
      final seen = <String>{};
      for (final line in const LineSplitter().convert(value)) {
        if (line.trim().isEmpty) continue;
        final match = _header.firstMatch(line.trim());
        if (match == null) throw const FormatException();
        final key = match[1]!.toLowerCase();
        final item = match[2]!.trim();
        if (!seen.add(key)) throw const FormatException();
        switch (key) {
          case 'enable':
            if (item != '1') throw const FormatException();
          case 'mode':
            final expected = switch (item.toLowerCase()) {
              'on' || 'proxy' => 'allow',
              'bypass' => 'deny',
              _ => throw const FormatException(),
            };
            if (expected != mode) throw const FormatException();
          case 'list':
          case 'list-add':
          case 'list-set':
          case 'list-invert':
            if (list != null) throw const FormatException();
            list = item;
            action = switch (key) {
              'list-set' => AppListAction.replace,
              'list-invert' => AppListAction.invert,
              _ => AppListAction.add,
            };
          default:
            throw const FormatException();
        }
      }
      if (list == null) throw const FormatException();
      value = list;
    }
    if (!external) {
      final url = RoutingSource.packageList(value);
      if (url != null) return AndroidAppList._(const {}, action, url);
    }
    if (value.startsWith('base64:')) {
      final raw = value.substring(7);
      if (!RegExp(r'^[A-Za-z0-9_+/-]+={0,2}$').hasMatch(raw)) {
        throw const FormatException();
      }
      value = utf8.decode(base64Decode(base64.normalize(raw))).trim();
    }
    final result = <String>{};
    final segments = value.split(RegExp(r',|\r\n?|\n'));
    if (segments.length > maxPackages) throw const FormatException();
    for (final segment in segments) {
      final id = segment.trim();
      if (id.isEmpty || id.length > 255 || !_package.hasMatch(id)) {
        throw const FormatException();
      }
      result.add(id);
    }
    if (result.isEmpty) throw const FormatException();
    return AndroidAppList._(Set.unmodifiable(result), action, null);
  }

  final Set<String> ids;
  final AppListAction action;
  final RoutingSource? url;

  static const maxPackages = 512;
  static final _package = RegExp(
    r'^[A-Za-z][A-Za-z0-9_]*(?:\.[A-Za-z][A-Za-z0-9_]*)+$',
  );
  static final _header = RegExp(
    r'^#?per-app-proxy-([a-z-]+):\s*(.+)$',
    caseSensitive: false,
  );

  /// Даже URL, явно открытый пользователем, не может прислать свой режим,
  /// заменить способ объединения или инициировать следующий запрос.
  AndroidAppList withDownload(String body, {required String mode}) {
    if (url == null) throw const FormatException();
    final list = AndroidAppList.parse(body, mode: mode, external: true);
    return AndroidAppList._(list.ids, action, null);
  }

  Set<String> selection(
    AppListAction choice,
    Set<String> installed,
    Set<String> current,
  ) {
    if (url != null ||
        !installed.containsAll(ids) ||
        !installed.containsAll(current)) {
      throw const FormatException();
    }
    return switch (choice) {
      AppListAction.add => current.union(ids),
      AppListAction.replace => Set.of(ids),
      AppListAction.invert => installed.difference(ids),
    };
  }
}
