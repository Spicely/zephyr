import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:logger/logger.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_file/open_file.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../generated/l10n.dart';
import '../widgets/dialogs/permission_dialog.dart';
import '../widgets/dialogs/upgrade_dialog.dart';
import '../widgets/feedback/widget_theme.dart';
import '../widgets/media/cached_image.dart';
import 'config/app_config.dart';
import 'database/app_database.dart';
import 'database/app_prefs.dart';
import 'exceptions.dart';
import 'mixins/permission_mixin.dart';
import 'models/download_task.dart';
import 'models/sdk_config.dart';
import 'models/upgrade_info.dart';
import 'platform/platform_adapter.dart';

part 'network/api_client.dart';
part 'network/api_service.dart';
part 'services/app_updater.dart';
part 'services/toolkit.dart';

class RuntimeConfig {
  RuntimeConfig._();

  bool _isInit = false;
  String directoryPath = '';
  String compressedOutputPath = '';
  String appName = AppConfig.appName;
  String get baseUrl => AppConfig.activeBaseUrl;
  String get channel => AppConfig.activeChannel;
  String get appId => AppConfig.activeAppId;
  String get uid => AppConfig.walleUid;
  final SdkConfig sdkConfig = SdkConfig();

  Future<void> init() async {
    if (_isInit) return;
    _isInit = true;
    if (kIsWeb) {
      directoryPath = '';
      compressedOutputPath = '';
      return;
    }
    final dirs = await initAppDirectories();
    directoryPath = dirs.supportPath;
    compressedOutputPath = dirs.compressPath;
  }
}

class StorageHub {
  StorageHub._();

  AppDatabase? _database;
  AppDatabase get database => _database ??= AppDatabase();
  AppPrefs config = AppPrefs.memory();

  Future<void> init() async {
    if (kIsWeb) return;
    config = await AppPrefs.create(database);
  }
}

class ErrorReporter {
  ErrorReporter._();

  void dioError(DioException e) => zephyr.logger.e(e);

  void error(Object err) {
    SmartDialog.dismiss(status: SmartStatus.loading);
    zephyr.logger.e(err);
    switch (err) {
      case ToastException(:final message):
        SmartDialog.showToast(message);
      case PermissionException():
        SmartDialog.show(clickMaskDismiss: false, backType: SmartBackType.block, builder: (_) => PermissionDialog(exception: err));
      case InsufficientPointsException():
        SmartDialog.showToast(S.current.insufficientPoints);
      case DioException(:final message) when message != null && message.isNotEmpty:
        SmartDialog.showToast(message);
      case LoginCancelException() || _:
        break;
    }
  }

  Future<void> report(Object err, {StackTrace? stack}) async => zephyr.logger.e(err, stackTrace: stack);
}

class ZephyrCore {
  ZephyrCore._();

  final Toolkit tools = Toolkit._();
  final AppUpdater upgrade = AppUpdater._();
  final Logger logger = Logger(
    level: kReleaseMode ? Level.warning : Level.trace,
    printer: PrettyPrinter(methodCount: 0, errorMethodCount: 8, lineLength: 120),
  );
  final RuntimeConfig config = RuntimeConfig._();
  final ErrorReporter error = ErrorReporter._();
  final ApiService apis = ApiService._();
  final StorageHub db = StorageHub._();

  bool _initialized = false;
  bool get isInitialized => _initialized;

  Future<void> init() async {
    if (_initialized) return;
    final sysCode = PlatformDispatcher.instance.locale.languageCode;
    final initLocale = S.delegate.supportedLocales.any((l) => l.languageCode == sysCode)
        ? Locale(sysCode)
        : const Locale('zh');
    await Future.wait([AppConfig.init(), config.init(), tools.init(), db.init(), S.load(initLocale)]);
    apis.init();
    widgetTheme.loadFailWidget = (ctx, _, reload) => Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CachedImage(assetUrl: 'assets/images/offline.png', width: 196),
          const SizedBox(height: 10),
          ElevatedButton(onPressed: reload, child: Text(S.maybeOf(ctx)?.retry ?? S.current.retry)),
        ],
      ),
    );
    _initialized = true;
  }
}

final zephyr = ZephyrCore._();
final utils = zephyr;
