class DownloadTask {
  final String id;
  final String name;
  final double progress;

  const DownloadTask({required this.id, required this.name, required this.progress});

  DownloadTask copyWith({double? progress}) =>
      DownloadTask(id: id, name: name, progress: progress ?? this.progress);
}

typedef DownloadModel = DownloadTask;
