import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/app_updates.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/updates/download.dart';
import 'package:pvpnass/data/updates/releases.dart';
import 'package:pvpnass/data/vpn/windows/windows_broker.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/settings/log_view.dart';
import 'package:pvpnass/features/subscriptions/subscription_summary.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';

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
    final version = ref.watch(displayVersionProvider);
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
        const UpdatePanel(),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(l.privacyText, style: theme.textTheme.bodySmall),
        ),
      ],
    );
  }
}

Future<void> showRelease(BuildContext context, ReleaseAsset asset) async {
  final download = ReleaseDownload();
  var busy = false;
  try {
    await showDialog<void>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (ctx, refresh) {
          final l = AppLocalizations.of(ctx);
          Future<void> save() async {
            refresh(() => busy = true);
            try {
              final bytes = await download
                  .fetch(asset)
                  .timeout(const Duration(minutes: 4));
              if (!ctx.mounted) return;
              final path = await FilePicker.saveFile(
                fileName: asset.file,
                bytes: bytes,
              );
              if (path != null && ctx.mounted) {
                Navigator.pop(ctx);
                if (context.mounted) {
                  notice(context, l.releaseVerified, kind: NoticeKind.success);
                }
              }
            } on Object {
              if (ctx.mounted) {
                notice(ctx, l.releaseMismatch, kind: NoticeKind.error);
              }
            } finally {
              if (ctx.mounted) refresh(() => busy = false);
            }
          }

          return AlertDialog(
            scrollable: true,
            title: Text(l.updateReady),
            content: SizedBox(
              width: 410,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectableText(asset.file),
                  const SizedBox(height: 12),
                  Text(l.releaseHint),
                  if (busy) ...[
                    const SizedBox(height: 12),
                    LinearProgressIndicator(semanticsLabel: l.releaseFetching),
                    Text(l.releaseFetching),
                  ],
                  const SizedBox(height: 12),
                  SelectableText(
                    asset.digest,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
              ),
              TextButton(
                onPressed: busy
                    ? null
                    : () async {
                        Navigator.pop(ctx);
                        await openProviderLink(context, asset.url);
                      },
                child: Text(l.updateDownload),
              ),
              FilledButton(
                onPressed: busy ? null : save,
                child: Text(l.saveRelease),
              ),
            ],
          );
        },
      ),
    );
  } finally {
    download.close();
  }
}

class UpdatePanel extends ConsumerWidget {
  const UpdatePanel({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final current = installedRelease(
      ref.watch(appVersionProvider),
      ref.watch(appBuildProvider),
    );
    final state = ref.watch(updateProvider);
    final last = DateTime.tryParse(
      ref.watch(optionProvider('updates.last')).value ?? '',
    )?.toLocal();
    final mat = MaterialLocalizations.of(context);
    final check = ref.read(updateProvider.notifier).check;
    Widget toggle(String key, String title, bool fallback) => SwitchListTile(
      title: Text(title),
      value:
          (ref.watch(optionProvider(key)).value ?? (fallback ? 'on' : 'off')) ==
          'on',
      onChanged: state.status == UpdateStatus.checking
          ? null
          : (on) async {
              try {
                await ref
                    .read(appDatabaseProvider)
                    .settingsDao
                    .put(key, on ? 'on' : 'off');
                if (context.mounted && key == 'updates.auto' && !on) {
                  await ref.read(updateProvider.notifier).syncAndroid();
                }
                if (context.mounted && (key == 'updates.beta' || on)) {
                  await check();
                }
              } on Object {
                if (context.mounted) {
                  notice(context, l.storageFailed, kind: NoticeKind.error);
                }
              }
            },
    );
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.system_update_alt_rounded),
          title: Text(l.appUpdates),
          subtitle: Text(
            [
              current,
              if (last != null) mat.formatCompactDate(last),
              if (last != null)
                mat.formatTimeOfDay(TimeOfDay.fromDateTime(last)),
            ].join(' · '),
          ),
        ),
        toggle('updates.auto', l.updateAuto, true),
        toggle('updates.beta', l.updateBeta, current.contains('-')),
        OutlinedButton.icon(
          onPressed: state.status == UpdateStatus.checking ? null : check,
          icon: const Icon(Icons.refresh),
          label: Text(l.updateCheck),
        ),
        if (state.status == UpdateStatus.checking)
          const LinearProgressIndicator(),
        if (state.status == UpdateStatus.failed) Text(l.updateFailed),
        if (state.status == UpdateStatus.invalid) Text(l.updateInvalid),
        if (state.status == UpdateStatus.current) Text(l.updateLatest),
        if (state.asset case final asset?)
          TextButton(
            onPressed: () => showRelease(context, asset),
            child: Text([l.updateReady, asset.version.name].join(' · ')),
          ),
      ],
    );
  }
}
