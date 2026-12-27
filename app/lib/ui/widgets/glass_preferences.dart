import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/settings/appearance_storage.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';

// Riverpod exports the family builder, but not its implementation type.
// ignore: specify_nonobvious_property_types
final optionProvider = StreamProvider.family<String?, String>(
  (ref, key) => ref.watch(appDatabaseProvider).settingsDao.watch(key),
);

/// До первого события Drift видим тот же акцент и плотность поверхностей,
/// что при закрытии. После сброса null из БД важнее снимка старой темы.
final initialAppearanceProvider = Provider<Map<String, String>>(
  (ref) => const {},
);

final _appearance = StreamProvider<Map<String, String>>(
  (ref) => AppearanceStorage.watch(ref.watch(appDatabaseProvider)),
);

final appearanceReadyProvider = Provider<bool>((ref) {
  return ref.watch(_appearance.select((state) => state.hasValue)) ||
      ref.watch(initialAppearanceProvider).isNotEmpty;
});

// Riverpod не экспортирует тип фабрики family.
// ignore: specify_nonobvious_property_types
final appearanceValueProvider = Provider.family<String?, String>((ref, key) {
  final observed = ref.watch(
    _appearance.select((state) => (state.hasValue, state.value?[key])),
  );
  return observed.$1 ? observed.$2 : ref.watch(initialAppearanceProvider)[key];
});

final reduceTransparencyProvider = Provider<bool>(
  (ref) => ref.watch(appearanceValueProvider('ui.reduceTransparency')) == 'on',
);

final glassQualityProvider = NotifierProvider<QualityController, GlassQuality>(
  QualityController.new,
);

/// Ждём локальную настройку, чтобы не запустить движение на первом кадре
/// у пользователя, который отключил эффекты.
final motionAllowedProvider = Provider<bool>((ref) {
  return ref.watch(appearanceReadyProvider) &&
      ref.watch(appearanceValueProvider('ui.motion')) != 'off';
});

class QualityController extends Notifier<GlassQuality> {
  @override
  GlassQuality build() {
    final name = ref.watch(appearanceValueProvider('ui.glass'));
    for (final level in GlassQuality.values) {
      if (level.name == name) return level;
    }
    // Замеряем время работы кадра, исключая паузы неподвижного окна.
    var frames = 0;
    var slow = 0;
    var degraded = false;
    void timings(List<FrameTiming> batch) {
      if (degraded) return;
      for (final frame in batch) {
        frames++;
        if (frame.rasterDuration.inMicroseconds > 18182 ||
            frame.buildDuration.inMicroseconds > 18182) {
          slow++;
        }
        if (frames < 90) continue;
        if (slow >= 9) {
          degraded = true;
          state = GlassQuality.low;
          return;
        }
        frames = 0;
        slow = 0;
      }
    }

    SchedulerBinding.instance.addTimingsCallback(timings);
    ref.onDispose(
      () => SchedulerBinding.instance.removeTimingsCallback(timings),
    );
    return GlassQuality.balanced;
  }
}
