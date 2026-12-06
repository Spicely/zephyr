import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:logger/logger.dart';
import 'package:open_file/open_file.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../widgets/cached_image.dart';
import '../widgets/dialogs/permission_dialog.dart';
import '../widgets/dialogs/upgrade_dialog.dart';
import '../widgets/widget_theme.dart';
import 'config/app_config.dart';
import 'database/app_database.dart';
import 'database/app_prefs.dart';
import 'exceptions.dart';
import 'mixins/permission_mixin.dart';
import 'models/download_task.dart';
import 'models/sdk_config.dart';
import 'models/upgrade_info.dart';

part 'network/api_client.dart';
part 'network/api_service.dart';
part 'services/app_updater.dart';
part 'services/toolkit.dart';

class RuntimeConfig {
  RuntimeConfig._();

  bool _isInit = false;
  late final Directory directory;
  late final String compressedOutputPath;
  String appName = AppConfig.appName;
  final SdkConfig sdkConfig = SdkConfig();

  Future<void> init() async {
    if (_isInit) return;
    _isInit = true;
    directory = await getApplicationSupportDirectory();
    compressedOutputPath = p.join(directory.path, 'compress');
    await Directory(compressedOutputPath).create(recursive: true);
  }
}

class StorageHub {
  StorageHub._();
  final database = AppDatabase();
  late AppPrefs config;
  Future<void> init() async => config = await AppPrefs.create(database);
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
        SmartDialog.showToast('积分余额不足');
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
    await Future.wait([config.init(), tools.init(), db.init()]);
    apis.init();
    widgetTheme.loadFailWidget = (_, _, reload) => Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CachedImage(assetUrl: 'assets/images/offline.png', width: 196),
          const SizedBox(height: 10),
          ElevatedButton(onPressed: reload, child: const Text('重试')),
        ],
      ),
    );
    _initialized = true;
  }
}

final zephyr = ZephyrCore._();
final utils = zephyr;
