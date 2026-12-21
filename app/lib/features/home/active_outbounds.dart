import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/features/home/android_session_readings.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/glass_card.dart';

typedef _Snapshot = ({List<(int, int)> items, int more});

_Snapshot? _decode(String? source) {
  if (source == null || source.length > 256) return null;
  final data = jsonDecode(source);
  if (data case {'items': final List<Object?> items, 'more': final int more}) {
    if (items.length > 3 || more < 0 || (items.length < 3 && more > 0)) {
      return null;
    }
    final visible = <(int, int)>[];
    var previous = 0;
    for (final item in items) {
      if (item case [final int index, final int count]
          when index > previous && count > 0) {
        visible.add((index, count));
        previous = index;
      } else {
        return null;
      }
    }
    return (items: visible, more: more);
  }
  return null;
}

// Riverpod не экспортирует тип фабрики параметризованного провайдера.
// ignore: specify_nonobvious_property_types
final _active = StreamProvider.autoDispose.family<_Snapshot?, int>(
  (ref, node) => sessionReadings<_Snapshot>(
    ref,
    node,
    period: 2,
    load: () async => _decode(
      await AndroidVpnEngine.channel.invokeMethod<String>(
        'activeOutbounds',
        node,
      ),
    ),
  ),
);

class ActiveOutbounds extends StatelessWidget {
  const ActiveOutbounds({super.key});
  static const setting = 'ui.activeOutbounds';

  @override
  Widget build(BuildContext context) =>
      AndroidSessionReading(setting: setting, builder: _content);

  Widget _content(BuildContext context, WidgetRef ref, int node) {
    final data = ref.watch(_active(node)).value;
    if (data == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final labels = [
      if (data.items.isEmpty) l.nativeNoOutbounds,
      for (final (index, count) in data.items)
        l.nativeOutboundCount(index, count),
      if (data.more > 0) l.nativeOutboundMore(data.more),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.route_outlined,
              size: 20,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.nativeActiveOutbounds,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      for (final text in labels)
                        Text(text, style: theme.textTheme.bodySmall),
                    ],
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
