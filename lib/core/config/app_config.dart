import 'package:flutter/foundation.dart';

abstract final class AppConfig {
  static const env = String.fromEnvironment('APP_ENV');
  static const appName = String.fromEnvironment('APP_NAME', defaultValue: 'Zephyr');
  static const baseUrl = String.fromEnvironment('BASE_URL', defaultValue: 'https://api.example.com');
  static const baseUrlDev = String.fromEnvironment('BASE_URL_DEV', defaultValue: 'https://dev-api.example.com');
  static const channelAndroid = String.fromEnvironment('CHANNEL_ANDROID', defaultValue: 'DLXJJL001');
  static const channelIos = String.fromEnvironment('CHANNEL_IOS', defaultValue: 'DNXJ2IOS');
  static const appIdAndroid = String.fromEnvironment('APP_ID_ANDROID', defaultValue: '45');
  static const appIdIos = String.fromEnvironment('APP_ID_IOS', defaultValue: '46');

  static bool get isProd => env == 'prod' || (env.isEmpty && kReleaseMode);
  static String get activeBaseUrl => env.isNotEmpty ? baseUrl : (isProd ? baseUrl : baseUrlDev);
}
