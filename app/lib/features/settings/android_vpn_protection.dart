import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

enum _Protection { off, always, locked }

Future<_Protection?> _readProtection() async {
  try {
    final flags = await AndroidVpnEngine.channel
        .invokeMapMethod<String, bool>('vpnProtection')
        .timeout(const Duration(seconds: 3));
    // Устаревший или неполный снимок не подтверждает блокировку.
    return switch ((flags?['alwaysOn'], flags?['lockdown'])) {
      (false, false) => _Protection.off,
      (true, false) => _Protection.always,
      (true, true) => _Protection.locked,
      _ => null,
    };
  } on Object {
    return null;
  }
}

class AndroidVpnProtectionTile extends StatefulWidget {
  const AndroidVpnProtectionTile({
    required this.connected,
    required this.onTap,
    super.key,
  });

  final bool connected;
  final VoidCallback onTap;

  @override
  State<AndroidVpnProtectionTile> createState() => _ProtectionTileState();
}

class _ProtectionTileState extends State<AndroidVpnProtectionTile>
    with WidgetsBindingObserver {
  Future<_Protection?>? status;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.connected) status = _readProtection();
  }

  @override
  void didUpdateWidget(AndroidVpnProtectionTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.connected != widget.connected) {
      status = widget.connected ? _readProtection() : null;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // После возврата из системных настроек состояние могло измениться,
    // даже если само VPN-соединение не прерывалось.
    if (state == AppLifecycleState.resumed && widget.connected) {
      setState(() {
        status = _readProtection();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListTile(
      title: Text(l.sysVpn),
      subtitle: FutureBuilder<_Protection?>(
        future: status,
        builder: (context, snapshot) {
          // Пока новая проверка не завершена, скрываем старый результат.
          final current = snapshot.connectionState == ConnectionState.done
              ? snapshot.data
              : null;
          return Text(switch (current) {
            _Protection.off => l.androidProtectionOff,
            _Protection.always => l.androidProtectionAlways,
            _Protection.locked => [
              l.androidProtectionLocked,
              l.androidProtectionWarning,
            ].join('\n'),
            null => l.androidProtectionUnknown,
          });
        },
      ),
      trailing: const Icon(Icons.open_in_new),
      onTap: widget.onTap,
    );
  }
}
