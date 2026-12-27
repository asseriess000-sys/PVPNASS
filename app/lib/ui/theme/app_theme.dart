import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/ui/theme/appearance_cycle.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';

/// Темы приложения, собранные из токенов.
///
/// Одна типографика, форма элементов и шкала цвета действуют также в окнах
/// импорта, настройках и состоянии ошибки, независимо от фона пользователя.
abstract final class AppTheme {
  static const fontFamily = 'Inter';

  /// Первое окно Flutter уже учитывает выбранную палитру. Нативную
  /// заставку, которая предшествует запуску Flutter, рисует сама ОС.
  static Color loadingBackground({
    required ThemePreference mode,
    required Map<String, String> appearance,
    required Brightness platform,
    required DateTime now,
  }) {
    final day = switch (mode) {
      ThemePreference.light => true,
      ThemePreference.dark => false,
      ThemePreference.system => platform == Brightness.light,
      ThemePreference.scheduled => dayAt(
        now,
        readSchedule(appearance['ui.daySchedule']),
      ),
    };
    final style = savedStudioStyle(
      cycle: appearance[studioCycleKey],
      raw: appearance[studioKey],
      day: () => day,
    );
    if (day) return light(style).scaffoldBackgroundColor;
    if (appearance['ui.amoled'] == 'on') return Colors.black;
    return dark(style).scaffoldBackgroundColor;
  }

