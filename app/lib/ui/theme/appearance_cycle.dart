import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';

const studioCycleKey = 'ui.themeCycle';

/// Перечитываем часы при возвращении из сна. Окно перестроится только
/// при переходе границы, в том числе после ручной коррекции времени.
final Provider<bool> daylightProvider = Provider.autoDispose<bool>((ref) {
  final now = DateTime.now();
  final schedule = readSchedule(
    ref.watch(appearanceValueProvider('ui.daySchedule')),
  );
  final timer = Timer(Duration(seconds: 60 - now.second), ref.invalidateSelf);
  final life = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref
    ..onDispose(timer.cancel)
    ..onDispose(life.dispose);
  return dayAt(now, schedule);
});

final Provider<bool> _deviceLight = Provider.autoDispose<bool>((ref) {
  final observer = _BrightnessObserver(ref.invalidateSelf);
  final binding = WidgetsBinding.instance..addObserver(observer);
  ref.onDispose(() => binding.removeObserver(observer));
  return binding.platformDispatcher.platformBrightness == Brightness.light;
});

class _BrightnessObserver with WidgetsBindingObserver {
  _BrightnessObserver(this.notify);
  final VoidCallback notify;
  @override
  void didChangePlatformBrightness() => notify();
}

final Provider<bool> activeDayProvider = Provider.autoDispose<bool>((ref) {
  final mode = ref.watch(appPreferencesProvider.select((p) => p.theme));
  return switch (mode) {
    ThemePreference.light => true,
    ThemePreference.dark => false,
    ThemePreference.system => ref.watch(_deviceLight),
    ThemePreference.scheduled => ref.watch(daylightProvider),
  };
});
