import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/app_updates.dart';
import 'package:pvpnass/app/desktop_shell.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/updates/download.dart';
import 'package:pvpnass/data/updates/installer.dart';
import 'package:pvpnass/data/updates/recovery.dart';
import 'package:pvpnass/data/updates/releases.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/data/vpn/windows/windows_broker.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/connection_target.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/settings/log_view.dart';
import 'package:pvpnass/features/settings/release_panel.dart';
import 'package:pvpnass/features/settings/session_statistics.dart';
import 'package:pvpnass/features/subscriptions/subscription_summary.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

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
      (
        l.xrayApi,
        Platform.isAndroid
            ? 'Go Mobile'
            : 'StatsService · gRPC',
      ),
      if (Platform.isWindows)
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
          key: const Key('session-statistics'),
          leading: const Icon(Icons.insights_rounded),
          title: Text(l.statsTitle),
          subtitle: Text(l.statsSubtitle),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.push<void>(
            context,
            MaterialPageRoute(builder: (_) => const SessionStatistics()),
          ),
        ),
        ListTile(
          key: const Key('tunnel-log'),
          leading: const Icon(Icons.timeline_rounded),
          title: Text(l.statsTunnelTitle),
          subtitle: Text(l.statsTunnelHint),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.push<void>(
            context,
            MaterialPageRoute(builder: (_) => const LogView(tunnelOnly: true)),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.description_outlined),
          title: Text(l.logsTitle),
          subtitle: Text([l.statsRecording, l.statsRetention].join(' · ')),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.push<void>(
            context,
            MaterialPageRoute(builder: (_) => const LogView()),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.balance_rounded),
          title: Text(l.licensesAction),
          subtitle: Text(
            Platform.isLinux ? l.linuxLicensesSummary : l.licensesSummary,
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => showLicensePage(
            context: context,
            applicationName: l.appTitle,
            applicationVersion: version,
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(l.privacyText, style: theme.textTheme.bodySmall),
        ),
      ],
    );
  }
}

Future<void> showReleaseRecovery(
  BuildContext context, {
  ReleaseRecovery? cancellation,
}) async {
  final scope = ProviderScope.containerOf(context, listen: false);
  final recovery = cancellation ?? scope.read(releaseRecoveryProvider);
  if (recovery == null || !recovery.claimNotice()) return;
  final l = AppLocalizations.of(context);
  if (!recovery.intact) {
    notice(
      context,
      recovery.installed ? l.releaseChanged : l.releaseResultUnknown,
      kind: NoticeKind.error,
    );
    return;
  }
  final engine = scope.read(vpnEngineProvider);
  final node = recovery.node;
  final epoch = recovery.stopEpoch;
  final shownEpoch = engine is AndroidVpnEngine ? engine.stopEpoch : null;
  if (epoch != null &&
      (engine is! ManagedSwitchEngine || engine.stopEpoch != epoch)) {
    return;
  }
  final message = epoch != null
      ? l.releaseCancelled
      : recovery.installed
      ? l.releaseRestored
      : l.releaseResultUnknown;
  if (node == null ||
      engine.current.phase == VpnPhase.connected ||
      engine.current.phase == VpnPhase.connecting ||
      engine.current.phase == VpnPhase.disconnecting ||
      engine.current.error == VpnError.cleanupFailed ||
      engine.current.error == VpnError.trafficBlocked) {
    notice(
      context,
      message,
      kind: recovery.installed ? NoticeKind.success : NoticeKind.error,
    );
    return;
  }
  final retry = await showDialog<bool>(
    context: context,
    builder: (prompt) => SurfaceAlert(
      icon: Icon(
        recovery.installed ? Icons.verified_outlined : Icons.info_outline,
      ),
      title: Text(l.releaseTag(scope.read(displayVersionProvider))),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text([message, l.releaseStopped].join('\n\n')),
          if (Theme.of(prompt).platform == TargetPlatform.android &&
              recovery.label != null) ...[
            const SizedBox(height: 12),
            ConnectionTarget(recovery.label!),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(prompt, false),
          child: Text(l.releaseLater),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(prompt, true),
          child: Text(l.releaseReconnect),
        ),
      ],
    ),
  );
  if (retry != true || !context.mounted) return;
  try {
    final db = scope.read(appDatabaseProvider);
    final valid = await recovery.stillSelected(db);
    if (!context.mounted) return;
    if (engine is AndroidVpnEngine && engine.stopEpoch != shownEpoch) return;
    if (!valid) {
      notice(context, l.releaseChanged, kind: NoticeKind.error);
    } else if (engine.current.phase == VpnPhase.disconnected ||
        engine.current.phase == VpnPhase.error &&
            engine.current.error != VpnError.cleanupFailed &&
            engine.current.error != VpnError.trafficBlocked) {
      if (engine is AndroidVpnEngine) {
        await engine.resumeConfirmed(
          node,
          stopEpoch: epoch,
          stillSelected: () => recovery.stillSelected(db),
        );
      } else if (epoch == null) {
        engine.connect(node);
      } else if (engine is ManagedSwitchEngine &&
          engine.stopEpoch == epoch &&
          engine.current.phase == VpnPhase.disconnected) {
        engine.connectForSwitch(node, epoch);
      }
    }
  } on Object {
    if (context.mounted) {
      notice(context, l.storageFailed, kind: NoticeKind.error);
    }
  }
}

