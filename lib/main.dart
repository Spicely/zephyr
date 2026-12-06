import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bugly/flutter_bugly.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'core/theme/app_theme.dart';
import 'core/zephyr.dart';
import 'generated/l10n.dart';
import 'router/app_router.dart';

void main() {
  FlutterBugly.postCatchedException(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      await Future.wait([
        SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
        zephyr.init(),
      ]);
      SystemChrome.setSystemUIOverlayStyle(
        const SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.dark),
      );
      runApp(const ZephyrApp());
    },
    onException: (FlutterErrorDetails details) {
      if (!zephyr.isInitialized) {
        debugPrint('Bootstrap error: ${details.exception}\n${details.stack}');
        return;
      }
      final err = details.exception;
      if (err is DioException) {
        zephyr.error.dioError(err);
      } else {
        zephyr.error.report(err, stack: details.stack);
      }
    },
  );
}

class ZephyrApp extends StatelessWidget {
  const ZephyrApp({super.key});

  @override
  Widget build(BuildContext context) => ProviderScope(
    child: ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (context, _) => MaterialApp.router(
        title: zephyr.config.appName,
        routerConfig: AppRouter.router,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.light,
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          S.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        localeResolutionCallback: (locale, supported) {
          if (locale == null) return supported.first;
          for (final item in supported) {
            if (item.languageCode == locale.languageCode) return item;
          }
          return supported.first;
        },
        builder: FlutterSmartDialog.init(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    ),
  );
}
