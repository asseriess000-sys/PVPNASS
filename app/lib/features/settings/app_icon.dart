import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

class LauncherIconPicker extends StatefulWidget {
  const LauncherIconPicker({super.key});
  @override
  State<LauncherIconPicker> createState() => _LauncherIconPickerState();
}

class _LauncherIconPickerState extends State<LauncherIconPicker> {
  static const _channel = MethodChannel('pvpnass/preferences');
  int? selected;
  bool pending = false;
  @override
  void initState() {
    super.initState();
    unawaited(_read());
  }

  Future<void> _read([int? icon]) async {
    if (pending) return;
    // Не разрешаем новую запись, пока Android ещё читает текущий ярлык.
    // Иначе запоздалый результат чтения отменит выделение нового варианта.
    setState(() => pending = true);
    try {
      final result = await _channel.invokeMethod<int>(
        icon == null ? 'icon' : 'setIcon',
        icon,
      );
      if (mounted && result != null) setState(() => selected = result);
    } on Object {
      if (mounted && icon != null) {
        notice(
          context,
          AppLocalizations.of(context).storageFailed,
          kind: NoticeKind.error,
        );
      }
    } finally {
      if (mounted) setState(() => pending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final labels = [l.styleIconBase, l.styleIconAurora, l.styleIconMint];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OptionHelpLabel(
            title: l.styleIcon,
            message: l.styleIconNote,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final (index, label) in labels.indexed)
                  ChoiceChip(
                    selected: selected == index,
                    showCheckmark: false,
                    labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                    avatar: index == 0
                        ? Image.asset('assets/images/logo.png', cacheWidth: 72)
                        : CustomPaint(
                            painter: _LauncherBadge(mint: index == 2),
                            size: const Size.square(24),
                          ),
                    label: Text(label),
                    onSelected: pending ? null : (_) => _read(index),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 8, end: 12),
            child: Text(
              l.styleIconNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

/// Контуры и цвета Android VectorDrawable icon_aurora и icon_mint.
/// Миниатюра доступна сразу, без переключения системного ярлыка.
class _LauncherBadge extends CustomPainter {
  const _LauncherBadge({required this.mint});
  final bool mint;

  static final _plate = Path()
    ..moveTo(30, 3)
    ..lineTo(78, 3)
    ..quadraticBezierTo(105, 3, 105, 30)
    ..lineTo(105, 78)
    ..quadraticBezierTo(105, 105, 78, 105)
    ..lineTo(30, 105)
    ..quadraticBezierTo(3, 105, 3, 78)
    ..lineTo(3, 30)
    ..quadraticBezierTo(3, 3, 30, 3)
    ..close();
  static final _shield = Path()
    ..moveTo(54, 15)
    ..lineTo(87, 28)
    ..lineTo(87, 51)
    ..cubicTo(87, 72, 74, 86, 54, 95)
    ..cubicTo(34, 86, 21, 72, 21, 51)
    ..lineTo(21, 28)
    ..close();
  static final _inside = Path()
    ..moveTo(54, 21)
    ..lineTo(81, 32)
    ..lineTo(81, 51)
    ..quadraticBezierTo(81, 76, 54, 88)
    ..quadraticBezierTo(27, 76, 27, 51)
    ..lineTo(27, 32)
    ..close();
  static final _letter = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(39, 73)
    ..lineTo(48, 36)
    ..lineTo(64, 36)
    ..cubicTo(76, 36, 76, 56, 62, 59)
    ..lineTo(50, 59)
    ..lineTo(46, 73)
    ..close()
    ..moveTo(52, 51)
    ..lineTo(62, 51)
    ..cubicTo(67, 51, 69, 43, 63, 43)
    ..lineTo(54, 43)
    ..close();
  static final _point = Path()
    ..moveTo(55, 64)
    ..lineTo(65, 64)
    ..lineTo(53, 78)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final plate = mint ? const Color(0xff092d2b) : const Color(0xff211739);
    final accent = mint ? const Color(0xff5ae8c1) : const Color(0xffae90ff);
    final mark = mint ? const Color(0xffedfffa) : const Color(0xfff8f3ff);
    final ink = Paint();
    final side = size.shortestSide;
    canvas
      ..save()
      ..translate((size.width - side) / 2, (size.height - side) / 2)
      ..scale(side / 108)
      ..drawPath(_plate, ink..color = plate)
      ..drawPath(_shield, ink..color = accent)
      ..drawPath(_inside, ink..color = plate)
      ..drawPath(_letter, ink..color = mark)
      ..drawPath(_point, ink..color = accent)
      ..restore();
  }

  @override
  bool shouldRepaint(_LauncherBadge old) => mint != old.mint;
}
