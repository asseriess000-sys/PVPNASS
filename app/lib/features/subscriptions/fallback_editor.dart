import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/private_display.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

class FallbackAddressTile extends StatefulWidget {
  const FallbackAddressTile({
    required this.source,
    required this.repository,
    required this.enabled,
    super.key,
  });

  final SubscriptionRow source;
  final SubscriptionRepository repository;
  final bool enabled;

  @override
  State<FallbackAddressTile> createState() => _FallbackAddressTileState();
}

class _FallbackAddressTileState extends State<FallbackAddressTile> {
  bool busy = false;

  Future<void> open() async {
    if (busy) return;
    final source = widget.source;
    final repository = widget.repository;
    final l = AppLocalizations.of(context);
    setState(() => busy = true);
    try {
      final status = await repository.fallbackStatus(source);
      if (!mounted || widget.source.urlSecretKey != source.urlSecretKey) return;
      final changed = await showPrivateDialog<bool>(
        context: context,
        builder: (_) => _FallbackEditor(source, repository, status),
      );
      if (mounted && changed == true) {
        notice(context, l.fallbackSaved, kind: NoticeKind.success);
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
    return OptionHelp(
      title: l.fallbackTitle,
      message: l.tipFallback,
      child: ListTile(
        key: const Key('subscription-fallback'),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        leading: Icon(
          Icons.alt_route_rounded,
          size: 21,
          color: Theme.of(context).colorScheme.secondary,
        ),
        title: Text(l.fallbackTitle),
        subtitle: Text(l.fallbackTile),
        trailing: const Icon(Icons.chevron_right_rounded, size: 20),
        onTap: widget.enabled && !busy ? open : null,
      ),
    );
  }
}

class _FallbackEditor extends StatefulWidget {
  const _FallbackEditor(this.source, this.repository, this.status);
  final SubscriptionRow source;
  final SubscriptionRepository repository;
  final FallbackStatus status;

  @override
  State<_FallbackEditor> createState() => _FallbackEditorState();
}

class _FallbackEditorState extends State<_FallbackEditor> {
  final input = TextEditingController();
  FallbackMode? choice;
  bool busy = false;
  String? error;

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<bool> confirmHost(String source, String destination) async {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return false;
    FocusScope.of(context).unfocus();
    final l = AppLocalizations.of(context);
    final allow = await showPrivateDialog<bool>(
      context: context,
      builder: (ctx) => SurfaceAlert(
        title: Text(l.fallbackApproveTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (label, host) in [
              (l.fallbackHost, source),
              (l.fallbackOtherHost, destination),
            ]) ...[
              Text(label, style: Theme.of(ctx).textTheme.labelLarge),
              Text(
                host,
                textDirection: TextDirection.ltr,
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
            ],
            Text(l.fallbackApproveText),
            const SizedBox(height: 8),
            Text(l.fallbackApprovePrivacy),
          ],
        ),
        actions: [
          TextButton(
            key: const Key('fallback-decline'),
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
          ),
          FilledButton(
            key: const Key('fallback-approve'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.fallbackAllow),
          ),
        ],
      ),
    );
    return allow == true &&
        mounted &&
        ModalRoute.of(context)?.isCurrent == true;
  }

  Future<void> save() async {
    if (busy || choice == null) return;
    final l = AppLocalizations.of(context);
    setState(() => busy = true);
    try {
      await widget.repository.setFallback(
        widget.source,
        address: choice == FallbackMode.manual ? input.text : null,
        disable: choice == FallbackMode.disabled,
        confirmHost: confirmHost,
      );
      if (mounted) Navigator.pop(context, true);
    } on Object catch (failure) {
      if (!mounted) return;
      setState(() {
        error = switch (failure) {
          SubscriptionFailure(code: SubscriptionFailureCode.cancelled) => null,
          SubscriptionFailure(code: SubscriptionFailureCode.invalidUrl) =>
            widget.status.android
                ? l.fallbackAndroidInvalid
                : l.fallbackInvalid,
          _ => l.storageFailed,
        };
        busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context);
    final status = widget.status;
    return PopScope(
      canPop: !busy,
      child: SurfaceAlert(
        title: OptionHelpLabel(title: l.fallbackTitle, message: l.tipFallback),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (status.domain case final host?) ...[
              Text(l.fallbackHost, style: theme.textTheme.labelLarge),
              Text(host, style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
            ],
            if (status.otherDomain case final other?) ...[
              Text(l.fallbackOtherHost, style: theme.textTheme.labelLarge),
              Text(
                other,
                textDirection: TextDirection.ltr,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
            ],
            Text(switch (status.mode) {
              FallbackMode.unavailable => l.fallbackUnavailable,
              FallbackMode.provider => l.fallbackProvider,
              FallbackMode.manual => l.fallbackPersonal,
              FallbackMode.disabled => l.fallbackInactive,
              FallbackMode.automatic => l.fallbackAutomatic,
            }),
            if (status.domain != null) ...[
              const SizedBox(height: 10),
              Text(
                status.android ? l.fallbackAndroidScope : l.fallbackScope,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                children: [
                  for (final (mode, label) in [
                    (FallbackMode.manual, l.fallbackManual),
                    if (status.mode != FallbackMode.automatic)
                      (FallbackMode.automatic, l.fallbackReset),
                    if (status.mode != FallbackMode.disabled)
                      (FallbackMode.disabled, l.fallbackDisable),
                  ])
                    ChoiceChip(
                      key: Key('fallback-${mode.name}'),
                      selected: choice == mode,
                      label: Text(label),
                      onSelected: busy
                          ? null
                          : (_) => setState(() {
                              if (mode != FallbackMode.manual) input.clear();
                              choice = mode;
                              error = null;
                            }),
                    ),
                ],
              ),
              if (choice != null) const SizedBox(height: 12),
              if (choice == FallbackMode.manual)
                TextField(
                  key: const Key('fallback-input'),
                  controller: input,
                  enabled: !busy,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  enableIMEPersonalizedLearning: false,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(labelText: l.fallbackInput),
                  onChanged: (_) {
                    if (error != null) setState(() => error = null);
                  },
                )
              else if (choice == FallbackMode.disabled)
                Text(l.fallbackDisableHint)
              else if (choice == FallbackMode.automatic)
                Text(l.fallbackResetHint),
              if (error case final message?)
                Text(message, style: TextStyle(color: theme.colorScheme.error)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          if (status.domain != null)
            FilledButton(
              key: const Key('fallback-save'),
              onPressed: busy || choice == null ? null : save,
              child: Text(l.saveAction),
            ),
        ],
      ),
    );
  }
}
