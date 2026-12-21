import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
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
  static const MethodChannel channel = AndroidVpnEngine.channel;
  Map<String, Object?>? access;
  Map<String, Object?>? wifi;
  bool revealed = false;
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
    super.dispose();
  }

  Future<void> load({bool? enable}) async {
    final token = ++epoch;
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
                  : {'enabled': enable, if (enable) 'peer': peer.text.trim()},
            );
      if (!mounted || token != epoch) return;
      setState(() {
        if (access?['user'] != local?['user']) revealed = false;
        access = local;
        wifi = remote != null && remote.isNotEmpty ? remote : null;
        error = null;
        busy = false;
      });
      if (wifi != null) timer = Timer(const Duration(seconds: 4), load);
    } on Object catch (e) {
      if (!mounted || token != epoch) return;
      setState(() {
        error = e is PlatformException ? e.code : 'unknown';
        busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final engine = ref.watch(vpnEngineProvider);
    final phase =
        ref.watch(sessionProvider.select((s) => s.value?.phase)) ??
        engine.current.phase;
    final local = access;
    final remote = wifi;
    final active =
        engine is AndroidVpnEngine &&
        engine.sessionMode == 'proxyOnly' &&
        phase == VpnPhase.connected;
    Widget endpoint(String host, Map<String, Object?> data) {
      final socks = data['socksPort']! as int;
      final http = data['httpPort']! as int;
      return SelectableText(l.proxyEndpoint(host, socks, http));
    }

    final username = local?['user'] as String?;
    final password = local?['password'] as String?;
    final allowedPeer = remote?['peer'] as String?;
    final invalidPeer = error == 'peer';
    final title = Theme.of(context).textTheme.titleSmall;
    return SurfaceAlert(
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
            if (revealed && username != null && password != null) ...[
              Text(l.proxyLogin),
              SelectableText(username),
              Text(l.proxyPassword),
              SelectableText(password),
            ],
            const Divider(height: 24),
            Text(l.proxyWifi, style: title),
            if (remote != null) ...[
              endpoint(remote['host']! as String, remote),
              if (allowedPeer != null) Text(l.proxyTrustedPeer(allowedPeer)),
              OutlinedButton(
                onPressed: busy ? null : () => load(enable: false),
                child: Text(l.proxyDisable),
              ),
            ] else ...[
              Text(l.proxyLimit),
              TextField(
                controller: peer,
                autocorrect: false,
                enableSuggestions: false,
                keyboardType: TextInputType.text,
                decoration: InputDecoration(labelText: l.proxyPeer),
              ),
              OutlinedButton(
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
                  ? l.proxyWifiError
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
    );
  }
}
