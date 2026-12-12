import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/router.dart';
import 'package:pvpnass/app/subscription_refresh.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';

/// Корневой виджет: тема, язык и навигация.
class PvpnassApp extends ConsumerStatefulWidget {
  const PvpnassApp({this.autoRefresh = false, super.key});

  final bool autoRefresh;

  @override
  ConsumerState<PvpnassApp> createState() => _PvpnassAppState();
}

class _PvpnassAppState extends ConsumerState<PvpnassApp> {
  // Роутер создаём один раз: если пересоздавать его при каждой перестройке,
  // приложение «забудет», на каком экране было.
  late final GoRouter _router = buildRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.autoRefresh) ref.watch(subscriptionRefreshProvider);
    final prefs = ref.watch(appPreferencesProvider);
    final code = prefs.language.languageCode;

    return MaterialApp.router(
      routerConfig: _router,
      builder: (context, child) =>
          TooltipVisibility(visible: false, child: child!),
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: switch (prefs.theme) {
        ThemePreference.dark => ThemeMode.dark,
        ThemePreference.light => ThemeMode.light,
        ThemePreference.system => ThemeMode.system,
      },
      // null = язык системы; Flutter сам выберет подходящий из поддерживаемых.
      locale: code == null ? null : Locale(code),
      // Свои строки + системные строки Material/Cupertino/Widgets на ru/en
      // (кнопки «Отмена», подсказки и т.п.). Делегаты берём из material_ui,
      // а не из сгенерированного списка: тот ссылается на старый
      // flutter_localizations, несовместимый с MaterialApp из material_ui.
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      localeResolutionCallback: resolveLocale,
    );
  }
}

/// Язык системы → язык приложения. Русский — для русского и близких языков
/// (украинский, белорусский, казахский: там чаще понимают русский, чем английский);
/// всё остальное — английский.
Locale resolveLocale(Locale? device, Iterable<Locale> supported) {
  const russianSpeaking = {
    'ru',
    'uk',
    'be',
    'kk',
    'ky',
    'uz',
    'tg',
    'hy',
    'az',
  };
  if (device != null && russianSpeaking.contains(device.languageCode)) {
    return const Locale('ru');
  }
  return const Locale('en');
}
