import 'package:material_ui/material_ui.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:go_router/go_router.dart';

import '../features/browser/browser_page.dart';
import '../features/home/home_page.dart';
import '../features/splash/splash_page.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

abstract final class Routes {
  static const splash = '/splash';
  static const home = '/home';
  static const browser = '/browser';
}

abstract final class AppRouter {
  static const String initial = Routes.splash;

  static final GoRouter router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initial,
    observers: [FlutterSmartDialog.observer],
    routes: [
      GoRoute(path: Routes.splash, name: Routes.splash, builder: (_, _) => const SplashPage()),
      GoRoute(path: Routes.home, name: Routes.home, builder: (_, _) => const HomePage()),
      GoRoute(
        path: Routes.browser,
        name: Routes.browser,
        builder: (_, state) => BrowserPage(
          url: state.uri.queryParameters['url'] ?? '',
          title: state.uri.queryParameters['title'] ?? '',
        ),
      ),
    ],
  );
}
