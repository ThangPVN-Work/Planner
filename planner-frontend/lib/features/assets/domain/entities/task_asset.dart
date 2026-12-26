final class TaskAsset {
  const TaskAsset({
    required this.id,
    required this.taskId,
    required this.creatorId,
    required this.fileName,
    required this.mimeType,
    required this.byteSize,
    required this.createdAt,
  });

  final String id;
  final String taskId;
  final String creatorId;
  final String fileName;
  final String mimeType;
  final int byteSize;
  final DateTime createdAt;
}

final class UploadIntent {
  const UploadIntent({
    required this.assetId,
    required this.uploadUrl,
    required this.uploadToken,
    required this.expiresAt,
  });

  final String assetId;
  final Uri uploadUrl;
  final String uploadToken;
  final DateTime expiresAt;

  bool isExpiredAt(DateTime nowUtc) => expiresAt.toUtc().isBefore(nowUtc);
}

final class SignedDownloadUrl {
  const SignedDownloadUrl({required this.url, required this.expiresAt});

  final Uri url;
  final DateTime expiresAt;

  bool isExpiredAt(DateTime nowUtc) => expiresAt.toUtc().isBefore(nowUtc);
}
