import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/glass_controls.dart';
import 'package:pvpnass/ui/widgets/private_display.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

class ProxyAccessButton extends StatelessWidget {
  const ProxyAccessButton({super.key});

  @override
  Widget build(BuildContext context) => TextButton.icon(
    key: const Key('proxy-access'),
    onPressed: () =>
        showDialog<void>(context: context, builder: (_) => const _Access()),
    icon: const Icon(Icons.key_outlined, size: 18),
    label: Text(AppLocalizations.of(context).proxyDetails),
  );
}

class _Access extends ConsumerStatefulWidget {
  const _Access();
  @override
  ConsumerState<_Access> createState() => _AccessState();
}

class _AccessState extends ConsumerState<_Access> with WidgetsBindingObserver {
  final peer = TextEditingController();
  final gateway = TextEditingController();
  static const MethodChannel channel = AndroidVpnEngine.channel;
  Map<String, Object?>? access;
  Map<String, Object?>? wifi;
  bool revealed = false;
  bool hotspot = false;
  bool busy = true;
  String? error;
  Timer? timer;
  int epoch = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(load());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Не оставляем пароль открытым при переходе в другую программу.
    if (state == AppLifecycleState.resumed) {
      unawaited(load());
    } else {
      ++epoch;
      timer?.cancel();
      setState(() {
        access = null;
        wifi = null;
        busy = true;
        revealed = false;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ++epoch;
    timer?.cancel();
    peer.dispose();
    gateway.dispose();
    super.dispose();
  }

  Future<void> load({bool? enable}) async {
    final token = ++epoch;
    final confirmed = access?['session'];
    timer?.cancel();
    if (enable != null) {
      setState(() {
        busy = true;
        revealed = false;
      });
    }
    try {
      final local = await channel.invokeMapMethod<String, Object?>(
        'proxyAccess',
      );
      if (!mounted || token != epoch) return;
      final remote = local == null
          ? null
          : await channel.invokeMapMethod<String, Object?>(
              enable == null ? 'proxyShareInfo' : 'proxyShare',
              enable == null
                  ? null
                  : {
                      'enabled': enable,
                      if (enable) 'session': confirmed,
                      if (enable) 'peer': peer.text.trim(),
                      if (enable && hotspot) 'gateway': gateway.text.trim(),
                    },
            );
      if (!mounted || token != epoch) return;
      setState(() {
        if (confirmed != local?['session']) revealed = false;
        access = local;
        wifi = remote != null && remote.isNotEmpty ? remote : null;
        if (wifi != null) hotspot = wifi!['hotspot'] == true;
        error = null;
        busy = false;
      });
      if (wifi != null) timer = Timer(const Duration(seconds: 4), load);
    } on Object catch (e) {
      if (!mounted || token != epoch) return;
      setState(() {
        revealed = false;
        error = e is PlatformException ? e.code : 'unknown';
        busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final engine = ref.watch(vpnEngineProvider);
    ref.listen(sessionProvider.select((s) => s.value?.phase), (previous, next) {
      if (next != VpnPhase.connected) {
        ++epoch;
        timer?.cancel();
        setState(() {
          access = null;
          wifi = null;
          revealed = false;
          busy = false;
        });
      } else if (previous != null) {
        unawaited(load());
      }
    });
    final phase =
        ref.watch(sessionProvider.select((s) => s.value?.phase)) ??
        engine.current.phase;
    final local = access;
    final remote = wifi;
    final active =
        engine is AndroidVpnEngine &&
        engine.hasLocalProxy &&
        phase == VpnPhase.connected;
    Widget endpoint(String host, Map<String, Object?> data) {
      final socks = data['socksPort'] as int?;
      final http = data['httpPort'] as int?;
      if (socks == null || socks == 0) {
        return http != null && http > 0
            ? SelectableText(l.nativeHttpEndpoint(host, http))
            : Text(l.proxyNotRunning);
      }
      return SelectableText(
        http == null || http == 0
            ? l.nativeSingleEndpoint(host, socks)
            : l.proxyEndpoint(host, socks, http),
      );
    }

    final username = local?['user'] as String?;
    final password = local?['password'] as String?;
    final httpUser = local?['httpUser'] as String?;
    final httpPassword = local?['httpPassword'] as String?;
    final separate =
        username != null &&
        httpUser != null &&
        (username != httpUser || password != httpPassword);
    final allowedPeer = remote?['peer'] as String?;
    final seconds = remote?['seconds'] as int?;
    final invalidPeer = error == 'peer';
    final title = Theme.of(context).textTheme.titleSmall;
    return PrivateDisplay(
      active: revealed,
      child: SurfaceAlert(
        title: Text(l.proxyDetails),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!active || (!busy && local == null && error == null))
              Text(l.proxyNotRunning)
            else if (local != null) ...[
              Text(l.proxyLocal, style: title),
              endpoint('127.0.0.1', local),
              TextButton.icon(
                key: const Key('proxy-reveal'),
                icon: Icon(
                  revealed
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: () => setState(() => revealed = !revealed),
                label: Text(revealed ? l.proxyMask : l.proxySecret),
              ),
              if (revealed)
                for (final (label, user, pass) in [
                  if (username != null && password != null)
                    (l.proxySocks, username, password),
                  if (httpUser != null &&
                      httpPassword != null &&
                      (username == null || separate))
                    (l.proxyHttp, httpUser, httpPassword),
                ]) ...[
                  if (separate) Text(label, style: title),
                  Text(l.proxyLogin),
                  SelectableText(user),
                  Text(l.proxyPassword),
                  SelectableText(pass),
                ],
              const Divider(height: 24),
              Text(l.nativeShareKind, style: title),
              if (remote != null) ...[
                Text(hotspot ? l.nativeHotspot : l.proxyWifi),
                endpoint(remote['host']! as String, remote),
                if (allowedPeer != null) Text(l.proxyTrustedPeer(allowedPeer)),
                if (seconds != null)
                  Text(
                    l.nativeShareTime(
                      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
                    ),
                  ),
                OutlinedButton(
                  key: const Key('native-stop-share'),
                  onPressed: busy ? null : () => load(enable: false),
                  child: Text(l.proxyDisable),
                ),
              ] else ...[
                OptionHelp(
                  title: l.nativeHotspot,
                  message: l.nativeHotspotHint,
                  child: GlassSwitch(
                    key: const Key('native-hotspot'),
                    title: Text(l.nativeHotspot),
                    value: hotspot,
                    onChanged: busy
                        ? null
                        : (v) => setState(() {
                            hotspot = v;
                            error = null;
                            peer.clear();
                            gateway.clear();
                          }),
                  ),
                ),
                if (hotspot) ...[
                  Text(l.nativeHotspotHint),
                  const SizedBox(height: 10),
                  OptionHelp(
                    title: l.nativeGateway,
                    message: l.tipGateway,
                    child: TextField(
                      key: const Key('native-gateway'),
                      controller: gateway,
                      autocorrect: false,
                      readOnly: busy,
                      enableSuggestions: false,
                      decoration: InputDecoration(labelText: l.nativeGateway),
                    ),
                  ),
                  const SizedBox(height: 12),
                ] else
                  Text(l.proxyWifi, style: title),
                Text(l.proxyLimit),
                OptionHelp(
                  title: l.proxyPeer,
                  message: l.tipProxyPeer,
                  child: TextField(
                    key: const Key('native-peer'),
                    controller: peer,
                    autocorrect: false,
                    readOnly: busy,
                    enableSuggestions: false,
                    keyboardType: TextInputType.text,
                    decoration: InputDecoration(labelText: l.proxyPeer),
                  ),
                ),
                OutlinedButton(
                  key: const Key('native-share'),
                  onPressed: busy ? null : () => load(enable: true),
                  child: Text(l.proxyEnable),
                ),
              ],
            ],
            if (busy) const LinearProgressIndicator(),
            if (error != null)
              Text(
                invalidPeer
                    ? l.proxyInvalidPeer
                    : remote == null && local != null
                    ? hotspot
                          ? l.nativeHotspotError
                          : l.proxyWifiError
                    : l.proxyLoad,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).closeButtonLabel),
          ),
        ],
      ),
    );
  }
}
