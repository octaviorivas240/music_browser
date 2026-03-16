enum DownloadStatus { pending, fetchingMeta, downloading, completed, error }

class DownloadTaskModel {
  final String id;
  final String inputUrl;
  String title;
  String artist;
  String album;
  String? coverUrl;
  String? localCoverPath;
  double progress; // 0.0 - 1.0
  DownloadStatus status;
  String? filePath;
  String? errorMessage;

  DownloadTaskModel({
    required this.id,
    required this.inputUrl,
    this.title = 'Fetching...',
    this.artist = '',
    this.album = '',
    this.coverUrl,
    this.localCoverPath,
    this.progress = 0,
    this.status = DownloadStatus.pending,
    this.filePath,
    this.errorMessage,
  });

  bool get isActive =>
      status == DownloadStatus.pending ||
      status == DownloadStatus.fetchingMeta ||
      status == DownloadStatus.downloading;

  String get statusLabel {
    switch (status) {
      case DownloadStatus.pending:
        return 'En cola';
      case DownloadStatus.fetchingMeta:
        return 'Obteniendo info...';
      case DownloadStatus.downloading:
        return '${(progress * 100).toStringAsFixed(0)}%';
      case DownloadStatus.completed:
        return 'Completado';
      case DownloadStatus.error:
        return 'Error';
    }
  }
}
