import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';

/// Берём такт из штатной статистики VPN. Для каждого показателя на главной
/// и в списке один общий источник, без таймеров и фоновых запросов.
Stream<T?> sessionReadings<T>(
  Ref ref,
  int node, {
  required int period,
  required Future<T?> Function() load,
}) {
  final engine = ref.watch(vpnEngineProvider);
  final updates = StreamController<T?>();
  var generation = 0;
  int? pending;
  var visible = true;
  bool current(int stamp) =>
      ref.mounted &&
      visible &&
      stamp == generation &&
      engine.current.phase == VpnPhase.connected &&
      engine.current.nodeId == node &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  Future<void> read() async {
    final stamp = generation;
    if (!current(stamp) || pending == stamp) return;
    pending = stamp;
    try {
      final result = await load();
      if (current(stamp)) updates.add(result);
    } on Object {
      if (current(stamp)) updates.add(null);
    } finally {
      if (pending == stamp) pending = null;
    }
  }

  ref
    ..onCancel(() {
      generation++;
      visible = false;
    })
    ..onResume(() {
      visible = true;
      unawaited(read());
    })
    ..onDispose(() => unawaited(updates.close()))
    ..listen(
      sessionProvider.select((event) {
        final value = event.value;
        if (value?.phase != VpnPhase.connected || value?.nodeId != node) {
          return null;
        }
        return value!.seconds ~/ period;
      }),
      (_, tick) {
        if (tick != null) unawaited(read());
      },
    );
  unawaited(read());
  return updates.stream;
}

class AndroidSessionReading extends ConsumerWidget {
  const AndroidSessionReading({
    required this.setting,
    required this.builder,
    super.key,
  });
  final String setting;
  final Widget Function(BuildContext, WidgetRef, int) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(vpnEngineProvider);
    if (engine is! AndroidVpnEngine ||
        ref.watch(optionProvider(setting)).value != 'on' ||
        !TickerMode.valuesOf(context).enabled ||
        ModalRoute.isCurrentOf(context) == false) {
      return const SizedBox.shrink();
    }
    final node = ref.watch(
      sessionProvider.select((_) {
        // Пока опция выключена, Riverpod может хранить устаревший снимок.
        // Само ядро уже знает о завершении сеанса или смене узла.
        final value = engine.current;
        return value.phase == VpnPhase.connected ? value.nodeId : null;
      }),
    );
    if (node == null) return const SizedBox.shrink();
    return _VisibleReading(node: node, builder: builder);
  }
}

class _VisibleReading extends ConsumerStatefulWidget {
  const _VisibleReading({required this.node, required this.builder});
  final int node;
  final Widget Function(BuildContext, WidgetRef, int) builder;
  @override
  ConsumerState<_VisibleReading> createState() => _VisibleReadingState();
}

class _VisibleReadingState extends ConsumerState<_VisibleReading> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: (_) => setState(() {}));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return const SizedBox.shrink();
    }
    return widget.builder(context, ref, widget.node);
  }
}
