import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';

void main() {
  for (final theme in [AppTheme.light(), AppTheme.dark()]) {
    test('Readable text pairs in ${theme.brightness}', () {
      final s = theme.colorScheme;
      for (final (fg, bg) in [
        (s.onPrimary, s.primary),
        (s.secondary, s.surface),
        (s.onSurface, s.surface),
        (s.onSurfaceVariant, s.surface),
        (s.error, s.surface),
        (s.onSecondaryContainer, s.secondaryContainer),
      ]) {
        final a = fg.computeLuminance();
        final b = bg.computeLuminance();
        expect(
          (max(a, b) + 0.05) / (min(a, b) + 0.05),
          greaterThanOrEqualTo(4.5),
          reason: '$fg on $bg',
        );
      }
    });
  }
}
