import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import 'dart:typed_data';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../entities/task_asset.dart';
import '../repositories/asset_repository.dart';

enum AssetUploadStage {
  selected,
  creatingIntent,
  uploading,
  finalizing,
  ready,
  failed,
}

final class UploadTaskAssetUseCase {
  const UploadTaskAssetUseCase(this._repository);

  final AssetRepository _repository;

  static const int maxAssetBytes = 10 * 1024 * 1024; // 10 MiB backend limit

  Future<Result<TaskAsset>> execute({
    required String workspaceId,
    required String taskId,
    required String fileName,
    required String mimeType,
    required Uint8List bytes,
    UploadIntent? reusableIntentAfterPut,
    void Function(AssetUploadStage stage, double progress)? onStageChanged,
    void Function(UploadIntent intent)? onPutSucceeded,
  }) async {
    if (bytes.isEmpty || bytes.length > maxAssetBytes) {
      return const Failed(
        Failure(
          FailureCodes.payloadTooLarge,
          AppStrings.assetsAnhTaiLenPhaiLonHon0,
          statusCode: 413,
        ),
      );
    }

    UploadIntent intent;
    if (reusableIntentAfterPut != null) {
      intent = reusableIntentAfterPut;
    } else {
      onStageChanged?.call(AssetUploadStage.creatingIntent, 0.05);
      final intentResult = await _repository.createUploadIntent(
        workspaceId: workspaceId,
        taskId: taskId,
        fileName: fileName,
        mimeType: mimeType,
        byteSize: bytes.length,
      );
      switch (intentResult) {
        case Failed(:final failure):
          return Failed(failure);
        case Success(:final value):
          intent = value;
      }

      onStageChanged?.call(AssetUploadStage.uploading, 0.1);
      final putResult = await _repository.putBytesToSignedUrl(
        uploadUrl: intent.uploadUrl,
        bytes: bytes,
        mimeType: mimeType,
        onProgress: (sent, total) {
          final ratio = total > 0 ? sent / total : 0.5;
          onStageChanged?.call(AssetUploadStage.uploading, 0.1 + ratio * 0.75);
        },
      );
      if (putResult case Failed(:final failure)) {
        return Failed(failure);
      }
      onPutSucceeded?.call(intent);
    }

    onStageChanged?.call(AssetUploadStage.finalizing, 0.9);
    final completeResult = await _repository.completeUpload(
      workspaceId: workspaceId,
      taskId: taskId,
      uploadToken: intent.uploadToken,
    );
    if (completeResult.isSuccess) {
      onStageChanged?.call(AssetUploadStage.ready, 1.0);
    }
    return completeResult;
  }
}
