import 'dart:async';

import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/subscription/subscription_schedule.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/failure_text.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/private_display.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

Future<bool?> showSubscriptionAddressDialog(
  BuildContext context,
  SubscriptionRow source,
  SubscriptionRepository repository,
  VpnEngine engine,
) => showPrivateDialog<bool>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _AddressEditor(source, repository, engine),
);

class _AddressEditor extends StatefulWidget {
  const _AddressEditor(this.source, this.repository, this.engine);

  final SubscriptionRow source;
  final SubscriptionRepository repository;
  final VpnEngine engine;

  @override
  State<_AddressEditor> createState() => _AddressEditorState();
}

class _AddressEditorState extends State<_AddressEditor>
    with WidgetsBindingObserver {
  final input = TextEditingController();
  late final StreamSubscription<bool> sessions;
  SubscriptionAddressChange? change;
  AddressChangeSummary? preview;
  String? error;
  bool checking = false;
  bool saving = false;
  bool closed = false;
  bool get busy => saving || checking;
  bool idle() =>
      !closed && mounted && canServiceSubscriptions(widget.engine.current);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    sessions = widget.engine.changes
        .map(canServiceSubscriptions)
        .distinct()
        .listen((allowed) {
          if (!mounted || closed) return;
          if (!allowed) {
            interrupt();
          } else {
            setState(() {});
          }
        });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      interrupt();
    }
  }

  void interrupt() {
    if (!mounted || closed) return;
    change?.cancel();
    if (saving) return;
    setState(() {
      if (change != null) {
        error = AppLocalizations.of(context).replaceInterrupted;
      }
      change = null;
      preview = null;
      checking = false;
    });
  }

  void close() {
    closed = true;
    change?.cancel();
  }

  @override
  void dispose() {
    close();
    unawaited(sessions.cancel());
    WidgetsBinding.instance.removeObserver(this);
    input.dispose();
    super.dispose();
  }

  String reason(AppLocalizations l, Object failure) {
    if (failure is AddressChangeIssue) {
      return switch (failure) {
        AddressChangeIssue.invalid => l.replaceInvalid,
        AddressChangeIssue.active => l.replaceIdle,
        AddressChangeIssue.cleanup => l.replaceCleanup,
        AddressChangeIssue.duplicate => l.replaceDuplicate,
        AddressChangeIssue.same => l.replaceUnchanged,
        AddressChangeIssue.busy => l.replaceBusy,
        AddressChangeIssue.stale => l.replaceStale,
      };
    }
    if (failure is SubscriptionFailure) {
      if (const {301, 302, 303, 307, 308}.contains(failure.httpStatus)) {
        return l.replaceInvalid;
      }
      if (failure.code == SubscriptionFailureCode.cancelled) {
        return l.replaceInterrupted;
      }
      final hint = subscriptionFailureText(l, failure);
      return [hint.title, hint.action].join('\n');
    }
    return l.storageFailed;
  }

  Future<void> check() async {
    if (busy || !idle() || preview != null) return;
    final l = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    setState(() {
      checking = true;
      error = null;
    });
    SubscriptionAddressChange? pending;
    try {
      pending = change = widget.repository.startAddressChange(
        widget.source,
        input.text,
        idle: idle,
      );
      final result = await pending.check();
      if (!idle() || change != pending) {
        pending.cancel();
        if (change == pending) interrupt();
        return;
      }
      setState(() {
        preview = result;
        checking = false;
      });
    } on Object catch (failure) {
      pending?.cancel();
      if (!mounted || closed || change != pending) return;
      setState(() {
        change = null;
        checking = false;
        error = reason(l, failure);
      });
    }
  }

  Future<void> apply() async {
    final current = change;
    if (busy || !idle() || current == null || preview == null) return;
    final l = AppLocalizations.of(context);
    setState(() => saving = true);
    try {
      final clean = await current.apply();
      if (mounted && !closed) Navigator.pop(context, clean);
    } on Object catch (failure) {
      current.cancel();
      if (!mounted || closed) return;
      setState(() {
        error = reason(l, failure);
        saving = false;
        change = null;
        preview = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final row = widget.source;
    final host = SubscriptionAddressChange.destination(input.text);
    final result = preview;
    final warning = TextStyle(color: theme.colorScheme.error);
    return PopScope<bool>(
      canPop: !saving,
      onPopInvokedWithResult: (popped, _) {
        if (popped) close();
      },
      child: SurfaceAlert(
        title: Text(result == null ? l.replaceAddress : l.replacePreview),
        content: SizedBox(
          width: 408,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Text(
                l.subNumber(row.id.toString()),
                style: theme.textTheme.labelLarge,
              ),
              if (!idle())
                Text(l.replaceIdle, style: warning)
              else ...[
                if (result == null) ...[
                  Text(l.replacePrivacy),
                  Text(l.replaceNew, style: theme.textTheme.labelLarge),
                  TextField(
                    key: const Key('replace-url'),
                    controller: input,
                    enabled: !busy,
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    enableIMEPersonalizedLearning: false,
                    keyboardType: TextInputType.url,
                    textDirection: TextDirection.ltr,
                    inputFormatters: [LengthLimitingTextInputFormatter(8193)],
                    decoration: InputDecoration(
                      hintText: 'https://', // i18n-ignore URI scheme
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: input.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: MaterialLocalizations.of(context)
                                  .deleteButtonTooltip,
                              icon: const Icon(Icons.clear_rounded),
                              onPressed: busy
                                  ? null
                                  : () => setState(() {
                                      input.clear();
                                      error = null;
                                    }),
                            ),
                    ),
                    onChanged: (_) => setState(() => error = null),
                  ),
                  if (input.text.isNotEmpty && host == null)
                    Text(l.replaceInvalid, style: warning),
                ],
                if (host != null)
                  Text(l.replaceHost(host), style: theme.textTheme.titleSmall),
                if (result == null) ...[
                  Text(row.hwidEnabled ? l.replaceHwid : l.replaceNoHwid),
                  if (row.userAgentOverride != null) Text(l.replaceAgent),
                ] else ...[
                  Text(
                    l.replaceSummary(result.kept, result.added, result.removed),
                  ),
                  Text(l.replaceProfiles(result.changed, result.profiles)),
                  if (result.favoritesLost > 0)
                    Text(l.replaceLost(result.favoritesLost), style: warning),
                  if (result.selectionLost)
                    Text(l.replaceSelection, style: warning),
                  if (result.paused > 0)
                    Text(l.replacePaused(result.paused), style: warning),
                  if (result.fallbackRemoved) Text(l.replaceFallback),
                  if (result.fallbackAdded) Text(l.replaceFallbackNew),
                  if (theme.platform == TargetPlatform.android)
                    Text(l.replaceMessages, style: warning),
                  Text(l.replaceEffects, style: theme.textTheme.bodySmall),
                ],
                if (error case final message?)
                  Semantics(
                    liveRegion: true,
                    child: Text(message, style: warning),
                  ),
              ],
              if (busy) const LinearProgressIndicator(),
            ],
          ),
        ),
        actions: [
          TextButton(
            key: const Key('replace-cancel'),
            onPressed: saving
                ? null
                : () {
                    close();
                    Navigator.pop(context);
                  },
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          if (idle())
            FilledButton(
              key: Key(result == null ? 'replace-check' : 'replace-apply'),
              onPressed: busy || host == null
                  ? null
                  : result == null
                  ? check
                  : apply,
              child: Text(result == null ? l.selCheck : l.replaceApply),
            ),
        ],
      ),
    );
  }
}
