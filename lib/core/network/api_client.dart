part of '../zephyr.dart';

typedef HttpHeaderBuilder = Future<Map<String, String>> Function();
typedef HttpResponseValidator = dynamic Function(dynamic responseData);

enum HttpMethod { get, post, put, patch, delete }

class ApiClient {
  final bool debug;

  ApiClient._({this.debug = false}) {
    _dio.transformer = BackgroundTransformer();
    _dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () => HttpClient()
        ..idleTimeout = const Duration(seconds: 15)
        ..maxConnectionsPerHost = 12,
    );
    if (debug) {
      _dio.interceptors.add(PrettyDioLogger(requestBody: true, responseBody: true, compact: true));
    }
  }

  final Dio _dio = Dio(
    BaseOptions(
      sendTimeout: const Duration(seconds: 10),
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      responseType: ResponseType.json,
      validateStatus: (s) => s != null && s >= 200 && s < 300,
    ),
  );

  final Map<String, Future<dynamic>> _inflight = {};

  Dio get rawDio => _dio;
  String get baseUrl => _dio.options.baseUrl;
  set baseUrl(String v) => _dio.options.baseUrl = v;
  set receiveTimeout(Duration t) => _dio.options.receiveTimeout = t;
  set connectTimeout(Duration t) => _dio.options.connectTimeout = t;

  HttpHeaderBuilder? headerBuilder;
  HttpResponseValidator? responseValidator;

  Future<T> request<T>(
    String url, {
    dynamic data,
    HttpMethod method = HttpMethod.post,
    Map<String, dynamic>? headers,
    String? contentType,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
    ProgressCallback? onSendProgress,
    ResponseType? responseType,
    T Function(dynamic)? convert,
    bool dedupe = true,
    int maxRetries = 1,
  }) async {
    final payload = data ?? (method == HttpMethod.get ? null : const <String, dynamic>{});
    final mergedHeaders = <String, dynamic>{if (headerBuilder != null) ...await headerBuilder!(), ...?headers};
    final ct = contentType ?? Headers.jsonContentType;
    final canDedupe = dedupe && cancelToken == null && payload is! FormData && payload is! Stream;
    final key = canDedupe ? _buildKey<T>(url, method, payload, mergedHeaders, ct, responseType) : null;

    if (key != null && _inflight.containsKey(key)) {
      return await _inflight[key]! as T;
    }

    Future<T> run() async {
      var attempt = 0;
      while (true) {
        try {
          final res = await _dio.request<dynamic>(
            url,
            queryParameters: method == HttpMethod.get && payload is Map<String, dynamic> ? payload : null,
            data: method != HttpMethod.get ? payload : null,
            cancelToken: cancelToken,
            onReceiveProgress: onReceiveProgress,
            onSendProgress: onSendProgress,
            options: Options(method: method.name.toUpperCase(), headers: mergedHeaders, contentType: ct, responseType: responseType),
          );
          final body = responseValidator != null ? responseValidator!(res.data) : res.data;
          return convert != null ? convert(body) : body as T;
        } on DioException catch (e) {
          if (!_shouldRetry(e, method, attempt, maxRetries)) rethrow;
          attempt++;
          await Future<void>.delayed(Duration(milliseconds: 150 * (1 << (attempt - 1))));
        }
      }
    }

    final pending = run();
    if (key != null) _inflight[key] = pending;
    try {
      return await pending;
    } finally {
      if (key != null) _inflight.remove(key);
    }
  }

  bool _shouldRetry(DioException e, HttpMethod method, int attempt, int maxRetries) {
    if (attempt >= maxRetries || CancelToken.isCancel(e)) return false;
    final idempotent = method == HttpMethod.get || method == HttpMethod.put || method == HttpMethod.delete;
    return switch (e.type) {
      DioExceptionType.connectionTimeout || DioExceptionType.connectionError => true,
      DioExceptionType.sendTimeout || DioExceptionType.receiveTimeout => idempotent,
      DioExceptionType.badResponse => idempotent && (e.response?.statusCode ?? 0) >= 500,
      _ => false,
    };
  }

  String _buildKey<T>(String url, HttpMethod m, dynamic data, Map<String, dynamic> h, String ct, ResponseType? rt) {
    String bodyKey;
    try {
      bodyKey = jsonEncode(data);
    } catch (_) {
      bodyKey = '${data.hashCode}';
    }
    return '$T|${m.name}|$url|$bodyKey|${jsonEncode(h)}|$ct|${rt?.name ?? ''}';
  }
}
