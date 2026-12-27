part of 'node_details.dart';

/// Детали используют тот же набор действий, что и контекстное меню.
/// Под панелью остаётся исходная строка и её прокрутка. В обзоре нет
/// адреса, реквизитов доступа или исходной ссылки.
Future<NodeAction?> _profileOverview(
  BuildContext context, {
  required ServerNodeRow row,
  required bool active,
  required String summary,
  required List<(NodeAction, IconData, String, bool)> options,
}) {
  final theme = Theme.of(context);
  final l = AppLocalizations.of(context);
  final colors = theme.colorScheme;
  final flag = ServerName.singleFlag(row.name);
  final motion = MediaQuery.disableAnimationsOf(context)
      ? AnimationStyle.noAnimation
      : null;
  final phone = MediaQuery.sizeOf(context).width < 680;
  Widget panel(BuildContext ctx) => Frost(
    key: const Key('profile-overview'),
    radius: 24,
    menu: true,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  namesRoute: true,
                  child: Text(
                    l.detailsAction,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ),
              IconButton.filledTonal(
                key: const Key('close-profile-overview'),
                tooltip: MaterialLocalizations.of(ctx).closeButtonLabel,
                autofocus: true,
                icon: const Icon(Icons.close_rounded, size: 20),
                onPressed: () => Navigator.pop(ctx),
              ),
            ],
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            primary: false,
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(
                  child: CircleAvatar(
                    radius: 32,
                    backgroundColor: colors.secondaryContainer,
                    foregroundColor: colors.onSecondaryContainer,
                    child: flag == null
                        ? const Icon(Icons.dns_outlined, size: 32)
                        : ClipOval(
                            child: SizedBox.square(
                              dimension: 64,
                              child: FittedBox(
                                fit: BoxFit.cover,
                                child: ServerFlag(flag),
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: DefaultTextStyle(
                    style: theme.textTheme.titleLarge!,
                    textAlign: TextAlign.center,
                    child: ServerName(row.name, separateFlag: flag != null),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  profileFields(row).join(' · '),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                if (active)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Text(
                      l.tipLockedProfile,
                      textAlign: TextAlign.center,
                    ),
                  ),
                const Divider(height: 24, indent: 12, endIndent: 12),
                for (final (action, icon, label, enabled) in options)
                  ListTile(
                    enabled: enabled,
                    leading: Icon(
                      icon,
                      color: enabled && action == NodeAction.remove
                          ? colors.error
                          : null,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    title: Text(label),
                    subtitle: action == NodeAction.ping
                        ? Text(enabled ? summary : l.tipBusyPing)
                        : null,
                    trailing: action == NodeAction.more
                        ? const Icon(Icons.chevron_right_rounded)
                        : null,
                    onTap: enabled ? () => Navigator.pop(ctx, action) : null,
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
  if (phone) {
    return showModalBottomSheet<NodeAction>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      sheetAnimationStyle: motion,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (ctx) => SafeArea(
        top: false,
        minimum: const EdgeInsets.all(12),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * .88,
          ),
          child: panel(ctx),
        ),
      ),
    );
  }
  return showDialog<NodeAction>(
    context: context,
    animationStyle: motion,
    builder: (ctx) => Dialog(
      elevation: 0,
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      constraints: const BoxConstraints(maxWidth: 420),
      child: panel(ctx),
    ),
  );
}