Future<bool> confirmInstallRelease(
  BuildContext context,
  InstallPrompt check,
) async {
  final l = AppLocalizations.of(context);
  final linux = Theme.of(context).platform == TargetPlatform.linux;
  final text = [
    if (linux) ...[
      l.releaseLinuxHint,
      if (check.active) l.releaseLinuxInstall,
    ] else ...[
      l.releaseConfirmed,
      if (!check.active)
        l.releaseDisconnected
      else if (check.proxy)
        l.releaseProxyInterruption
      else if (check.lockdown)
        l.releaseProtected
      else
        l.releaseInterruption,
      if (check.access) l.releasePermission,
    ],
  ];
  return await showDialog<bool>(
        context: context,
        builder: (prompt) => SurfaceAlert(
          icon: const Icon(Icons.verified_user_rounded),
          title: Text(l.releaseConfirm),
          content: Text(text.join('\n\n')),
          actions: [
            TextButton(
              key: const Key('release-later'),
              onPressed: () => Navigator.pop(prompt, false),
              child: Text(l.releaseLater),
            ),
            FilledButton(
              key: const Key('release-confirm'),
              onPressed: () => Navigator.pop(prompt, true),
              child: Text(l.useInstaller),
            ),
          ],
        ),
      ) ??
      false;
}

String _installError(AppLocalizations l, String code) => switch (code) {
  'digest' || 'archive' => l.releaseMismatch,
  'signature' => l.releaseSigner,
  'package' || 'version' || 'abi' || 'sdk' => l.releasePackage,
  'storage' || 'space' => l.releaseSpace,
  'handler' => l.releaseSystem,
  'busy' => l.releaseStateChanged,
  'channel' => l.releaseChannelChanged,
  'access' => l.releaseNoAccess,
  'timeout' || 'interrupted' => l.releaseResultUnknown,
  'release_network' ||
  'release_closed' ||
  'release_busy' => l.releaseDownloadFailed,
  _ => l.releaseInstallFailed,
};

