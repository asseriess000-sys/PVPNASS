import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/features/home/home_screen.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

/// Карта экранов приложения (go_router). Адрес экрана — как путь на сайте:
/// '/' — главная; позже добавятся '/subscriptions', '/settings', '/import' …
/// Это же пригодится для deep links (`pvpnass://add?url=…` → экран импорта).
GoRouter buildRouter() => GoRouter(
  routes: [GoRoute(path: '/', builder: (context, state) => const HomeScreen())],
  errorBuilder: (context, state) => Scaffold(
    body: Center(child: Text(AppLocalizations.of(context).errorPageNotFound)),
  ),
);
