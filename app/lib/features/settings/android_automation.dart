import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/vpn/android_proxy.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/glass_controls.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

class AndroidAutomationTile extends ConsumerWidget {
  const AndroidAutomationTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final engine = ref.watch(vpnEngineProvider);
    final mode = ref.watch(optionProvider(AndroidProxy.modeKey));
    final proxyOnly = mode.value == 'proxy';
    final available =
        engine is AndroidVpnEngine &&
        (int.tryParse(engine.device['sdk'] ?? '') ?? 0) >= 29;
    return OptionHelp(
      title: l.nativeAutomation,
      message: l.tipAutomation,
      child: ListTile(
        key: const Key('native-automation'),
        title: Text(l.nativeAutomation),
        subtitle: Text(
          !available
              ? l.nativeAndroid10
              : proxyOnly
              ? l.nativeAutomationVpnOnly
              : l.nativeAutomationHint,
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: !available
            ? null
            : () async {
                final enabled = await _call('automationState');
                if (!context.mounted ||
                    ModalRoute.of(context)?.isCurrent != true) {
                  return;
                }
                if (enabled == null) {
                  notice(
                    context,
                    l.nativeAutomationError,
                    kind: NoticeKind.error,
                  );
                  return;
                }
                await showDialog<void>(
                  context: context,
                  builder: (_) => _AutomationDialog(enabled),
                );
              },
      ),
    );
  }
}

// Секретная часть ссылки не должна попасть во Flutter даже при копировании.
Future<bool?> _call(String method, [String? op]) async {
  try {
    return await AndroidVpnEngine.channel.invokeMethod<bool>(method, op);
  } on Object {
    return null;
  }
}

class _AutomationDialog extends ConsumerStatefulWidget {
  const _AutomationDialog(this.enabled);
  final bool enabled;

  @override
  ConsumerState<_AutomationDialog> createState() => _AutomationDialogState();
}

class _AutomationDialogState extends ConsumerState<_AutomationDialog> {
  late bool enabled = widget.enabled;
  bool busy = false;
  String? status;
  String? copied;
  bool error = false;

  bool get allowed {
    final mode = ref.read(optionProvider(AndroidProxy.modeKey));
    final engine = ref.read(vpnEngineProvider);
    return mode.hasValue &&
        !mode.hasError &&
        const {null, 'vpn', AndroidProxy.combined}.contains(mode.value) &&
        engine is AndroidVpnEngine &&
        engine.sessionMode != 'proxyOnly';
  }

  Future<void> change(String method) async {
    if (busy) return;
    final l = AppLocalizations.of(context);
    final rotate = method == 'automationRotate';
    final revoke = method == 'automationRevoke';
    if (!revoke) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (c) => SurfaceAlert(
          title: Text(
            rotate ? l.nativeAutomationRotate : l.nativeAutomationAllow,
          ),
          content: Text(
            rotate ? l.nativeAutomationRotateHint : l.nativeAutomationWarning,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text(MaterialLocalizations.of(c).cancelButtonLabel),
            ),
            FilledButton(
              key: const Key('native-automation-confirm'),
              onPressed: () => Navigator.pop(c, true),
              child: Text(rotate ? l.nativeAutomationRotate : l.nativeConfirm),
            ),
          ],
        ),
      );
      if (!mounted || confirm != true || busy || !allowed) return;
    }
    setState(() => busy = true);
    final ok = await _call(method) == true;
    // При сбое замены Android мог уже удалить прежний ключ.
    final current = ok ? !revoke : await _call('automationState');
    if (!mounted) return;
    setState(() {
      busy = false;
      error = !ok;
      enabled = current ?? enabled;
      copied = null;
      status = !ok
          ? l.nativeAutomationError
          : revoke
          ? l.nativeAutomationRevoked
          : rotate
          ? l.nativeAutomationRotated
          : null;
    });
  }

  Future<void> copy(String op) async {
    if (busy || !enabled || !allowed) return;
    final l = AppLocalizations.of(context);
    setState(() => busy = true);
    final ok = await _call('automationCopy', op) == true;
    if (!mounted) return;
    setState(() {
      busy = false;
      copied = op;
      error = !ok;
      status = ok ? l.commandsCopied : l.nativeAutomationError;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final mode = ref.watch(optionProvider(AndroidProxy.modeKey));
    ref.watch(sessionProvider.select((s) => s.value?.phase));
    final vpn = allowed;
    Widget message() => Semantics(
      liveRegion: true,
      child: Text(
        status!,
        style: TextStyle(
          color: error ? theme.colorScheme.error : theme.colorScheme.primary,
        ),
      ),
    );
    final commands = {
      'connect_without_ui': l.nativeAutomationStart,
      'disconnect_without_ui': l.nativeAutomationStop,
      'toggle_without_ui': l.nativeAutomationToggle,
      'open_without_ui': l.nativeAutomationStart,
      'close_without_ui': l.nativeAutomationStop,
    };
    return SurfaceAlert(
      title: Text(l.nativeAutomation),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            mode.hasError
                ? l.storageFailed
                : vpn
                ? l.nativeAutomationHint
                : l.nativeAutomationVpnOnly,
          ),
          OptionHelp(
            title: l.nativeAutomationAllow,
            message: l.tipAutomation,
            child: GlassSwitch(
              key: const Key('native-automation-switch'),
              title: Text(l.nativeAutomationAllow),
              value: enabled,
              onChanged: busy || (!vpn && !enabled)
                  ? null
                  : (on) =>
                        change(on ? 'automationEnable' : 'automationRevoke'),
            ),
          ),
          if (copied == null && status != null) message(),
          if (enabled) ...[
            Wrap(
              spacing: 8,
              children: [
                if (vpn)
                  TextButton(
                    key: const Key('native-automation-rotate'),
                    onPressed: busy ? null : () => change('automationRotate'),
                    child: Text(l.nativeAutomationRotate),
                  ),
                TextButton(
                  key: const Key('native-automation-revoke'),
                  onPressed: busy ? null : () => change('automationRevoke'),
                  child: Text(l.nativeAutomationRevoke),
                ),
              ],
            ),
          ],
          if (enabled && vpn) ...[
            Text(l.nativeAutomationWarning, style: theme.textTheme.bodySmall),
            const SizedBox(height: 12),
            Text(l.nativeAutomationHow),
            for (final item in commands.entries) ...[
              ListTile(
                key: Key(item.key),
                contentPadding: EdgeInsets.zero,
                title: Text(item.value),
                subtitle: Text(item.key),
                trailing: Icon(Icons.copy_rounded, semanticLabel: l.copyAction),
                onTap: busy ? null : () => copy(item.key),
              ),
              if (copied == item.key) message(),
            ],
          ],
          const SizedBox(height: 12),
          Text(
            l.nativeAutomationRequirements,
            style: theme.textTheme.bodySmall,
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
