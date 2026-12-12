import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';

/// Темы приложения, собранные из токенов.
///
/// Material 3 даёт нам готовые кнопки, поля, переключатели, а мы
/// перекрашиваем их в фирменные цвета. Стеклянные виджеты — Этап 3.1.
abstract final class AppTheme {
  static const fontFamily = 'Inter';

  static ThemeData dark() {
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
    return _base(scheme, PvColors.background);
  }

  static ThemeData light() {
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
    return _base(scheme, PvLightColors.background);
  }

  static ThemeData _base(ColorScheme scheme, Color background) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: background,
      splashFactory: InkSparkle.splashFactory,
    );
    final text = base.textTheme.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );
    return base.copyWith(
      textTheme: text.copyWith(
        headlineMedium: text.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
          fontSize: 26,
          letterSpacing: -0.7,
        ),
        titleLarge: text.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          fontSize: 20,
          letterSpacing: -0.45,
        ),
        bodySmall: text.bodySmall?.copyWith(
          color: scheme.onSurfaceVariant,
          fontSize: 13,
          letterSpacing: 0,
        ),
        bodyMedium: text.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
          height: 1.4,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PvRadii.lg),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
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
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PvRadii.sm),
        ),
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
        hintStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        fillColor: background,
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: scheme.outlineVariant),
          borderRadius: BorderRadius.circular(PvRadii.sm),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: scheme.secondary),
          borderRadius: BorderRadius.circular(PvRadii.sm),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(PvRadii.sm),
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
              borderRadius: BorderRadius.circular(PvRadii.sm),
            ),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: scheme.secondary),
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
          borderRadius: BorderRadius.circular(PvRadii.md),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
    );
  }
}
