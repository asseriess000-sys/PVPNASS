import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/vpn/windows/windows_broker.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/settings/log_view.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

final coreBuildProvider = Provider<String>((ref) {
  const core = String.fromEnvironment('PVPNASS_XRAY_VERSION');
  const revision = String.fromEnvironment('PVPNASS_XRAY_COMMIT');
  return [
    if (core.isNotEmpty) core,
    if (revision.isNotEmpty) revision,
  ].join(' · ');
});

class AboutPanel extends ConsumerWidget {
  const AboutPanel({super.key});
  static const contact = 'asseriess000@gmail.com';
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final version = ref.watch(appVersionProvider);
    final build = ref.watch(appBuildProvider);
    final core = ref.watch(coreBuildProvider);
    final versions = [
      (l.appBuild, build.isEmpty ? version : '$version+$build'),
      (l.coreVersion, core.isEmpty ? l.unknownVersion : core),
      (l.xrayApi, Platform.isAndroid ? 'Go Mobile' : 'StatsService · gRPC'),
      if (!Platform.isAndroid)
        (l.helperProtocol, WindowsBroker.protocol.toString()),
      (l.localSchema, ref.watch(appDatabaseProvider).schemaVersion.toString()),
    ];
    Future<void> copy(String text) async {
      try {
        await Clipboard.setData(ClipboardData(text: text));
        if (context.mounted) {
          notice(context, l.copiedNotice, kind: NoticeKind.success);
        }
      } on Object {
        if (context.mounted) {
          notice(context, l.storageFailed, kind: NoticeKind.error);
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(14, 4, 14, 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                theme.colorScheme.secondary.withValues(alpha: .065),
                theme.scaffoldBackgroundColor,
              ],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Image.asset(
                    'assets/images/logo.png',
                    cacheWidth: (48 * MediaQuery.devicePixelRatioOf(context))
                        .ceil(),
                    width: 48,
                    height: 48,
                    excludeFromSemantics: true,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.appTitle, style: theme.textTheme.titleLarge),
                        Text(l.appSubtitle, style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              for (final (title, value) in versions)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Wrap(
                    spacing: 16,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Text(title, style: theme.textTheme.bodyMedium),
                      Text(value, style: theme.textTheme.labelLarge),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () => copy(
                    [
                      l.appTitle,
                      for (final (title, value) in versions) '$title  $value',
                    ].join('\n'),
                  ),
                  icon: const Icon(Icons.copy_rounded, size: 17),
                  label: Text(l.copyVersions),
                ),
              ),
            ],
          ),
        ),
        ListTile(
          leading: const Icon(Icons.alternate_email_rounded),
          title: Text(l.developerEmail),
          subtitle: const Text(contact),
          trailing: Icon(Icons.copy_rounded, semanticLabel: l.copyAction),
          onTap: () => copy(contact),
        ),
        ListTile(
          leading: const Icon(Icons.description_outlined),
          title: Text(l.logsTitle),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.push<void>(
            context,
            MaterialPageRoute(builder: (_) => const LogView()),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.balance_rounded),
          title: Text(l.licensesAction),
          subtitle: Text(l.licensesSummary),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => showLicensePage(
            context: context,
            applicationName: l.appTitle,
            applicationVersion: version,
          ),
        ),
        ListTile(
          leading: const Icon(Icons.system_update_alt_rounded),
          title: Text(l.distribution),
          subtitle: Text(l.releaseHint),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(l.privacyText, style: theme.textTheme.bodySmall),
        ),
      ],
    );
  }
}
