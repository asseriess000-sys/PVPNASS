import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/vpn/connection_label.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

/// Одинаковые названия встречаются у обычной ссылки и полного JSON.
/// До нажатия кнопки подтверждения показываем, какой вариант запустится.
class ConnectionTarget extends StatelessWidget {
  const ConnectionTarget(this.label, {super.key});

  final ConnectionLabel label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context);
    final (icon, caption) = switch (label.source) {
      ConnectionSource.link => (Icons.link_rounded, l.profileLink),
      ConnectionSource.profile => (Icons.account_tree_outlined, l.routeProfile),
      ConnectionSource.application => (Icons.route_outlined, l.routeApp),
    };
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.onSurface.withValues(alpha: .055),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: theme.colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label.name,
                    style: theme.textTheme.titleSmall,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    caption,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
