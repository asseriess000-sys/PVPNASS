import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/data/settings/provider_defaults.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/settings/site_selector_profiles.dart';
import 'package:pvpnass/data/subscription/provider_extras.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/domain/settings/server_sort.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/server_name.dart';
import 'package:pvpnass/features/settings/selectors.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';
import 'package:pvpnass/ui/widgets/private_display.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

part 'provider_defaults_panel.dart';
part 'provider_history_dialog.dart';
part 'provider_route_picker.dart';

Future<void> openProviderOptions(
  BuildContext context,
  SubscriptionRow source,
) => Navigator.push<void>(
  context,
  MaterialPageRoute(builder: (_) => ProviderOptionsScreen(source)),
);

class ProviderOptionsScreen extends ConsumerStatefulWidget {
  const ProviderOptionsScreen(this.source, {super.key});
  final SubscriptionRow source;

  @override
  ConsumerState<ProviderOptionsScreen> createState() => _ProviderOptionsState();
}

class _ProviderOptionsState extends ConsumerState<ProviderOptionsScreen> {
  late final Stream<Map<String, String>> settings;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    settings = ProviderOptions.watch(
      ref.read(appDatabaseProvider),
      widget.source.id,
    );
  }

  Future<void> save(
    Map<String, String> before,
    Map<String, String> next, {
    bool reset = false,
    bool inspect = false,
  }) async {
    if (busy) return;
    final l = AppLocalizations.of(context);
    final id = widget.source.id;
    final previous = ProviderOptions.decode(before[ProviderOptions.key(id)]);
    bool enabling(String field, {bool enabled = false}) {
      final fallback = before[field] ?? (enabled ? 'on' : 'off');
      return (previous[field] ?? fallback) == 'off' &&
          (next[field] ?? fallback) == 'on';
    }

    final auto = enabling('vpn.autoConnect');
    final name = next[ProviderOptions.profile];
    final leaving = name == null && previous[ProviderOptions.profile] != null;
    final active =
        (next[SelectorPolicies.enabledKey] ??
            before[SelectorPolicies.enabledKey]) !=
        'off';
    ProviderRouteReview? reviewed;
    var directGroup = false;
    final global =
        name == null &&
        active &&
        (reset ||
            leaving ||
            enabling(SelectorPolicies.enabledKey, enabled: true));
    try {
      if (name != null &&
          active &&
          (inspect ||
              previous[ProviderOptions.profile] != name ||
              previous[SelectorPolicies.enabledKey] !=
                  next[SelectorPolicies.enabledKey])) {
        reviewed = await ProviderRoutes.review(
          ref.read(appDatabaseProvider),
          before,
          name,
        );
        if (!mounted ||
            !await _confirmRoute(context, before, reviewed) ||
            !mounted ||
            busy) {
          return;
        }
      } else if (global) {
        directGroup = _hasDirect(SiteSelector.decode(before[SiteSelector.key]));
      }
    } on FormatException {
      if (mounted) {
        notice(context, l.providerOptionsProfileStale, kind: NoticeKind.error);
      }
      return;
    } on Object {
      if (mounted) notice(context, l.storageFailed, kind: NoticeKind.error);
      return;
    }
    final direct = global && before[SelectorPolicies.directKey] == 'on';
    if (reset || auto || direct || directGroup || leaving) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => SurfaceAlert(
          title: Text(
            reset
                ? l.providerOptionsReset
                : auto
                ? l.providerOptionsStartConfirm
                : leaving
                ? l.providerOptionsProfileLeave
                : direct
                ? l.routingConfirmDirect
                : l.routingEnableLocal,
          ),
          content: Text(
            [
              if (reset) l.providerOptionsResetHint,
              if (!reset && leaving) l.providerOptionsProfileLeaveHint,
              if (auto) l.providerOptionsStartHint,
              if (direct) l.routingImportBypass,
              if (directGroup) l.providerOptionsProfileDirect,
              if (reset &&
                  Theme.of(context).platform == TargetPlatform.android &&
                  (enabling('subs.pingRefresh') || enabling('subs.pingStart')))
                l.providerTestHelp,
            ].join('\n\n'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              key: const Key('provider-confirm'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(reset ? l.providerOptionsReset : l.saveAction),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true || busy) return;
    }
    setState(() => busy = true);
    try {
      if (Platform.isAndroid &&
          enabling('subs.notify') &&
          !(await Permission.notification.request()).isGranted &&
          mounted) {
        notice(context, l.providerDisabledAlerts);
      }
      if (!mounted) return;
      await ProviderOptions.save(
        ref.read(appDatabaseProvider),
        widget.source,
        previous: before[ProviderOptions.key(id)],
        expected: before,
        overrides: next,
        reviewed: reviewed,
        invalidateProfile: () async {
          if (Platform.isAndroid) {
            await AndroidVpnEngine.channel.invokeMethod<void>('clearProfile');
          }
        },
      );
      if (mounted && reset) {
        notice(context, l.providerOptionsResetDone, kind: NoticeKind.success);
      } else if (mounted && reviewed != null) {
        notice(context, l.selApplied, kind: NoticeKind.success);
      }
    } on FormatException {
      if (mounted) {
        notice(context, l.providerOptionsConflict, kind: NoticeKind.error);
      }
    } on Object {
      if (mounted) notice(context, l.storageFailed, kind: NoticeKind.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rows = ref.watch(subscriptionsProvider);
    final subscription = rows.value
        ?.where(
          (r) =>
              r.id == widget.source.id &&
              r.urlSecretKey == widget.source.urlSecretKey,
        )
        .firstOrNull;
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: Text(l.providerOptionsTitle)),
        body: GlowBackground(
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: StreamBuilder<Map<String, String>>(
                  stream: settings,
                  builder: (context, state) {
                    if (state.hasError || rows.hasError) {
                      return Center(child: Text(l.storageFailed));
                    }
                    if (!state.hasData || !rows.hasValue) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (subscription == null) {
                      return Center(child: Text(l.subGone));
                    }
                    return content(subscription, state.requireData);
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget content(SubscriptionRow source, Map<String, String> global) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final raw = global[ProviderOptions.key(source.id)];
    final android = theme.platform == TargetPlatform.android;
    var damaged = false;
    Map<String, String> own;
    try {
      own = ProviderOptions.decodeChecked(raw);
    } on FormatException {
      damaged = true;
      own = {};
    }

    Future<void> change(String key, String value) =>
        save(global, {...own, key: value}..removeWhere((_, v) => v.isEmpty));

    Widget hint(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Text(text, style: theme.textTheme.bodySmall),
    );

    String inherited(String value) => l.providerOptionsInherited(value);
    String local(String value) => l.providerOptionsLocal(value);

    Widget toggle(
      String field,
      String title,
      String help, {
      bool enabled = false,
    }) {
      final stored = own[field] ?? '';
      final effective = own[field] ?? global[field] ?? (enabled ? 'on' : 'off');
      final label = effective == 'on' ? l.previewOn : l.previewOff;
      return Padding(
        key: ValueKey('provider-option-$field'),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OptionHelpLabel(
              title: title,
              message: help,
              style: theme.textTheme.titleSmall,
            ),
            Text(
              stored.isEmpty ? inherited(label) : local(label),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              children: [
                for (final option in {
                  '': l.providerOptionsCommon,
                  'on': l.previewOn,
                  'off': l.previewOff,
                }.entries)
                  ChoiceChip(
                    key: ValueKey('provider-$field-${option.key}'),
                    label: Text(
                      option.value,
                      semanticsLabel: [title, option.value].join(' · '),
                    ),
                    selected: stored == option.key,
                    onSelected: busy
                        ? null
                        : (selected) async {
                            if (selected) await change(field, option.key);
                          },
                  ),
              ],
            ),
          ],
        ),
      );
    }

    Widget choice(
      String field,
      String title,
      String help,
      Map<String, String> values,
      String fallback, {
      String? custom,
      String? inputTitle,
      String Function(String value)? format,
      bool multiline = false,
    }) {
      final value = own[field];
      final defaultValue = global[field] ?? fallback;
      String describe(String entry) =>
          values[entry] ?? format?.call(entry) ?? entry;
      final inheritedLabel = inherited(describe(defaultValue));
      return OptionHelp(
        title: title,
        message: help,
        child: ListTile(
          key: ValueKey('provider-option-$field'),
          title: Text(title),
          subtitle: Text(
            value == null ? inheritedLabel : local(describe(value)),
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: busy
              ? null
              : () async {
                  final selected = await showDialog<String>(
                    context: context,
                    builder: (context) => SurfaceChoices(
                      title: Text(title),
                      children: [
                        for (final option in {
                          '': inheritedLabel,
                          ...values,
                        }.entries)
                          ListTile(
                            key: ValueKey('provider-$field-${option.key}'),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 6,
                            ),
                            title: Text(option.value),
                            selected: option.key == (value ?? ''),
                            trailing: option.key == (value ?? '')
                                ? const Icon(Icons.check_circle_outline)
                                : null,
                            onTap: () => Navigator.pop(context, option.key),
                          ),
                        if (custom != null)
                          ListTile(
                            key: ValueKey('provider-$field-custom'),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 6,
                            ),
                            title: Text(custom),
                            selected:
                                value != null && !values.containsKey(value),
                            trailing: const Icon(Icons.edit_outlined),
                            onTap: () => Navigator.pop(context, 'custom'),
                          ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(
                              MaterialLocalizations.of(context)
                                  .cancelButtonLabel,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                  if (!mounted || selected == null) return;
                  var result = selected;
                  if (selected == 'custom') {
                    final initial = value ?? defaultValue;
                    final current =
                        field == 'subs.interval' &&
                                int.tryParse(initial) == null ||
                            field == ProbeSettings.service &&
                                !ProbeSettings.validTarget(initial)
                        ? ''
                        : initial;
                    final text = await editText(
                      context,
                      inputTitle ?? title,
                      current,
                      multiline: multiline,
                      valid: (text) =>
                          text.isEmpty ||
                          (field != 'subs.interval' ||
                                  int.tryParse(text) != null) &&
                              (field != ProbeSettings.service ||
                                  ProbeSettings.validTarget(text)) &&
                              ProviderOptions.valid(
                                field,
                                text.replaceAll('\r\n', '\n'),
                              ),
                    );
                    if (!mounted || text == null) return;
                    result = text.replaceAll('\r\n', '\n');
                  }
                  await change(field, result);
                },
        ),
      );
    }

    Widget section(
      String name,
      IconData icon,
      String title,
      List<Widget> children,
    ) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Frost(
        child: ExpansionTile(
          key: PageStorageKey('provider-section-$name'),
          initiallyExpanded: name == 'updates',
          shape: const Border(),
          collapsedShape: const Border(),
          leading: Icon(icon, color: theme.colorScheme.secondary),
          title: Text(title, style: theme.textTheme.titleMedium),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          childrenPadding: const EdgeInsets.only(bottom: 6),
          children: [
            const Divider(height: 1),
            const SizedBox(height: 6),
            ...children,
          ],
        ),
      ),
    );

    final method =
        own[ProbeSettings.method] ?? global[ProbeSettings.method] ?? 'GET';
    final estimate = android && method == ProbeSettings.httpEstimate;
    final http = method == 'GET' || method == 'HEAD' || estimate;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 38),
      children: [
        Frost(
          padding: const EdgeInsets.all(16),
          highlight: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                source.name,
                style: theme.textTheme.titleLarge,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                l.subNumber(source.id.toString()),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Text(damaged ? l.providerOptionsDamaged : l.providerOptionsHelp),
              if (global[ProviderOptions.detachedKey(source.id)] == 'on')
                Text(
                  l.providerOptionsProfileDetached,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              if (!damaged) Text(l.providerOptionsCount(own.length)),
              if (raw != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    key: const Key('provider-reset'),
                    onPressed: busy
                        ? null
                        : () => save(global, {}, reset: true),
                    child: Text(l.providerOptionsReset),
                  ),
                ),
              if (busy) const LinearProgressIndicator(),
            ],
          ),
        ),
        if (!damaged) ...[
          section('updates', Icons.sync_rounded, l.updateSettings, [
            if (android && !damaged)
              _DefaultChoices(source, global, own, blocked: busy),
            choice(
              'subs.interval',
              l.intervalLabel,
              l.tipInterval,
              {
                'auto': l.providerDefault,
                'off': l.refreshOff,
                '30m': l.providerOptionsHalf,
                for (final n in [1, 2, 3, 4, 6, 8, 12, 24, 48, 72, 168])
                  '$n': l.intervalHours(n),
              },
              'auto',
              custom: l.providerOptionsByHours,
              inputTitle: l.providerOptionsInterval,
              format: (v) => l.intervalHours(int.tryParse(v) ?? 12),
            ),
            hint(l.providerOptionsIntervalHelp),
            toggle('subs.startup', l.providerOnStart, l.tipRefreshStart),
            toggle('subs.notify', l.providerNotice, l.tipSubscriptionNotices),
            if (android)
              OptionHelp(
                title: l.providerHistoryTitle,
                message: l.providerHistoryHint,
                child: ListTile(
                  key: const Key('provider-history'),
                  title: Text(l.providerHistoryTitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: busy
                      ? null
                      : () => showPrivateDialog<void>(
                          context: context,
                          builder: (_) => _HistoryDialog(source),
                        ),
                ),
              ),
            choice(
              'subs.timeout',
              l.timeoutRequest,
              l.tipTimeout,
              {
                for (final n in [5, 10, 15, 20, 30, 45, 60])
                  '$n': l.pingSeconds(n),
              },
              '',
              custom: l.providerOptionsCustomTimeout,
              inputTitle: l.providerOptionsTimeout,
              format: (v) => int.tryParse(v) == null
                  ? l.providerOptionsTimeoutDefault
                  : l.pingSeconds(int.parse(v)),
            ),
            hint(l.timeoutRequestHint),
          ]),
          section(
            'start',
            Icons.power_settings_new_rounded,
            l.connectionSettings,
            [
              hint(l.startRulesHint),
              toggle('vpn.autoConnect', l.autoConnect, l.tipAutoConnect),
              choice(
                'vpn.startChoice',
                l.startChoice,
                android ? l.androidChoiceHelp : l.tipStartChoice,
                {
                  'last': l.startLast,
                  'fastest': l.startFastest,
                  'random': l.startRandom,
                },
                'last',
              ),
              hint(android ? l.androidChoiceHint : l.startChoiceHint),
            ],
          ),
          section('ping', Icons.speed_rounded, l.pingSettings, [
            choice(
              ProbeSettings.method,
              l.pingMethod,
              android ? l.tipAndroidPingMethod : l.tipPingMethod,
              {
                'GET': l.methodGet,
                'HEAD': l.methodHead,
                'TCP': l.methodTcp,
                'ICMP': l.methodIcmp,
                if (android) ProbeSettings.httpEstimate: l.methodHttpEstimate,
              },
              'GET',
            ),
            if (estimate) hint(l.pingEstimateHint),
            if (http) ...[
              choice(
                ProbeSettings.service,
                l.pingService,
                l.tipPingService,
                {
                  'google': l.serviceGoogle,
                  'cloudflare': l.serviceCloudflare,
                  'apple': l.serviceApple,
                },
                'google',
                custom: l.pingAddress,
                format: (v) =>
                    l.providerOptionsHost(Uri.tryParse(v)?.host ?? ''),
              ),
              hint(l.pingAddressHint),
            ] else
              hint(l.pingDirectHint),
            choice(ProbeSettings.display, l.pingDisplay, l.tipPingDisplay, {
              'time': l.pingDigits,
              'bars': l.pingBars,
              'both': l.pingCombined,
              'dot': l.pingDot,
              'check': l.pingV2Check,
            }, 'time'),
            if ((own[ProbeSettings.display] ?? global[ProbeSettings.display]) ==
                'check')
              hint(l.pingV2CheckHint),
            toggle(ProbeSettings.showTime, l.pingV2ShowTime, l.tipPingTime),
            hint(l.pingV2Hint),
            if (android) ...[
              toggle('subs.pingStart', l.providerTestStart, l.tipTestStart),
              toggle(
                'subs.pingRefresh',
                l.providerTestRefresh,
                l.tipTestRefresh,
              ),
              hint(l.providerTestHelp),
            ],
            hint(l.pingHint),
          ]),
          section('routes', Icons.alt_route_rounded, l.providerOptionsRemote, [
            hint(l.providerOptionsRemoteHint),
            _RoutePicker(
              settings: global,
              selected: own[ProviderOptions.profile],
              paused:
                  (own[SelectorPolicies.enabledKey] ??
                      global[SelectorPolicies.enabledKey]) ==
                  'off',
              busy: busy,
              choose: (name) async {
                final next = {...own};
                if (name.isEmpty) {
                  next
                    ..remove(ProviderOptions.profile)
                    ..remove(SelectorPolicies.enabledKey);
                } else {
                  next[ProviderOptions.profile] = name;
                  next[SelectorPolicies.enabledKey] = 'on';
                }
                await save(global, next, inspect: true);
              },
            ),
            toggle(
              'vpn.customRouting',
              l.routingEnableLocal,
              l.tipLocalRules,
              enabled: true,
            ),
            if ((own[SelectorPolicies.enabledKey] ??
                    global[SelectorPolicies.enabledKey]) ==
                'off')
              hint(l.routingPaused),
            choice(
              'dns.remote',
              l.vpnDns,
              l.tipRemoteDns,
              {
                const DnsOptions().remote.join('\n'):
                    l.providerOptionsDnsPreset,
                const DnsOptions().remote.first: '${l.serviceCloudflare} · DoH',
                const DnsOptions().remote.last: '${l.serviceGoogle} · DoH',
                'https://9.9.9.9/dns-query': 'Quad9 · DoH',
                '8.8.8.8': '${l.serviceGoogle} · UDP',
                '1.1.1.1': '${l.serviceCloudflare} · UDP',
              },
              const DnsOptions().remote.join('\n'),
              custom: l.providerOptionsCustomDns,
              inputTitle: l.providerOptionsDnsTitle,
              multiline: true,
              format: (v) {
                final names = v.split('\n');
                final first = names.first.trim();
                final host = Uri.tryParse(first)?.host;
                final label = host == null || host.isEmpty ? first : host;
                return names.length == 1
                    ? label
                    : '$label · ${l.providerOptionsDnsCount(names.length)}';
              },
            ),
            hint(l.providerOptionsDnsHint),
            hint(l.dnsWarning),
          ]),
          section('appearance', Icons.palette_outlined, l.appearance, [
            toggle('ui.hiddenHome', l.providerOptionsHide, l.tipHiddenHome),
            hint(l.providerOptionsHideHint),
            toggle('ui.keepExpanded', l.providerOptionsExpand, l.tipExpanded),
            hint(l.providerOptionsExpandHint),
            toggle('ui.compactPower', l.providerOptionsCompact, l.tipPowerSize),
          ]),
        ],
      ],
    );
  }
}
