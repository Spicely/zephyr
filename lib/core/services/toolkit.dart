part of '../zephyr.dart';

Future<int> _computeDirBytes(String rootPath) async {
  final dir = Directory(rootPath);
  if (!await dir.exists()) return 0;
  var total = 0;
  await for (final e in dir.list(recursive: true, followLinks: false)) {
    if (e is File) {
      try {
        total += (await e.stat()).size;
      } on FileSystemException {
        // 忽略并发清理中的临时缓存文件
      }
    }
  }
  return total;
}

class Toolkit {
  Toolkit._();

  final ValueNotifier<List<DownloadTask>> downloads = ValueNotifier([]);
  String version = '';
  final bool isDesktop = !kIsWeb && (Platform.isMacOS || Platform.isWindows || Platform.isLinux);
  final bool isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> init() async => version = (await PackageInfo.fromPlatform()).version;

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

  String get platform => Platform.operatingSystem == 'macos' ? 'macOS' : Platform.operatingSystem;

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
    final dir = await getTemporaryDirectory();
    return getFileSize(await Isolate.run(() => _computeDirBytes(dir.path)), asFixed: 2, separator: '');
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
  }) async {
    final target = File(savePath);
    if (await target.exists()) return savePath;
    await target.parent.create(recursive: true);
    final tmp = File('$savePath.tmp');
    var last = -1.0;
    try {
      await zephyr.apis.client.rawDio.download(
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

  Future<String> downloadAndSaveFile(String url, {CancelToken? cancelToken, String folder = 'downloads'}) async {
    final segs = Uri.parse(url).pathSegments;
    final name = (segs.isNotEmpty && segs.last.isNotEmpty) ? segs.last : const Uuid().v4();
    final savePath = p.join(zephyr.config.directory.path, folder, name);
    if (await File(savePath).exists()) return savePath;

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
