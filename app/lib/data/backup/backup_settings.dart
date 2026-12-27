import 'dart:convert';
import 'dart:io';

import 'package:pvpnass/data/backup/backup_cipher.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/settings/site_selector_profiles.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/domain/settings/season_calendar.dart';
import 'package:pvpnass/domain/settings/server_sort.dart';
import 'package:pvpnass/domain/settings/studio_fields.dart';

/// Только переносимые параметры. Новые ключи приложения не попадают в
/// архив автоматически. В частности, пароли, фоновые проверки, автозапуск,
/// порты и настройки службы остаются у своего устройства.
abstract final class BackupSettings {
  static const Set<String> _switches = {
    'ui.haptics',
    'ui.motion',
    'ui.reduceTransparency',
    'ui.swipeFolders',
    'ui.amoled',
    'ui.dynamicAccent',
    SeasonCalendar.motionKey,
    'ui.hiddenHome',
    'ui.keepExpanded',
    'ui.filterNetwork',
    'ui.filterQuota',
    'ui.activeOutbounds',
    'ui.showSpeed',
    'ui.showCheck',
    'ui.compactPower',
    'ui.unpinPower',
    'ui.inlineServers',
    'ui.memory',
    ProbeSettings.showTime,
    'subs.notify',
    'subs.allowDuplicates',
    'vpn.blockAds',
    'vpn.blockUdp',
    'vpn.routeOnly',
    'vpn.confirmSwitch',
    'vpn.detectDomains',
    'vpn.defaultDirect',
    'vpn.customRouting',
    'vpn.fragment',
    'vpn.mux',
    'vpn.restoreSwitch',
    'vpn.useProfileRules',
    'dns.useProfile',
    'dns.resolveServer',
  };
  static const Map<String, List<String>> _choices = {
    'ui.glass': ['auto', 'low', 'balanced', 'high'],
    'ui.listDensity': ['compact', 'medium', 'regular', 'large'],
    ProbeSettings.display: ProbeSettings.displays,
    'android.mode': ['all', 'allow', 'deny'],
    'vpn.lan': ['auto', 'proxy', 'direct'],
    'vpn.ipType': ['auto', 'ipv4', 'ipv6'],
    ProbeSettings.mode: ProbeSettings.modes,
    ProbeSettings.method: ProbeSettings.methods,
    ProbeSettings.service: ProbeSettings.services,
  };
  static const Set<String> _other = {
    ...LinkTuning.keys,
    'ui.language',
    SeasonCalendar.modeKey,
    SeasonCalendar.levelKey,
    SeasonCalendar.skipKey,
    'subs.interval',
    'subs.timeout',
    'ui.theme',
    'ui.font',
    'ui.daySchedule',
    'ui.tabOrder',
    'ui.hiddenTabs',
    'ui.themeFavorites',
    'ui.studio',
    'ui.themes',
    'ui.buttons',
    'ui.themeCycle',
    'ui.serverFolders',
    'vpn.directProcesses',
    'android.apps',
    'dns.direct',
    'dns.remote',
    'dns.query',
    'vpn.routing',
    'vpn.resolveRoutes',
    'vpn.idleTimeout',
    ServerSort.key,
    ProbeSettings.samples,
    ProbeSettings.timeout,
    SiteSelector.key,
    SelectorProfiles.key,
    SelectorPolicies.key,
    SubscriptionRepository.selectedNodeKey,
  };
  static final _sort = RegExp(r'^ui\.sort\.([1-9][0-9]{0,17})$');
  static const Set<String> _artwork = StudioFields.images;
  static final _picture = RegExp(r'^[0-9a-f]{64}$');
  static final _name = RegExp(r'^[^\x00-\x1f]{1,256}$');

  static bool contains(String key) =>
      _switches.contains(key) ||
      _choices.containsKey(key) ||
      _other.contains(key) ||
      ProviderOptions.idFor(key) != null ||
      _sort.hasMatch(key);

  static bool _validDns(String value) {
    if (InternetAddress.tryParse(value) != null) return true;
    final uri = Uri.tryParse(value);
    return uri != null &&
        {'https', 'tls', 'udp', 'tcp'}.contains(uri.scheme) &&
        uri.host.isNotEmpty &&
        !value.contains(RegExp(r'\s')) &&
        !uri.hasFragment &&
        (!uri.hasPort || (uri.port > 0 && uri.port <= 65535)) &&
        uri.userInfo.isEmpty;
  }

