import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/vpn/proxy_account.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/glass_controls.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/private_display.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

class ProxyCredentials extends ConsumerStatefulWidget {
  const ProxyCredentials({super.key, this.socks = true, this.http = true});
  final bool socks;
  final bool http;
  @override
  ConsumerState<ProxyCredentials> createState() => _ProxyCredentialsState();
}

class _ProxyCredentialsState extends ConsumerState<ProxyCredentials> {
  bool busy = false;

  Future<void> change(String? mode) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final db = ref.read(appDatabaseProvider);
      final settings = db.settingsDao;
      final secrets = ref.read(secureStoreProvider);
      final previous = ref.read(optionProvider(ProxyAccount.enabled)).value;
      final android = ref.read(vpnEngineProvider) is AndroidVpnEngine;
      String? encoded;
      if (mode == 'on') {
        final result = await showPrivateDialog<LocalAuth>(
          context: context,
          builder: (_) => const _CredentialsEditor(),
        );
        if (!mounted || result == null) return;
        encoded = jsonEncode([result.user, result.password]);
      } else if (android && mode == ProxyAccount.split) {
        final shared = previous == 'on'
            ? await ProxyAccount.read(secrets)
            : null;
        final initial = previous == ProxyAccount.split
            ? await ProxyAccount.readSplit(secrets)
            : (socks: shared, http: shared);
        if (!mounted) return;
        final result = await showDialog<ProxyPair>(
          context: context,
          builder: (_) =>
              _SeparateEditor(initial, socks: widget.socks, http: widget.http),
        );
        if (!mounted || result == null) return;
        encoded = ProxyAccount.encodeSplit(result);
      } else if (previous == ProxyAccount.split) {
        final l = AppLocalizations.of(context);
        final reset = await showDialog<bool>(
          context: context,
          builder: (context) => SurfaceAlert(
            title: Text(l.nativeSeparateProxy),
            content: Text(l.nativeCommonProxyReset),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  MaterialLocalizations.of(context).cancelButtonLabel,
                ),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l.resetValue),
              ),
            ],
          ),
        );
        if (!mounted || reset != true) return;
      }
      if (android) {
        await AndroidVpnEngine.channel.invokeMethod<void>('clearProfile');
      }
      // В базе только режим. Если запись базы не удалась, возвращаем
      // прежнее значение в хранилище ОС вместе с прежним режимом.
      final old = await secrets.read(ProxyAccount.secret);
      var changed = false;
      Future<void> store(String? value) => value == null
          ? secrets.delete(ProxyAccount.secret)
          : secrets.write(ProxyAccount.secret, value);
      try {
        await db.transaction(() async {
          if (await settings.get(ProxyAccount.enabled) != previous) {
            throw const FormatException();
          }
          await store(encoded);
          changed = true;
          if (mode != null) {
            await settings.put(ProxyAccount.enabled, mode);
          } else {
            await settings.remove(ProxyAccount.enabled);
          }
        });
      } on Object {
        if (changed) await store(old);
        rethrow;
      }
    } on Object {
      if (mounted) {
        notice(
          context,
          AppLocalizations.of(context).storageFailed,
          kind: NoticeKind.error,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final mode = ref.watch(optionProvider(ProxyAccount.enabled));
    final manual = mode.value == 'on';
    final android = ref.watch(vpnEngineProvider) is AndroidVpnEngine;
    final separate = android && mode.value == ProxyAccount.split;
    final enabled = !busy && mode.hasValue;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (android && (separate || widget.socks && widget.http))
          OptionHelp(
            title: l.nativeSeparateProxy,
            message: l.tipSeparateAuth,
            child: GlassSwitch(
              key: const Key('proxy-separate'),
              title: Text(l.nativeSeparateProxy),
              value: separate,
              onChanged: enabled
                  ? (value) => change(value ? ProxyAccount.split : null)
                  : null,
            ),
          ),
        if (!separate)
          OptionHelp(
            title: l.manualAccess,
            message: l.tipManualAuth,
            child: GlassSwitch(
              title: Text(l.manualAccess),
              value: manual,
              onChanged: enabled
                  ? (value) => change(value ? 'on' : null)
                  : null,
            ),
          ),
        if (manual || separate)
          OptionHelp(
            title: l.proxyChangeAuth,
            message: l.tipManualAuth,
            child: ListTile(
              title: Text(l.proxyChangeAuth),
              trailing: const Icon(Icons.key_rounded),
              onTap: enabled
                  ? () => change(separate ? ProxyAccount.split : 'on')
                  : null,
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              l.autoAccess,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
      ],
    );
  }
}

class _SeparateEditor extends StatefulWidget {
  const _SeparateEditor(
    this.initial, {
    required this.socks,
    required this.http,
  });
  final ProxyPair initial;
  final bool socks;
  final bool http;
  @override
  State<_SeparateEditor> createState() => _SeparateEditorState();
}

class _SeparateEditorState extends State<_SeparateEditor> {
  late LocalAuth? socks = widget.initial.socks;
  late LocalAuth? http = widget.initial.http;

  Future<void> edit(bool isSocks, {required bool manual}) async {
    final result = manual
        ? await showPrivateDialog<LocalAuth>(
            context: context,
            builder: (_) => const _CredentialsEditor(),
          )
        : null;
    if (!mounted || (manual && result == null)) return;
    setState(() {
      if (isSocks) {
        socks = result;
      } else {
        http = result;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    List<Widget> account(bool isSocks) {
      final manual = (isSocks ? socks : http) != null;
      return [
        OptionHelp(
          title: isSocks ? l.nativeSocksManual : l.nativeHttpManual,
          message: l.tipManualAuth,
          child: GlassSwitch(
            key: Key(isSocks ? 'proxy-socks-manual' : 'proxy-http-manual'),
            title: Text(isSocks ? l.nativeSocksManual : l.nativeHttpManual),
            value: manual,
            onChanged: (enabled) => edit(isSocks, manual: enabled),
          ),
        ),
        if (manual)
          OptionHelp(
            title: l.proxyChangeAuth,
            message: l.tipManualAuth,
            child: ListTile(
              title: Text(l.proxyChangeAuth),
              trailing: const Icon(Icons.key_rounded),
              onTap: () => edit(isSocks, manual: true),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(l.autoAccess),
          ),
      ];
    }

    return SurfaceAlert(
      title: Text(l.nativeSeparateProxy),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.nativeSeparateProxyHint),
          if (widget.socks) ...account(true),
          if (widget.socks && widget.http) const Divider(height: 24),
          if (widget.http) ...account(false),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          key: const Key('proxy-save-separate'),
          onPressed: () => Navigator.pop(context, (socks: socks, http: http)),
          child: Text(l.saveAction),
        ),
      ],
    );
  }
}

class _CredentialsEditor extends StatefulWidget {
  const _CredentialsEditor();
  @override
  State<_CredentialsEditor> createState() => _CredentialsEditorState();
}

class _CredentialsEditorState extends State<_CredentialsEditor>
    with WidgetsBindingObserver {
  final name = TextEditingController();
  final pass = TextEditingController();
  bool invalid = false;
  bool hidden = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && !hidden) {
      setState(() => hidden = true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    name.dispose();
    pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SurfaceAlert(
      title: Text(l.manualAccess),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l.manualHint),
          const SizedBox(height: 12),
          OptionHelp(
            title: l.proxyUsername,
            message: l.tipProxyUser,
            child: TextField(
              controller: name,
              autocorrect: false,
              enableSuggestions: false,
              maxLength: 48,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(labelText: l.proxyUsername),
            ),
          ),
          const SizedBox(height: 12),
          OptionHelp(
            title: l.proxyPasscode,
            message: l.tipProxyPassword,
            child: TextField(
              controller: pass,
              obscureText: hidden,
              autocorrect: false,
              enableSuggestions: false,
              maxLength: 96,
              decoration: InputDecoration(
                labelText: l.proxyPasscode,
                suffixIcon: IconButton(
                  tooltip: hidden ? l.proxyReveal : l.proxyConceal,
                  onPressed: () => setState(() => hidden = !hidden),
                  icon: Icon(
                    hidden
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
            ),
          ),
          TextButton.icon(
            key: const Key('generate-proxy-credentials'),
            onPressed: () {
              final next = LocalAuth.random();
              name.text = next.user;
              pass.text = next.password;
              setState(() {
                invalid = false;
                hidden = true;
              });
            },
            icon: const Icon(Icons.refresh_rounded),
            label: Text(l.proxyCreateAccess),
          ),
          if (invalid)
            Text(
              l.invalidSetting,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () {
            if (!ProxyAccount.valid(name.text, pass.text)) {
              setState(() => invalid = true);
              return;
            }
            Navigator.pop(context, LocalAuth(name.text, pass.text));
          },
          child: Text(l.saveAction),
        ),
      ],
    );
  }
}
