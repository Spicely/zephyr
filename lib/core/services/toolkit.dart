part of '../zephyr.dart';

class Toolkit {
  Toolkit._();

  final ValueNotifier<List<DownloadTask>> downloads = ValueNotifier([]);
  String version = '1.0.0';

  bool get isDesktop =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux);

  bool get isMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> init() async {
    try {
      version = (await PackageInfo.fromPlatform()).version;
    } catch (_) {
      version = '1.0.0';
    }
  }

  Future<void> exceptionCapture(
    FutureOr<void> Function() cb, {
    void Function(DioException)? dioError,
    void Function(Object)? error,
  }) async {
    try {
      await cb();
    } on DioException catch (e) {
      dioError != null ? dioError(e) : zephyr.error.dioError(e);
    } catch (e) {
      error != null ? error(e) : zephyr.error.error(e);
    }
  }

  String get platform {
    if (kIsWeb) return 'web';
    return switch (defaultTargetPlatform) {
      TargetPlatform.macOS => 'macOS',
      TargetPlatform.windows => 'windows',
      TargetPlatform.linux => 'linux',
      TargetPlatform.iOS => 'ios',
      TargetPlatform.android => 'android',
      TargetPlatform.fuchsia => 'fuchsia',
    };
  }

  String getSecrecyMobile(String mobile) => mobile.length < 11 ? mobile : mobile.replaceRange(3, 7, '****');

  String getFileSize(num size, {int asFixed = 1, String separator = ' '}) {
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    var val = size < 0 ? 0.0 : size.toDouble();
    var idx = 0;
    while (val >= 1024 && idx < units.length - 1) {
      val /= 1024;
      idx++;
    }
    return '${idx == 0 ? val.toInt() : val.toStringAsFixed(asFixed)}$separator${units[idx]}';
  }

  Future<String> getCacheSize() async {
    final bytes = await computeTempCacheSizeBytes();
    return getFileSize(bytes, asFixed: 2, separator: '');
  }

  bool isEmpty(dynamic data) => switch (data) {
    null => true,
    int n => n == 0,
    String s => s.isEmpty,
    Iterable<dynamic> i => i.isEmpty,
    Map<dynamic, dynamic> m => m.isEmpty,
    _ => false,
  };

  bool isNotEmpty(dynamic data) => !isEmpty(data);

  bool validCharacters(String str, {int min = 6, int max = 18}) =>
      str.length >= min && str.length <= max && RegExp(r'^(?![0-9]+$)(?![a-zA-Z]+$)[0-9A-Za-z]+$').hasMatch(str);

  bool isPhone(String str) => RegExp(r'^1[3-9]\d{9}$').hasMatch(str);

  String formatNumber(int n, {String unit = '万'}) => n < 10000 ? '$n' : '${(n / 10000).toStringAsFixed(1)}$unit';

  T getValue<T>(T? obj, T defaultValue) => (obj == null || (obj is String && obj.isEmpty)) ? defaultValue : obj;

  TextInputFormatter phoneInputFormatter() => TextInputFormatter.withFunction((_, newValue) {
    final raw = newValue.text;
    final offset = newValue.selection.baseOffset.clamp(0, raw.length);
    final preDigits = raw.substring(0, offset).replaceAll(RegExp(r'\D'), '').length.clamp(0, 11);
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    final clipped = digits.length > 11 ? digits.substring(0, 11) : digits;

    final buf = StringBuffer();
    for (var i = 0; i < clipped.length; i++) {
      if (i == 3 || i == 7) buf.write(' ');
      buf.write(clipped[i]);
    }
    final text = buf.toString();
    final cursor = (preDigits <= 3 ? preDigits : (preDigits <= 7 ? preDigits + 1 : preDigits + 2)).clamp(0, text.length);
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: cursor));
  });

  Future<String> downloadTo(
    String url,
    String savePath, {
    CancelToken? cancelToken,
    ValueChanged<double>? onProgress,
  }) => downloadUrlToLocalFile(
    zephyr.apis.client.rawDio,
    url,
    savePath,
    cancelToken: cancelToken,
    onProgress: onProgress,
  );

  Future<String> downloadAndSaveFile(String url, {CancelToken? cancelToken, String folder = 'downloads'}) async {
    final segs = Uri.parse(url).pathSegments;
    final name = (segs.isNotEmpty && segs.last.isNotEmpty) ? segs.last : const Uuid().v4();
    final savePath = p.join(zephyr.config.directoryPath, folder, name);
    if (await localFileExistsAsync(savePath)) return savePath;

    final id = const Uuid().v4();
    downloads.value = [...downloads.value, DownloadTask(id: id, name: name, progress: 0)];
    try {
      return await downloadTo(url, savePath, cancelToken: cancelToken, onProgress: (prog) {
        final idx = downloads.value.indexWhere((v) => v.id == id);
        if (idx == -1) return;
        final next = List<DownloadTask>.of(downloads.value);
        next[idx] = next[idx].copyWith(progress: prog);
        downloads.value = next;
      });
    } finally {
      Future<void>.delayed(const Duration(seconds: 2), () {
        downloads.value = downloads.value.where((v) => v.id != id).toList();
      });
    }
  }

  Future<OpenResult> openFile(String filePath) => OpenFile.open(filePath);

  String removePTags(String? html) => (html == null || html.isEmpty) ? '' : html.replaceAll(RegExp(r'</?p[^>]*>'), '');
}
