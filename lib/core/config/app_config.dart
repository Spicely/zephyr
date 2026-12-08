import 'package:flutter/foundation.dart';

import '../platform/platform_adapter.dart';

/// Compile-time environment config with Android Walle APK Signing Block runtime overrides.
///
/// Precedence (high -> low):
/// 1. Android Walle APK Signing Block metadata (`domain`, `channel`, `projectId`, `uid`)
/// 2. Explicit `--dart-define` single-platform overrides (`CHANNEL`, `ID`)
/// 3. Compile-time platform defaults (`config/*.json` via `--dart-define-from-file`)
abstract final class AppConfig {
  static const env = String.fromEnvironment('APP_ENV');
  static const flavor = String.fromEnvironment('FLAVOR');
  static const appName = String.fromEnvironment('APP_NAME', defaultValue: 'Zephyr');
  static const baseUrl = String.fromEnvironment('BASE_URL', defaultValue: 'https://api.example.com');
  static const baseUrlDev = String.fromEnvironment('BASE_URL_DEV', defaultValue: 'https://dev-api.example.com');
  static const channel = String.fromEnvironment('CHANNEL');
  static const channelAndroid = String.fromEnvironment('CHANNEL_ANDROID', defaultValue: 'DLXJJL001');
  static const channelIos = String.fromEnvironment('CHANNEL_IOS', defaultValue: 'DNXJ2IOS');
  static const appId = String.fromEnvironment('ID');
  static const appIdAndroid = String.fromEnvironment('APP_ID_ANDROID', defaultValue: '45');
  static const appIdIos = String.fromEnvironment('APP_ID_IOS', defaultValue: '46');

  static bool _initialized = false;
  static String _walleDomain = '';
  static String _walleChannel = '';
  static String _walleProjectId = '';
  static String _walleUid = '';

  static bool get _isIos => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  static bool get isProd => env == 'prod' || (env.isEmpty && kReleaseMode);

  static String get localBaseUrl => env.isNotEmpty ? baseUrl : (isProd ? baseUrl : baseUrlDev);
  static String get localChannel => channel.isNotEmpty ? channel : (_isIos ? channelIos : channelAndroid);
  static String get localAppId => appId.isNotEmpty ? appId : (_isIos ? appIdIos : appIdAndroid);

  static String get activeBaseUrl => _walleDomain.isNotEmpty ? _walleDomain : localBaseUrl;
  static String get activeChannel => _walleChannel.isNotEmpty ? _walleChannel : localChannel;
  static String get activeAppId => _walleProjectId.isNotEmpty ? _walleProjectId : localAppId;
  static String get activeProjectId => activeAppId;
  static String get walleUid => _walleUid;

  static bool get hasWalleOverride =>
      _walleDomain.isNotEmpty || _walleChannel.isNotEmpty || _walleProjectId.isNotEmpty || _walleUid.isNotEmpty;

  /// Loads Android Walle APK overrides once during startup. Safe and idempotent on all platforms.
  static Future<void> init({Future<Map<String, String>> Function()? loader}) async {
    if (_initialized) return;
    _initialized = true;

    Map<String, String> info;
    try {
      info = await (loader ?? readWalleChannelInfo)();
    } catch (e) {
      debugPrint('AppConfig.init failed to read Walle metadata: $e');
      return;
    }

    final rawDomain = (info['domain'] ?? '').trim();
    if (rawDomain.isNotEmpty) {
      if (_isValidHttpUrl(rawDomain)) {
        _walleDomain = rawDomain;
      } else {
        debugPrint('AppConfig.init ignored invalid Walle domain: $rawDomain');
      }
    }
    _walleChannel = (info['channel'] ?? '').trim();
    _walleProjectId = (info['projectId'] ?? '').trim();
    _walleUid = (info['uid'] ?? '').trim();
  }

  static bool _isValidHttpUrl(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null) return false;
    final scheme = uri.scheme.toLowerCase();
    return (scheme == 'http' || scheme == 'https') && uri.host.isNotEmpty;
  }

  @visibleForTesting
  static void resetForTest() {
    _initialized = false;
    _walleDomain = '';
    _walleChannel = '';
    _walleProjectId = '';
    _walleUid = '';
  }
}