Future<void> showRelease(BuildContext context, ReleaseAsset asset) async {
  final scope = ProviderScope.containerOf(context, listen: false);
  final engine = scope.read(vpnEngineProvider);
  final desktop = scope.read(desktopProvider);
  final current = scope.read(displayVersionProvider);
  final db = scope.read(appDatabaseProvider);
  final controller = scope.read(updateProvider.notifier);
  ReleaseDownload? activeDownload;
  int? progress;
  var busy = false;
  var installing = false;
  var cancelled = false;
  var stalePackage = false;
  String? error;
  try {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialog) => StatefulBuilder(
        builder: (ctx, refresh) {
          final l = AppLocalizations.of(ctx);
          Future<void> install() async {
            if (busy || cancelled || stalePackage) return;
            final retry = error != null;
            final download = ReleaseDownload(
              current: current,
              onProgress: (value) {
                if (ctx.mounted && !cancelled && busy) {
                  refresh(() => progress = value);
                }
              },
            );
            activeDownload = download;
            refresh(() {
              progress = null;
              busy = true;
              error = null;
            });
            var channelChanged = false;
            var routeChanged = false;
            final initial = engine.current;
            final connection = engine.changes.listen((session) {
              if (!installing &&
                  (initial.phase != session.phase ||
                      initial.nodeId != session.nodeId ||
                      initial.alwaysOn != session.alwaysOn)) {
                routeChanged = true;
                download.close();
              }
            });
            final channel = db.settingsDao.watch('updates.beta').listen((
              value,
            ) {
              if ((value == 'on') != asset.previewEnabled) {
                channelChanged = true;
                download.close();
              }
            });
            try {
              if (Platform.isWindows && desktop == null) {
                throw StateError('window');
              }
              if (retry && !await controller.selected(asset, refresh: true)) {
                stalePackage = Platform.isAndroid;
                error = l.releaseChannelChanged;
                return;
              }
              if (cancelled || routeChanged || channelChanged || !ctx.mounted) {
                return;
              }
              final status = await installRelease(
                asset,
                download,
                cancelled: () =>
                    cancelled ||
                    channelChanged ||
                    routeChanged ||
                    !ctx.mounted ||
                    ModalRoute.of(ctx)?.isCurrent != true,
                idle: () =>
                    engine.current.phase == VpnPhase.disconnected ||
                    engine.current.phase == VpnPhase.error &&
                        engine.current.error != VpnError.cleanupFailed &&
                        engine.current.error != VpnError.trafficBlocked,
                installing: () => refresh(() => installing = true),
                closeWindow: () => desktop?.window.close(),
                selected: ({refresh = false}) async =>
                    !channelChanged &&
                    !routeChanged &&
                    await controller.selected(asset, refresh: refresh),
                fingerprint: () => releaseFingerprint(db),
                confirm: (check) => confirmInstallRelease(ctx, check),
                confirmSystem: () async =>
                    await showDialog<bool>(
                      context: ctx,
                      builder: (prompt) => SurfaceAlert(
                        icon: const Icon(Icons.system_update_rounded),
                        title: Text(l.systemInstaller),
                        content: Text(l.installFallback),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(prompt, false),
                            child: Text(
                              MaterialLocalizations.of(prompt)
                                  .cancelButtonLabel,
                            ),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(prompt, true),
                            child: Text(l.useInstaller),
                          ),
                        ],
                      ),
                    ) ??
                    false,
              );
              if (!ctx.mounted || cancelled) return;
              switch (status) {
                case InstallStatus.started:
                case InstallStatus.later:
                  Navigator.pop(ctx);
                case InstallStatus.busy:
                  error = Platform.isLinux
                      ? l.releaseLinuxActive
                      : l.releaseBusy;
                case InstallStatus.changed:
                  stalePackage = Platform.isAndroid;
                  error = l.releaseChannelChanged;
                case InstallStatus.cancelled:
                  error = l.releaseCancelled;
                case InstallStatus.uncertain:
                  error = l.releaseResultUnknown;
                case InstallStatus.failed:
                  error = Platform.isLinux
                      ? l.releaseLinuxUnavailable
                      : l.releaseInstallFailed;
              }
            } on ReleaseRateLimit catch (e) {
              if (ctx.mounted) {
                error = l.releaseLimited(
                  MaterialLocalizations.of(ctx).formatTimeOfDay(
                    TimeOfDay.fromDateTime(
                      e.retryAt.add(const Duration(seconds: 59)).toLocal(),
                    ),
                  ),
                );
              }
            } on PlatformException catch (e) {
              if (Platform.isAndroid && e.code == 'release_stopped') {
                error = l.releaseCancelled;
                final offer = await ReleaseRecovery.cancelledInstaller(
                  db,
                  e.details,
                );
                if (offer != null &&
                    ctx.mounted &&
                    !cancelled &&
                    !channelChanged) {
                  await showReleaseRecovery(ctx, cancellation: offer);
                  if (ctx.mounted && !cancelled) Navigator.pop(ctx);
                }
              } else {
                if (Platform.isAndroid && e.code == 'channel') {
                  stalePackage = true;
                }
                error = _installError(l, e.code);
              }
            } on FormatException {
              error = l.releaseMismatch;
            } on Object {
              error = installing
                  ? Platform.isLinux
                        ? l.releaseLinuxUnavailable
                        : l.releaseInstallFailed
                  : l.releaseDownloadFailed;
            } finally {
              download.close();
              activeDownload = null;
              await channel.cancel();
              await connection.cancel();
              if (ctx.mounted && !cancelled) {
                refresh(() {
                  if (routeChanged) error = l.releaseStateChanged;
                  if (channelChanged) {
                    stalePackage = Platform.isAndroid;
                    error = l.releaseChannelChanged;
                  }
                  busy = false;
                  installing = false;
                });
              }
            }
          }

          return PopScope(
            canPop: !installing,
            onPopInvokedWithResult: (popped, _) {
              if (popped) {
                cancelled = true;
                activeDownload?.close();
              }
            },
            child: ReleasePanel(
              asset: asset,
              notes: asset.notes,
              current: current,
              progress: progress,
              busy: busy,
              installing: installing,
              error: error,
              stalePackage: stalePackage,
              onClose: () => Navigator.pop(ctx),
              onDownload: () async {
                Navigator.pop(ctx);
                if (context.mounted) await openProviderLink(context, asset.url);
              },
              onInstall: install,
            ),
          );
        },
      ),
    );
  } finally {
    activeDownload?.close();
  }
}

