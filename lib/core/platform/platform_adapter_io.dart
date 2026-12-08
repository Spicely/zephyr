import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bugly/flutter_bugly.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Runs `bootstrap` via `FlutterBugly` on Android/iOS and a clean zone/dispatcher guard on desktop OS.
void runGuardedApp(
  Future<void> Function() bootstrap, {
  required void Function(FlutterErrorDetails details) onException,
}) {
  if (Platform.isAndroid || Platform.isIOS) {
    FlutterBugly.postCatchedException(
      bootstrap,
      onException: onException,
    );
    return;
  }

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

/// Initializes `FlutterBugly` only on Android/iOS.
void initCrashReporter({String? androidAppId, String? iOSAppId}) {
  if (Platform.isAndroid || Platform.isIOS) {
    FlutterBugly.init(androidAppId: androidAppId, iOSAppId: iOSAppId);
  }
}

/// Configures native `IOHttpClientAdapter` connection pooling and `BackgroundTransformer`.
void configureDioForPlatform(Dio dio) {
  dio.transformer = BackgroundTransformer();
  dio.httpClientAdapter = IOHttpClientAdapter(
    createHttpClient: () => HttpClient()
      ..idleTimeout = const Duration(seconds: 15)
      ..maxConnectionsPerHost = 12,
  );
}

Future<({String supportPath, String compressPath})> initAppDirectories() async {
  final dir = await getApplicationSupportDirectory();
  final compressPath = p.join(dir.path, 'compress');
  await Directory(compressPath).create(recursive: true);
  return (supportPath: dir.path, compressPath: compressPath);
}

Future<String?> readLocalText(String filePath) async {
  if (filePath.isEmpty) return null;
  final file = File(filePath);
  if (!await file.exists()) return null;
  return file.readAsString();
}

Future<void> writeLocalText(String filePath, String content) async {
  if (filePath.isEmpty) return;
  final file = File(filePath);
  await file.parent.create(recursive: true);
  await file.writeAsString(content);
}

Future<int> _computeDirBytes(String rootPath) async {
  final dir = Directory(rootPath);
  if (!await dir.exists()) return 0;
  var total = 0;
  await for (final e in dir.list(recursive: true, followLinks: false)) {
    if (e is File) {
      try {
        total += (await e.stat()).size;
      } on FileSystemException {
        // Ignore transient cache files deleted concurrently.
      }
    }
  }
  return total;
}

Future<int> computeTempCacheSizeBytes() async {
  final dir = await getTemporaryDirectory();
  return Isolate.run(() => _computeDirBytes(dir.path));
}

bool localFileExistsSync(String? path) {
  final clean = (path ?? '').trim();
  if (clean.isEmpty) return false;
  return File(clean).existsSync();
}

Future<bool> localFileExistsAsync(String? path) async {
  final clean = (path ?? '').trim();
  if (clean.isEmpty) return false;
  return File(clean).exists();
}

Future<String> downloadUrlToLocalFile(
  Dio dio,
  String url,
  String savePath, {
  CancelToken? cancelToken,
  ValueChanged<double>? onProgress,
}) async {
  final target = File(savePath);
  if (await target.exists()) return savePath;
  await target.parent.create(recursive: true);
  final tmp = File('$savePath.tmp');
  var last = -1.0;
  try {
    await dio.download(
      url,
      tmp.path,
      cancelToken: cancelToken,
      onReceiveProgress: (count, total) {
        if (total <= 0 || onProgress == null) return;
        final next = (count / total).clamp(0.0, 1.0);
        if (next == 1.0 || (next - last).abs() >= 0.01) {
          last = next;
          onProgress(next);
        }
      },
    );
    await tmp.rename(savePath);
    return savePath;
  } catch (_) {
    if (await tmp.exists()) await tmp.delete();
    rethrow;
  }
}

ImageProvider? localFileImageProvider(String? path) {
  final clean = (path ?? '').trim();
  if (clean.isEmpty) return null;
  final file = File(clean);
  if (!file.existsSync()) return null;
  return FileImage(file);
}

Widget? buildLocalFileImage(
  String? path, {
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
}) {
  final clean = (path ?? '').trim();
  if (clean.isEmpty) return null;
  final file = File(clean);
  if (!file.existsSync()) return null;
  return Image.file(file, width: width, height: height, fit: fit);
}

const MethodChannel _walleChannel = MethodChannel('zephyr/walle');

/// Reads Walle APK Signing Block metadata (`channel`, `projectId`, `domain`, `uid`) on Android.
/// Safely returns an empty map on non-Android platforms or when the channel is unavailable.
Future<Map<String, String>> readWalleChannelInfo() async {
  if (!Platform.isAndroid) return const <String, String>{};
  try {
    final raw = await _walleChannel.invokeMapMethod<Object?, Object?>('getChannelInfo');
    if (raw == null || raw.isEmpty) return const <String, String>{};
    return <String, String>{
      for (final entry in raw.entries)
        if (entry.key is String && entry.value != null)
          entry.key as String: entry.value.toString().trim(),
    };
  } catch (_) {
    return const <String, String>{};
  }
}
