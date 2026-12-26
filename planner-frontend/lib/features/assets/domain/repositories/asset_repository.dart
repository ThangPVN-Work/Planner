import 'dart:typed_data';

import '../../../../core/error/result.dart';
import '../../../../shared/domain/models/page_result.dart';
import '../entities/task_asset.dart';

abstract interface class AssetRepository {
  Future<Result<UploadIntent>> createUploadIntent({
    required String workspaceId,
    required String taskId,
    required String fileName,
    required String mimeType,
    required int byteSize,
  });

  Future<Result<void>> putBytesToSignedUrl({
    required Uri uploadUrl,
    required Uint8List bytes,
    required String mimeType,
    void Function(int sent, int total)? onProgress,
  });

  Future<Result<TaskAsset>> completeUpload({
    required String workspaceId,
    required String taskId,
    required String uploadToken,
  });

  Future<Result<PageResult<TaskAsset>>> listTaskAssets({
    required String workspaceId,
    required String taskId,
    String? cursor,
    int limit = 50,
  });

  Future<Result<SignedDownloadUrl>> getDownloadUrl({
    required String workspaceId,
    required String taskId,
    required String assetId,
  });
}
