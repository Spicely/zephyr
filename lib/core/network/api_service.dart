part of '../zephyr.dart';

class ApiService {
  final ApiClient client = ApiClient._(debug: kDebugMode);

  ApiService._();

  void init() {
    client.baseUrl = AppConfig.activeBaseUrl;

    client.headerBuilder = () async {
      final isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
      return {
        'channel': isIos ? AppConfig.channelIos : AppConfig.channelAndroid,
        'appId': isIos ? AppConfig.appIdIos : AppConfig.appIdAndroid,
      };
    };

    client.responseValidator = (data) {
      if (data is! Map<String, dynamic>) {
        throw DioException(
          requestOptions: RequestOptions(),
          error: 'invalid_response',
          message: 'Response payload must be a JSON object.',
        );
      }
      if (data['code'] == 100) return data['data'];
      throw DioException(
        requestOptions: RequestOptions(),
        error: data['code'],
        message: data['message']?.toString(),
      );
    };
  }

  Future<dynamic> login(dynamic data) => client.request('/login', data: data);
}