  static bool _validList(String value, int limit, RegExp pattern) {
    final parts = value.split('\n');
    return parts.length <= limit &&
        parts.every((e) => e.trim().isEmpty || pattern.hasMatch(e.trim()));
  }

  static bool _validOption(String key, String value) {
    if (key == ProbeSettings.method) return ProbeSettings.validMethod(value);
    if (LinkTuning.keys.contains(key)) return LinkTuning.valid(key, value);
    if (_switches.contains(key)) return value == 'on' || value == 'off';
    if (_choices.containsKey(key)) return _choices[key]!.contains(value);
    bool name(List<Enum> options) => options.any((item) => item.name == value);
    bool range(int low, int high) {
      final n = int.tryParse(value);
      return n != null && n >= low && n <= high && n.toString() == value;
    }

    return switch (key) {
      'ui.language' => name(LanguagePreference.values),
      SeasonCalendar.modeKey =>
        value == 'auto' || value == 'off' || name(DecorScene.values),
      SeasonCalendar.levelKey => name(DecorLevel.values),
      SeasonCalendar.skipKey =>
        value.isEmpty ||
            value.length <= 512 &&
                value
                    .split(',')
                    .every((scene) => DecorScene.parse(scene)?.holiday == true),
      'subs.interval' => ProviderOptions.valid(key, value),
      'subs.timeout' => value.isEmpty || ProviderOptions.valid(key, value),
      'ui.theme' => name(ThemePreference.values),
      'ui.font' => range(85, 130),
      'ui.daySchedule' => _schedule(value),
      'ui.tabOrder' || 'ui.hiddenTabs' =>
        value.isEmpty ||
            value.length <= 2048 &&
                value
                    .split(',')
                    .every((e) => RegExp(r'^[0-9]{1,4}$').hasMatch(e)),
      'ui.themeFavorites' => _strings(
        value,
      ).entries.every((e) => _name.hasMatch(e.key) && e.value == 'on'),
      'vpn.directProcesses' => _validList(
        value,
        128,
        RegExp(r'^[\w .-]{1,120}$'),
      ),
      'android.apps' => _validList(
        value,
        8192,
        RegExp(r'^[a-zA-Z0-9_.]{1,255}$'),
      ),
      'dns.direct' => value.length <= 8192 && _validDns(value),
      'dns.remote' =>
        value.length <= 65536 &&
            value.trim().isNotEmpty &&
            value
                .split('\n')
                .every((e) => e.trim().isEmpty || _validDns(e.trim())),
      'dns.query' => name(DnsQueryStrategy.values),
      'vpn.routing' => name(RoutingPreset.values),
      'vpn.resolveRoutes' => name(RouteResolution.values),
      'vpn.idleTimeout' => value.isEmpty || range(30, 3600),
      ServerSort.key => ServerSort.parse(value) != null,
      ProbeSettings.samples =>
        ProbeSettings.counts.map((n) => '$n').contains(value),
      ProbeSettings.timeout => range(1, 20),
      _ => false,
    };
  }

  static bool _schedule(String raw) {
    final value = readSchedule(raw);
    return raw == '${value.day},${value.night}';
  }

  static Map<String, String> _strings(String raw) =>
      Map<String, String>.from(jsonDecode(raw) as Map<String, Object?>);

