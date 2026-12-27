import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/app_updates.dart';
import 'package:pvpnass/app/router.dart';
import 'package:pvpnass/app/routing_refresh.dart';
import 'package:pvpnass/app/subscription_refresh.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/app_theme.dart';
import 'package:pvpnass/ui/theme/appearance_cycle.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/ambient_clock.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';

/// Корневой виджет: тема, язык и навигация.
class PvpnassApp extends ConsumerStatefulWidget {
  const PvpnassApp({this.autoRefresh = false, super.key});

  final bool autoRefresh;

  @override
  ConsumerState<PvpnassApp> createState() => _PvpnassAppState();
}

class _PvpnassAppState extends ConsumerState<PvpnassApp>
    with WidgetsBindingObserver {
  // Роутер создаём один раз: если пересоздавать его при каждой перестройке,
  // приложение «забудет», на каком экране было.
  late final GoRouter _router = buildRouter();

  @override
  void initState() {
    super.initState();
    if (widget.autoRefresh) WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (widget.autoRefresh && state == AppLifecycleState.resumed) {
      unawaited(ref.read(updateProvider.notifier).resumed());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.autoRefresh) {
      ref
        ..watch(subscriptionRefreshProvider)
        ..watch(routingRefreshProvider)
        ..watch(updateScheduleProvider);
    }
    final prefs = ref.watch(appPreferencesProvider);
    final style = ref.watch(studioProvider);
    final size =
        int.tryParse(ref.watch(appearanceValueProvider('ui.font')) ?? '') ??
        100;
    final code = prefs.language.languageCode;
    // Учитываем обе настройки даже в диалогах и второстепенных экранах,
    // которые получают информацию о движении только из MediaQuery.
    final reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        ref.watch(appearanceValueProvider('ui.motion')) == 'off';

    return MaterialApp.router(
      routerConfig: _router,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value:
            (Theme.of(context).brightness == Brightness.dark
                    ? SystemUiOverlayStyle.light
                    : SystemUiOverlayStyle.dark)
                .copyWith(
                  statusBarColor: Colors.transparent,
                  systemNavigationBarColor: Colors.transparent,
                  systemNavigationBarDividerColor: Colors.transparent,
                  systemNavigationBarContrastEnforced: false,
                ),
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: reduceMotion,
            textScaler: size == 100
                ? MediaQuery.textScalerOf(context)
                : TextScaler.linear(
                    MediaQuery.textScalerOf(context).scale(14) /
                        14 *
                        size.clamp(85, 130) /
                        100,
                  ),
          ),
          child: DecorationActivity(
            pauseWhenIdle: Theme.of(context).platform != TargetPlatform.android,
            child: TooltipVisibility(
              visible: switch (Theme.of(context).platform) {
                TargetPlatform.linux ||
                TargetPlatform.windows ||
                TargetPlatform.macOS => true,
                _ => false,
              },
              child: child!,
            ),
          ),
        ),
      ),
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: AppTheme.light(style),
      darkTheme: AppTheme.dark(
        ref.watch(appearanceValueProvider('ui.amoled')) == 'on'
            ? {...style, 'black': 'on'}
            : style,
      ),
      themeAnimationDuration: reduceMotion ? Duration.zero : PvDurations.fast,
      themeAnimationCurve: Curves.easeOutCubic,
      themeMode: switch (prefs.theme) {
        ThemePreference.dark => ThemeMode.dark,
        ThemePreference.light => ThemeMode.light,
        ThemePreference.system => ThemeMode.system,
        ThemePreference.scheduled =>
          ref.watch(daylightProvider) ? ThemeMode.light : ThemeMode.dark,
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