Future<void> showWhatsNew(BuildContext context, String current) async {
  final l = AppLocalizations.of(context);
  late final String notes;
  try {
    notes = await rootBundle.loadString('assets/releases/$current.md');
  } on Object {
    if (context.mounted) {
      notice(context, l.storageFailed, kind: NoticeKind.error);
    }
    return;
  }
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (ctx) => ReleasePanel(
      current: current,
      notes: notes,
      onClose: () => Navigator.pop(ctx),
    ),
  );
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
    Widget toggle(String key, String title, String help, bool fallback) =>
        OptionHelp(
          title: title,
          message: help,
          child: SwitchListTile(
            key: Key(key),
            title: Text(title),
            value:
                (ref.watch(optionProvider(key)).value ??
                    (fallback ? 'on' : 'off')) ==
                'on',
            onChanged: state.status == UpdateStatus.checking
                ? null
                : (on) async {
                    try {
                      await ref
                          .read(appDatabaseProvider)
                          .settingsDao
                          .put(key, on ? 'on' : 'off');
                      if (context.mounted && (key == 'updates.beta' || !on)) {
                        await ref.read(updateProvider.notifier).syncAndroid();
                      }
                      if (context.mounted && (key == 'updates.beta' || on)) {
                        await check();
                      }
                    } on Object {
                      if (context.mounted) {
                        notice(
                          context,
                          l.storageFailed,
                          kind: NoticeKind.error,
                        );
                      }
                    }
                  },
          ),
        );
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.system_update_alt_rounded),
          title: Text(l.appUpdates),
          subtitle: Text(
            [
              current,
              if (ReleaseVersion.parse(current)?.preview == true)
                l.releasePreview
              else
                l.releaseStable,
              if (last != null) mat.formatCompactDate(last),
              if (last != null)
                mat.formatTimeOfDay(TimeOfDay.fromDateTime(last)),
            ].join(' · '),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.auto_awesome_outlined),
          title: Text(l.releaseHistory),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => showWhatsNew(context, current),
        ),
        toggle('updates.auto', l.updateAuto, l.updateAutoHelp, true),
        toggle('updates.beta', l.updateBeta, l.updateBetaHelp, false),
        OutlinedButton.icon(
          onPressed: state.status == UpdateStatus.checking ? null : check,
          icon: const Icon(Icons.refresh),
          label: Text(l.updateCheck),
        ),
        if (state.status == UpdateStatus.checking)
          const LinearProgressIndicator(),
        if (state.status == UpdateStatus.limited)
          Text(
            l.releaseLimited(
              mat.formatTimeOfDay(
                TimeOfDay.fromDateTime(
                  ref
                      .read(updateProvider.notifier)
                      .retryAt!
                      .add(const Duration(seconds: 59))
                      .toLocal(),
                ),
              ),
            ),
          ),
        if (state.status == UpdateStatus.failed) Text(l.updateFailed),
        if (state.status == UpdateStatus.invalid) Text(l.updateInvalid),
        if (state.status == UpdateStatus.current) Text(l.updateLatest),
        if (state.status == UpdateStatus.awaitingStable)
          Padding(
            padding: const EdgeInsets.all(14),
            child: Text(l.releaseAwaitStable),
          ),
        if (state.asset case final asset?)
          ListTile(
            key: const Key('release-available'),
            title: Text([l.updateReady, asset.version.name].join(' · ')),
            subtitle: Text(releaseDescription(context, asset)),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => showRelease(context, asset),
          ),
      ],
    );
  }
}
