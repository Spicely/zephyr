import 'dart:async';
import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';

final Map<String, String> _webMemoryFiles = <String, String>{};

/// Runs `bootstrap` inside a Web-safe error boundary without importing `flutter_bugly` or `dart:io`.
void runGuardedApp(
  Future<void> Function() bootstrap, {
  required void Function(FlutterErrorDetails details) onException,
}) {
  FlutterError.onError = onException;
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    onException(FlutterErrorDetails(exception: error, stack: stack));
    return true;
  };
  runZonedGuarded<void>(
    () {
      unawaited(bootstrap());
    },
    (Object error, StackTrace stack) {
      onException(FlutterErrorDetails(exception: error, stack: stack));
    },
  );
}

/// Initializes native crash reporting (no-op on Web).
void initCrashReporter({String? androidAppId, String? iOSAppId}) {}

/// On Web, keep `Dio`'s default `BrowserHttpClientAdapter` and synchronous JSON transformer.
void configureDioForPlatform(Dio dio) {}

Future<({String supportPath, String compressPath})> initAppDirectories() async {
  return (supportPath: '', compressPath: '');
}

Future<String?> readLocalText(String filePath) async => _webMemoryFiles[filePath];

Future<void> writeLocalText(String filePath, String content) async {
  _webMemoryFiles[filePath] = content;
}

Future<int> computeTempCacheSizeBytes() async => 0;

bool localFileExistsSync(String? path) => false;

Future<bool> localFileExistsAsync(String? path) async => false;

Future<String> downloadUrlToLocalFile(
  Dio dio,
  String url,
  String savePath, {
  CancelToken? cancelToken,
  ValueChanged<double>? onProgress,
}) async {
  throw UnsupportedError('Direct local file download is not supported on Web');
}

ImageProvider? localFileImageProvider(String? path) => null;

Widget? buildLocalFileImage(
  String? path, {
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
}) => null;

/// Reads Android Walle APK Signing Block metadata (no-op on Web).
Future<Map<String, String>> readWalleChannelInfo() async => const <String, String>{};
