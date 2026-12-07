import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'core/platform/platform_adapter.dart';
import 'core/theme/app_theme.dart';
import 'core/zephyr.dart';
import 'features/home/global_controller.dart';
import 'generated/l10n.dart';
import 'router/app_router.dart';

void main() {
  runGuardedApp(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      final isMobileNative = !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS);
      await Future.wait([
        if (isMobileNative)
          SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
        zephyr.init(),
      ]);
      if (isMobileNative) {
        SystemChrome.setSystemUIOverlayStyle(
          const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
          ),
        );
      }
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
      builder: (context, _) => Consumer(
        builder: (context, ref, _) {
          final locale = ref.watch(globalControllerProvider.select((s) => s.locale));
          return MaterialApp.router(
            title: zephyr.config.appName,
            routerConfig: AppRouter.router,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: ThemeMode.light,
            locale: locale,
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              S.delegate,
            ],
            supportedLocales: S.delegate.supportedLocales,
            localeResolutionCallback: (deviceLocale, supported) {
              if (deviceLocale == null) return supported.first;
              for (final item in supported) {
                if (item.languageCode == deviceLocale.languageCode) return item;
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
          );
        },
      ),
    ),
  );
}
