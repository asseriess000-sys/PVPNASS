import 'package:flutter/painting.dart';

// Дизайн-токены (план §7.1, docs/design-tokens.md): все «магические числа»
// оформления в одном месте. Экраны не пишут Color(0xFF...) сами, а берут отсюда —
// так дизайн меняется в одной точке.

/// Цвета тёмной темы (по умолчанию, D21).
abstract final class PvColors {
  static const background = Color(0xFF0C0C0F);
  static const surface = Color(0xFF151519);
  static const surfaceRaised = Color(0xFF202025);

  // Акцент из логотипа. Красный — это бренд, а НЕ «ошибка»:
  // ошибки показываем янтарным [warning] + иконкой + текстом.
  static const accent = Color(0xFFCF123F);
  static const accentBright = Color(0xFFFF5070);
  static const accentDeep = Color(0xFF8E0F36);
  static const accentGlow = Color(0x52FF174C); // rgba(255,23,76,.32)

  static const textPrimary = Color(0xFFF5F5F7);
  static const textSecondary = Color(0xFFA9A9B4);
  static const textDisabled = Color(0xFF52525B);

  static const signal = Color(0xFF28C38B);
  static const ring = Color(0xFFF2164C);
  static const warning = Color(0xFFFFB020);
  static const onWarning = Color(0xFF1A1200);

  /// Стекло: белый 4 % поверх фона.
  static const glassFill = Color(0x0AFFFFFF);
  static const glassEdgeTop = Color(0x1CFFFFFF); // 11 %
  static const glassEdgeBottom = Color(0x0AFFFFFF); // 4 %
}

/// Цвета светлой темы («жемчужная»). Детальная проработка — Этап 3.2b.
abstract final class PvLightColors {
  static const signal = Color(0xFF087B56);
  static const background = Color(0xFFF2F2F5);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceRaised = Color(0xFFF8F8FA);
  static const textPrimary = Color(0xFF111114);
  static const textSecondary = Color(0xFF55555E);
  static const textDisabled = Color(0xFFA1A1AA);
  static const glassFill = Color(0xB3FFFFFF);
  // Янтарный на белом плохо читается — для текста ошибок берём темнее.
  static const warning = Color(0xFFB25E00);
}

/// Радиусы скругления.
abstract final class PvRadii {
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 18.0;
}

/// Отступы — кратные 4.
abstract final class PvSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const xxl = 48.0;
}

/// Длительности анимаций (§7.1: 250–450 мс).
abstract final class PvDurations {
  static const fast = Duration(milliseconds: 250);
  static const normal = Duration(milliseconds: 350);
  static const slow = Duration(milliseconds: 450);
}

/// Радиусы размытия стекла.
abstract final class PvBlur {
  static const balanced = 16.0;
  static const panel = 24.0;
  static const hero = 32.0;
}

/// Три уровня «стекла» (§7.2): чем ниже уровень, тем меньше работы у видеокарты.
enum GlassQuality {
  /// Размытие фона + шейдер «жидкого» блика на кнопке.
  high,

  /// Размытие фона без шейдеров.
  balanced,

  /// Без размытия: плоские полупрозрачные панели. Для слабых устройств.
  low,
}

/// Тени.
abstract final class PvShadows {
  static const soft = [
    BoxShadow(color: Color(0x66000000), blurRadius: 24, offset: Offset(0, 8)),
  ];
  static const glow = [
    BoxShadow(color: PvColors.accentGlow, blurRadius: 32, spreadRadius: 2),
  ];
}