  static ThemeData dark([Map<String, String> style = const {}]) {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: PvColors.accent,
      onPrimary: PvColors.textPrimary,
      primaryContainer: PvColors.accentDeep,
      onPrimaryContainer: PvColors.textPrimary,
      secondary: PvColors.accentBright,
      onSecondary: PvColors.background,
      // Выбранный сегмент/чип: белый текст на фирменном малиновом (контраст ≈ 5,4:1).
      secondaryContainer: PvColors.accent,
      onSecondaryContainer: PvColors.textPrimary,
      // Ошибки — янтарные, а не красные: красный у нас занят брендом.
      error: PvColors.warning,
      onError: PvColors.onWarning,
      surface: PvColors.surface,
      onSurface: PvColors.textPrimary,
      onSurfaceVariant: PvColors.textSecondary,
      surfaceContainerHighest: PvColors.surfaceRaised,
      outline: PvColors.textDisabled,
      outlineVariant: Color(0xFF303035),
    );
    return _styled(scheme, PvColors.background, style);
  }

  static ThemeData light([Map<String, String> style = const {}]) {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: PvColors.accent,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFFFD9E2),
      onPrimaryContainer: PvColors.accentDeep,
      secondary: PvColors.accentDeep,
      onSecondary: Colors.white,
      secondaryContainer: PvColors.accentDeep,
      onSecondaryContainer: Colors.white,
      error: PvLightColors.warning,
      onError: Colors.white,
      surface: PvLightColors.surface,
      onSurface: PvLightColors.textPrimary,
      onSurfaceVariant: PvLightColors.textSecondary,
      surfaceContainerHighest: PvLightColors.surfaceRaised,
      outline: PvLightColors.textDisabled,
      outlineVariant: Color(0xFFE2E2E8),
    );
    return _styled(scheme, PvLightColors.background, style);
  }

  static ThemeData _styled(
    ColorScheme base,
    Color background,
    Map<String, String> style,
  ) {
    final dark = base.brightness == Brightness.dark;
    final color = accentOf(style);
    final black = dark && style['black'] == 'on';
    if (color == PvColors.accent) {
      return _base(base, black ? Colors.black : background);
    }
    // У произвольного цвета может быть недостаточный контраст с текстом.
    // Раздельно подбираем фон кнопки и оттенок для текста на поверхности.
    Color tone(double min, double max) {
      var c = color;
      for (var i = 0; i < 32; i++) {
        final l = c.computeLuminance();
        if (l >= min && l <= max) break;
        c = Color.lerp(c, l < min ? Colors.white : Colors.black, .09)!;
      }
      return c;
    }

    final primary = tone(.06, .14);
    final accent = dark ? tone(.40, 1) : tone(0, .105);
    Color tint(Color c, double a) =>
        Color.alphaBlend(color.withValues(alpha: a), c);
    final surface = dark ? tint(const Color(0xff141419), .055) : Colors.white;
    return _base(
      base.copyWith(
        primary: primary,
        onPrimary: Colors.white,
        secondary: accent,
        onSecondary: dark ? Colors.black : Colors.white,
        secondaryContainer: primary,
        onSecondaryContainer: Colors.white,
        primaryContainer: dark ? primary : tint(Colors.white, .16),
        onPrimaryContainer: dark ? Colors.white : accent,
        surface: surface,
        surfaceContainerHighest: dark
            ? tint(const Color(0xff27272e), .06)
            : tint(Colors.white, .045),
      ),
      black
          ? Colors.black
          : dark
          ? tint(const Color(0xff08080e), .025)
          : tint(Colors.white, .055),
    );
  }

  static ThemeData _base(ColorScheme scheme, Color background) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: background,
      splashFactory: NoSplash.splashFactory,
      hoverColor: scheme.secondary.withValues(alpha: .08),
      highlightColor: scheme.secondary.withValues(alpha: .12),
      focusColor: scheme.secondary.withValues(alpha: .23),
    );
    final text = base.textTheme.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );
    final type = text.copyWith(
      headlineLarge: text.headlineLarge?.copyWith(
        fontWeight: FontWeight.w700,
        fontSize: 32,
        height: 1.12,
        letterSpacing: -.85,
      ),
      headlineMedium: text.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        fontSize: 27,
        height: 1.18,
        letterSpacing: -.62,
      ),
      titleLarge: text.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        fontSize: 21,
        height: 1.2,
        letterSpacing: -.42,
      ),
      titleMedium: text.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        height: 1.3,
        letterSpacing: -.16,
      ),
      titleSmall: text.titleSmall?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
        height: 1.32,
      ),
      labelLarge: text.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
      ),
      labelMedium: text.labelMedium?.copyWith(
        fontWeight: FontWeight.w500,
        letterSpacing: 0,
      ),
      bodyLarge: text.bodyLarge?.copyWith(letterSpacing: -.10, height: 1.35),
      bodySmall: text.bodySmall?.copyWith(
        color: scheme.onSurfaceVariant,
        fontSize: 13,
        letterSpacing: 0,
      ),
      bodyMedium: text.bodyMedium?.copyWith(
        color: scheme.onSurfaceVariant,
        letterSpacing: 0,
        height: 1.36,
      ),
    );
    return base.copyWith(
      textTheme: type,
      appBarTheme: AppBarThemeData(
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: background,
        foregroundColor: scheme.onSurface,
        titleTextStyle: type.titleLarge,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? scheme.onSurface.withValues(alpha: .35)
              : Colors.white,
        ),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return scheme.onSurface.withValues(alpha: .08);
          }
          return states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurface.withValues(alpha: .19);
        }),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: scheme.secondary,
        thumbColor: scheme.secondary,
        inactiveTrackColor: scheme.onSurface.withValues(alpha: .13),
        overlayColor: scheme.secondary.withValues(alpha: .10),
        trackHeight: 4,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PvRadii.lg),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        titleTextStyle: type.titleLarge,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surfaceContainerHighest,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PvRadii.md),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: background,
        selectedColor: scheme.secondaryContainer,
        checkmarkColor: scheme.onSecondaryContainer,
        side: BorderSide(color: scheme.outlineVariant),
        shape: const StadiumBorder(),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      iconTheme: IconThemeData(color: scheme.onSurfaceVariant, size: 21),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: scheme.onSurfaceVariant,
          iconSize: 21,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        hintStyle: type.bodyMedium,
        fillColor: Color.alphaBlend(
          scheme.onSurface.withValues(alpha: .048),
          scheme.surface,
        ),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: scheme.outlineVariant),
          borderRadius: BorderRadius.circular(PvRadii.lg),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: scheme.secondary, width: 1.5),
          borderRadius: BorderRadius.circular(PvRadii.lg),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: type.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(PvRadii.lg),
          ),
        ),
      ),
      expansionTileTheme: ExpansionTileThemeData(
        iconColor: scheme.secondary,
        textColor: scheme.onSurface,
        collapsedIconColor: scheme.onSurfaceVariant,
        shape: const Border(),
        collapsedShape: const Border(),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(PvRadii.lg),
            ),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: scheme.secondary),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: scheme.secondary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(PvRadii.lg),
          ),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.secondary,
        linearTrackColor: scheme.onSurface.withValues(alpha: 0.14),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        margin: const EdgeInsets.only(top: 12),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PvRadii.lg),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
    );
  }
}
