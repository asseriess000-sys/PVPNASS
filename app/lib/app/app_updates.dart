import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/updates/recovery.dart';
import 'package:pvpnass/data/updates/releases.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

enum UpdateStatus {
  idle,
  checking,
  current,
  awaitingStable,
  available,
  failed,
  invalid,
  limited,
}

typedef UpdateState = ({UpdateStatus status, ReleaseAsset? asset});
final releaseRecoveryProvider = Provider<ReleaseRecovery?>((ref) => null);
final updateProvider = NotifierProvider<UpdateController, UpdateState>(
  UpdateController.new,
);
final releasesProvider = Provider<Future<List<Object?>> Function(String)>(
  (ref) => fetchReleases,
);

class UpdateController extends Notifier<UpdateState> {
  DateTime? _lastAttempt;
  DateTime? _retryAt;
  Future<void>? _inFlight;
  DateTime? get retryAt => _retryAt;
  Future<void> resumed() async {
    final last = _lastAttempt;
    if (last != null &&
        DateTime.now().difference(last).abs() < const Duration(minutes: 30)) {
      return;
    }
    await check(automatic: true);
  }

  Future<void> syncAndroid({String? available}) async {
    if (!Platform.isAndroid) return;
    try {
      final installed = installedRelease(
        ref.read(appVersionProvider),
        ref.read(appBuildProvider),
      );
      final locale =
          ref.read(appPreferencesProvider).language.languageCode ??
          PlatformDispatcher.instance.locale.languageCode;
      final lang = lookupAppLocalizations(Locale(locale == 'ru' ? 'ru' : 'en'));
      final prefs = await ref.read(appDatabaseProvider).settingsDao.all();
      if (!ref.mounted) return;
      await const MethodChannel('pvpnass/vpn').invokeMethod<void>('updates', {
        'enabled': prefs['updates.auto'] != 'off',
        'beta': prefs['updates.beta'] == 'on',
        'current': installed,
        'asset': platformAsset,
        'title': lang.updateReady,
        'channel': lang.appUpdates,
        'available': available,
      });
    } on Object {
      // Отсутствие разрешения на уведомления не блокирует проверку в окне.
    }
  }

  @override
  UpdateState build() => (status: UpdateStatus.idle, asset: null);
  Future<void> check({bool automatic = false}) {
    return _inFlight ??= _check(automatic: automatic).whenComplete(() {
      _inFlight = null;
    });
  }

  /// Старое окно установки не даёт разрешения на другой файл. Перед
  /// подтверждением запрашиваем актуальную ленту даже для того же номера.
  Future<bool> selected(ReleaseAsset asset, {bool refresh = false}) async {
    if (refresh) await check();
    if (!ref.mounted) return false;
    if (state.status == UpdateStatus.limited && _retryAt != null) {
      throw ReleaseRateLimit(_retryAt!);
    }
    if (state.status == UpdateStatus.failed) {
      throw const HttpException('release');
    }
    final beta = await ref
        .read(appDatabaseProvider)
        .settingsDao
        .get('updates.beta');
    return ref.mounted &&
        asset.previewEnabled == (beta == 'on') &&
        (!asset.version.preview || beta == 'on') &&
        state.status == UpdateStatus.available &&
        state.asset?.samePackage(asset) == true;
  }

  Future<void> _check({required bool automatic}) async {
    if (_retryAt case final until?) {
      if (DateTime.now().isBefore(until)) {
        // Настройки фоновой задачи всё равно должны обновиться, даже
        // если пользователь переключил канал в период ограничения.
        if (!automatic) await syncAndroid();
        return;
      }
      _retryAt = null;
    }
    final settings = ref.read(appDatabaseProvider).settingsDao;
    final version = ref.read(appVersionProvider);
    final current = installedRelease(version, ref.read(appBuildProvider));
    final fetch = ref.read(releasesProvider);
    final previous = state;
    state = (status: UpdateStatus.checking, asset: previous.asset);
    try {
      final prefs = await settings.all();
      if (!ref.mounted) return;
      unawaited(syncAndroid());
      if (automatic && prefs['updates.auto'] == 'off') {
        state = previous;
        return;
      }
      final preview = prefs['updates.beta'] == 'on';
      _lastAttempt = DateTime.now();
      final list = await fetch(version);
      if (!ref.mounted) return;
      final platform = platformAsset;
      if (platform == null) throw const FormatException();
      final asset = selectRelease(
        list,
        current: current,
        platform: platform,
        preview: preview,
      );
      final latest = await settings.all();
      if (!ref.mounted) return;
      if (latest['updates.beta'] != prefs['updates.beta'] ||
          automatic && latest['updates.auto'] == 'off') {
        state = (status: UpdateStatus.idle, asset: null);
        return;
      }
      await settings.put(
        'updates.last',
        DateTime.now().toUtc().toIso8601String(),
      );
      if (ref.mounted) {
        if (asset != null && automatic) {
          unawaited(syncAndroid(available: asset.version.name));
        }
        state = (
          status: asset != null
              ? UpdateStatus.available
              : !preview && ReleaseVersion.parse(current)?.preview == true
              ? UpdateStatus.awaitingStable
              : UpdateStatus.current,
          asset: asset,
        );
      }
    } on ReleaseRateLimit catch (e) {
      if (ref.mounted) {
        _retryAt = e.retryAt;
        state = (status: UpdateStatus.limited, asset: null);
      }
    } on Object catch (e) {
      if (ref.mounted) {
        state = (
          status: e is FormatException
              ? UpdateStatus.invalid
              : UpdateStatus.failed,
          asset: null,
        );
      }
    }
  }
}

final Provider<void> updateScheduleProvider = Provider.autoDispose<void>((ref) {
  final controller = ref.watch(updateProvider.notifier);
  unawaited(
    Future.microtask(() async {
      if (ref.mounted) await controller.check(automatic: true);
    }),
  );
  final timer = Timer.periodic(
    const Duration(hours: 1),
    (_) => unawaited(controller.resumed()),
  );
  ref.onDispose(timer.cancel);
});
