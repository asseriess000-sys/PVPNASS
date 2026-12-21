import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/vpn/windows/windows_vpn_engine.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/private_display.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

class WindowsProxyAccess extends StatelessWidget {
  const WindowsProxyAccess({super.key});
  @override
  Widget build(BuildContext context) => TextButton.icon(
    key: const Key('windows-proxy-access'),
    onPressed: () => showDialog<void>(
      context: context,
      builder: (_) => const _Credentials(),
    ),
    icon: const Icon(Icons.key_outlined, size: 18),
    label: Text(AppLocalizations.of(context).proxyDetails),
  );
}

class _Credentials extends ConsumerStatefulWidget {
  const _Credentials();
  @override
  ConsumerState<_Credentials> createState() => _CredentialsState();
}

class _CredentialsState extends ConsumerState<_Credentials>
    with WidgetsBindingObserver {
  LocalProxyInbound? revealed;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  void hide() {
    timer?.cancel();
    if (mounted && revealed != null) setState(() => revealed = null);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) hide();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(sessionProvider.select((s) => (s.value?.phase, s.value?.nodeId)));
    final engine = ref.watch(vpnEngineProvider);
    final local = engine is WindowsVpnEngine ? engine.loopback : null;
    final l = AppLocalizations.of(context);
    // Окно предыдущего сеанса не раскрывает новые данные при смене узла.
    final visible = local != null && identical(revealed, local);
    return PrivateDisplay(
      active: visible,
      child: SurfaceAlert(
        title: Text(l.proxyDetails),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (local?.auth == null || local?.httpPort == null)
              Text(l.proxyNotRunning)
            else ...[
              Text(l.proxyLocal),
              SelectableText(
                l.proxyEndpoint('127.0.0.1', local!.socksPort, local.httpPort!),
              ),
              TextButton.icon(
                key: const Key('windows-proxy-reveal'),
                onPressed: () {
                  hide();
                  if (!visible) {
                    setState(() => revealed = local);
                    timer = Timer(const Duration(seconds: 60), hide);
                  }
                },
                icon: Icon(
                  visible
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                label: Text(visible ? l.proxyMask : l.proxySecret),
              ),
              if (visible) ...[
                Text(l.proxyLogin),
                SelectableText(local.auth!.user),
                Text(l.proxyPassword),
                SelectableText(local.auth!.password),
              ],
            ],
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
