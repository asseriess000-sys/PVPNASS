import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/vpn/network_type.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/network_filter.dart';
import 'package:pvpnass/features/home/vpn_error_text.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

String _variant(
  AppLocalizations l,
  AndroidReserveProfiles profiles,
  ServerNodeRow row,
) {
  final mode = profiles.usesJson(row)
      ? l.routeProfile
      : AndroidReserveProfiles.containsJson(row)
      ? l.routeApp
      : l.profileLink;
  return '${row.protocol.toUpperCase()} · $mode';
}

class AndroidReservePanel extends ConsumerStatefulWidget {
  const AndroidReservePanel({
    required this.data,
    required this.refresh,
    super.key,
  });

  final Map<Object?, Object?> data;
  final VoidCallback refresh;

  @override
  ConsumerState<AndroidReservePanel> createState() =>
      _AndroidReservePanelState();
}

class _AndroidReservePanelState extends ConsumerState<AndroidReservePanel> {
  bool _busy = false;

  Future<void> _cancel(AndroidVpnEngine engine, int revision) async {
    if (_busy) return;
    setState(() => _busy = true);
    final success = await engine.cancelSessionSwitch(revision);
    if (!mounted) return;
    _busy = false;
    if (!success) notice(context, AppLocalizations.of(context).pickOutdated);
    widget.refresh();
  }

  Future<void> _choose(
    AndroidVpnEngine engine,
    AndroidReserveAnchor anchor,
    ServerNodeRow source,
    List<ServerNodeRow> rows,
    AndroidReserveProfiles profiles,
  ) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    if (!profiles.matchesSession(source)) {
      notice(context, l.pickOutdated);
      return;
    }
    // Предупреждения only Mobile / only Wi-Fi учитываем независимо от того,
    // включено ли скрытие строк в основном списке.
    final wifi = NetworkFilter(
      network: const NetworkType(NetworkKind.wifi),
      byNetwork: true,
    );
    final mobile = NetworkFilter(
      network: const NetworkType(NetworkKind.cellular),
      byNetwork: true,
    );
    final options = profiles
        .candidates(source, rows)
        .where((row) => !wifi.hides(row))
        .toList();
    if (options.isEmpty) {
      notice(context, l.reserveEmpty);
      return;
    }
    setState(() => _busy = true);
    try {
      final target = await showDialog<ServerNodeRow>(
        context: context,
        builder: (_) => _ReservePicker(options, profiles),
      );
      if (!mounted || target == null) return;
      final consent = await showDialog<_Triggers>(
        context: context,
        builder: (_) => _ReserveConsent(
          source: source,
          target: target,
          variant: _variant(l, profiles, target),
          wifiOnly: mobile.hides(target),
        ),
      );
      if (!mounted || consent == null) return;
      final error = await engine.armSessionSwitch(
        anchor: anchor,
        source: source,
        target: target,
        profiles: profiles,
        wifiMinutes: consent.minutes,
        recover: consent.recover,
      );
      if (!mounted) return;
      if (error != null) {
        notice(
          context,
          vpnErrorText(l, error, 'android'),
          kind: NoticeKind.error,
        );
      }
      widget.refresh();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final engine = ref.watch(vpnEngineProvider);
    final data = widget.data;
    final available = data['available'] == true;
    final armed = data['targetId'] is int;
    final preference = ref.watch(optionProvider('vpn.useProfileRules'));
    final profiles = AndroidReserveProfiles(
      preferJson: preference.value != 'off',
      runningProfile: engine is AndroidVpnEngine ? engine.profileRules : null,
    );
    final rows = available || armed
        ? ref.watch(serverListProvider).value ?? const <ServerNodeRow>[]
        : const <ServerNodeRow>[];
    final source = rows.where((row) => row.id == data['node']).firstOrNull;
    final target = source == null
        ? null
        : rows
              .where(
                (row) =>
                    row.id == data['targetId'] &&
                    profiles.compatible(source, row),
              )
              .firstOrNull;
    VoidCallback? select;
    VoidCallback? cancel;
    final revision = data['revision'];
    final session = data['sessionSeq'];
    final epoch = data['stopEpoch'];
    if (engine is AndroidVpnEngine && revision is int) {
      if (armed) {
        cancel = () => _cancel(engine, revision);
      } else if (available &&
          preference.hasValue &&
          !preference.hasError &&
          source != null &&
          source.subscriptionId != null &&
          session is int &&
          epoch is int) {
        final anchor = (
          source: source.id,
          session: session,
          epoch: epoch,
          revision: revision,
        );
        select = () => _choose(engine, anchor, source, rows, profiles);
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OptionHelp(
          title: l.reserveTitle,
          message: l.reserveHelp,
          child: ListTile(
            key: const Key('reserve-open'),
            title: Text(l.reserveTitle),
            subtitle: Text(
              armed
                  ? [
                      target?.name ?? l.reservePending,
                      if (target != null) _variant(l, profiles, target),
                      if (data['wifiMinutes'] case final int minutes
                          when minutes > 0)
                        '${l.reserveWifi} · ${l.statsMinutes(minutes)}',
                      if (data['recover'] == true) l.reserveRecovery,
                    ].join('\n')
                  : select == null
                  ? l.reserveDisabled
                  : l.reserveOff,
            ),
            onTap: _busy ? null : select,
          ),
        ),
        if (armed)
          TextButton(
            key: const Key('reserve-cancel'),
            onPressed: _busy ? null : cancel,
            child: Text(l.reserveCancel),
          ),
      ],
    );
  }
}