  /// Подписки и серверы после восстановления получают новые id.
  /// Ни одна старая привязка не должна попасть на случайный другой сервер.
  static Map<String, String> map(
    Map<String, String> values, {
    required Map<int, int> subscriptions,
    required Map<int, int> servers,
    required Set<int> selectorTargets,
    required Map<String, bool> pictures,
    Map<String, String>? imageIds,
    bool exporting = false,
  }) {
    final result = <String, String>{};
    final assigned = <String>{};
    String style(String raw) {
      final data = _strings(raw);
      for (final entry in data.entries.toList()) {
        final key = entry.key;
        final value = entry.value;
        if (_artwork.contains(key)) {
          if (!_picture.hasMatch(value)) throw BackupIssue.invalid;
          pictures[value] = pictures[value] == true || key == 'wallpaper';
          if (imageIds != null) data[key] = imageIds[value]!;
        } else if (!StudioFields.valid(key, value)) {
          throw BackupIssue.invalid;
        }
      }
      if (data['background'] == 'photo' && !data.containsKey('wallpaper')) {
        throw BackupIssue.invalid;
      }
      return jsonEncode(data);
    }

    String routes(String raw) => SiteSelector.encode(
      SiteSelector.decode(raw).map((rule) {
        final id = rule.target;
        if (id == null) return rule;
        if (!selectorTargets.contains(id)) throw BackupIssue.invalid;
        return SiteSelector.parse(
          rule.name,
          servers[id],
          rule.entries,
          enabled: rule.enabled,
        );
      }).toList(),
    );

    for (final entry in values.entries) {
      final key = entry.key;
      final value = entry.value;
      if (exporting &&
          key == ProbeSettings.service &&
          !ProbeSettings.services.contains(value)) {
        // Произвольный адрес проверки сети может быть приватным.
        continue;
      }
      if (!contains(key)) {
        if (exporting) continue;
        throw BackupIssue.invalid;
      }
      final provider = ProviderOptions.idFor(key);
      if (provider != null) {
        final id = subscriptions[provider];
        if (id == null && exporting) continue;
        if (id == null) throw BackupIssue.invalid;
        final Map<String, String> values;
        try {
          values = ProviderOptions.decodeChecked(value);
        } on FormatException {
          throw BackupIssue.invalid;
        }
        final safe = ProviderOptions.portable(values);
        if (safe[ProviderOptions.profile] case final name?) assigned.add(name);
        if (!exporting && values.length != safe.length) {
          throw BackupIssue.invalid;
        }
        if (safe.isNotEmpty) {
          result[ProviderOptions.key(id)] = ProviderOptions.encode(safe);
        }
        continue;
      }
      final match = _sort.firstMatch(key);
      if (match != null) {
        final id = subscriptions[int.parse(match[1]!)];
        if (id == null && exporting) continue;
        if (id == null || ServerSort.parse(value) == null) {
          throw BackupIssue.invalid;
        }
        result[ServerSort.forSubscription(id)] = value;
        continue;
      }
      switch (key) {
        case SubscriptionRepository.selectedNodeKey:
          final id = servers[int.tryParse(value)];
          if (id == null && exporting) continue;
          if (id == null) throw BackupIssue.invalid;
          result[key] = id.toString();
        case 'ui.serverFolders':
          final source = jsonDecode(value) as Map<String, Object?>;
          final folders = <String, List<int>>{};
          for (final folder in source.entries) {
            if (!_name.hasMatch(folder.key)) throw BackupIssue.invalid;
            final ids = <int>{};
            for (final item in folder.value! as List<Object?>) {
              final id = servers[item! as int];
              // После обновления подписки старые записи могли исчезнуть.
              if (id == null && exporting) continue;
              if (id == null) throw BackupIssue.invalid;
              ids.add(id);
            }
            folders[folder.key] = ids.toList();
          }
          result[key] = jsonEncode(folders);
        case SiteSelector.key:
          result[key] = routes(value);
        case SelectorProfiles.key:
          result[key] = jsonEncode(
            SelectorProfiles.read(value).map((k, v) => MapEntry(k, routes(v))),
          );
        case SelectorPolicies.key:
          final profiles = SelectorProfiles.read(values[SelectorProfiles.key]);
          final policies = SelectorPolicies.decode(value);
          if (!policies.keys.every(profiles.containsKey)) {
            throw BackupIssue.invalid;
          }
          result[key] = SelectorPolicies.encode(policies);
        case 'ui.studio':
          result[key] = style(value);
        case 'ui.themeCycle':
          final pair = _strings(value);
          if (pair.length != 2 ||
              !pair.containsKey('day') ||
              !pair.containsKey('night')) {
            throw BackupIssue.invalid;
          }
          result[key] = jsonEncode(pair.map((k, v) => MapEntry(k, style(v))));
        case 'ui.themes':
        case 'ui.buttons':
          final saved = _strings(value);
          if (!saved.keys.every(_name.hasMatch)) throw BackupIssue.invalid;
          result[key] = jsonEncode(saved.map((k, v) => MapEntry(k, style(v))));
        default:
          if (!_validOption(key, value)) throw BackupIssue.invalid;
          result[key] = value;
      }
    }
    if (result['android.mode'] == 'allow' &&
        (result['android.apps'] ?? '').trim().isEmpty) {
      throw BackupIssue.invalid;
    }
    if (assigned.isNotEmpty) {
      final saved = SelectorProfiles.read(result[SelectorProfiles.key]);
      if (assigned.any(
        (name) =>
            !saved.containsKey(name) ||
            SiteSelector.decode(saved[name]).isEmpty,
      )) {
        throw BackupIssue.invalid;
      }
    }
    return result;
  }
}