class _ReservePicker extends StatefulWidget {
  const _ReservePicker(this.rows, this.profiles);
  final List<ServerNodeRow> rows;
  final AndroidReserveProfiles profiles;

  @override
  State<_ReservePicker> createState() => _ReservePickerState();
}

class _ReservePickerState extends State<_ReservePicker> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rows = query.isEmpty
        ? widget.rows
        : widget.rows
              .where((row) => row.name.toLowerCase().contains(query))
              .toList();
    return SurfaceDialog(
      child: CustomScrollView(
        shrinkWrap: true,
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l.chooseServer,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      const CloseButton(),
                    ],
                  ),
                  if (widget.rows.length > 6)
                    TextField(
                      decoration: InputDecoration(labelText: l.searchServers),
                      autocorrect: false,
                      enableSuggestions: false,
                      onChanged: (value) =>
                          setState(() => query = value.trim().toLowerCase()),
                    ),
                  if (rows.isEmpty) Text(l.noResults),
                ],
              ),
            ),
          ),
          SliverList.builder(
            itemCount: rows.length,
            itemBuilder: (context, index) {
              final row = rows[index];
              return ListTile(
                title: Text(row.name),
                subtitle: Text(_variant(l, widget.profiles, row)),
                onTap: () => Navigator.pop(context, row),
              );
            },
          ),
        ],
      ),
    );
  }
}

typedef _Triggers = ({int minutes, bool recover});

class _ReserveConsent extends StatefulWidget {
  const _ReserveConsent({
    required this.source,
    required this.target,
    required this.variant,
    required this.wifiOnly,
  });
  final ServerNodeRow source;
  final ServerNodeRow target;
  final String variant;
  final bool wifiOnly;

  @override
  State<_ReserveConsent> createState() => _ReserveConsentState();
}

class _ReserveConsentState extends State<_ReserveConsent> {
  bool wifi = false;
  bool recover = false;
  int minutes = 1;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SurfaceAlert(
      title: Text(l.reserveConsent),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${widget.source.name} → ${widget.target.name}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(widget.variant),
          const SizedBox(height: 8),
          Text(l.reserveDuration),
          OptionHelp(
            title: l.reserveWifi,
            message: l.reserveWifiHelp,
            child: SwitchListTile(
              key: const Key('reserve-wifi'),
              title: Text(l.reserveWifi),
              value: wifi,
              onChanged: (next) => setState(() => wifi = next),
            ),
          ),
          if (wifi) ...[
            OptionHelpLabel(
              title: '${l.reserveDelay} · ${l.statsMinutes(minutes)}',
              message: l.reserveDelayHelp,
            ),
            Slider(
              key: const Key('reserve-delay'),
              min: 1,
              max: 20,
              divisions: 19,
              value: minutes.toDouble(),
              label: l.statsMinutes(minutes),
              semanticFormatterCallback: (v) => l.statsMinutes(v.round()),
              onChanged: (next) => setState(() => minutes = next.round()),
            ),
          ],
          OptionHelp(
            title: l.reserveRecovery,
            message: l.reserveRecoveryHelp,
            child: SwitchListTile(
              key: const Key('reserve-recover'),
              title: Text(l.reserveRecovery),
              value: recover,
              subtitle: widget.wifiOnly ? Text(l.reserveWifiOnly) : null,
              onChanged: widget.wifiOnly
                  ? null
                  : (next) => setState(() => recover = next),
            ),
          ),
          Text(l.reserveEffect),
        ],
      ),
      actions: [
        TextButton(
          key: const Key('reserve-dismiss'),
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          key: const Key('reserve-arm'),
          onPressed: wifi || recover
              ? () => Navigator.pop(context, (
                  minutes: wifi ? minutes : 0,
                  recover: recover,
                ))
              : null,
          child: Text(l.reserveArm),
        ),
      ],
    );
  }
}
