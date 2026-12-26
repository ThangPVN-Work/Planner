import 'package:planner_frontend/core/network/api_paths.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import 'dart:typed_data';

import '../../../../core/error/result.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_error_mapper.dart';
import '../../../../core/network/upload_client.dart';
import '../../../../shared/domain/models/page_result.dart';
import '../../domain/entities/task_asset.dart';
import '../../domain/repositories/asset_repository.dart';

final class AssetRemoteDataSource {
  const AssetRemoteDataSource(this._api);

  final ApiClient _api;

  TaskAsset _parseAsset(Map<String, Object?> json) {
    final id = json['id'];
    final taskId = json['taskId'];
    final creator = json['creator'];
    final fileName = json['fileName'];
    final mimeType = json['mimeType'];
    final byteSize = json['byteSize'];
    final createdAt = json['createdAt'];
    if (id is! String ||
        taskId is! String ||
        fileName is! String ||
        mimeType is! String ||
        byteSize is! num) {
      throw const FormatException(AppStrings.assetsInvalidAssetPayload);
    }
    return TaskAsset(
      id: id,
      taskId: taskId,
      creatorId: (creator as String?) ?? '',
      fileName: fileName,
      mimeType: mimeType,
      byteSize: byteSize.toInt(),
      createdAt: createdAt is String
          ? DateTime.parse(createdAt).toUtc()
          : DateTime.now().toUtc(),
    );
  }

  Future<UploadIntent> createIntent({
    required String workspaceId,
    required String taskId,
    required String fileName,
    required String mimeType,
    required int byteSize,
  }) async {
    final raw = await _api.post<Object?>(
      ApiPaths.taskAssetUploadIntent(workspaceId, taskId),
      data: <String, Object?>{
        'fileName': fileName,
        'mimeType': mimeType,
        'byteSize': byteSize,
      },
    );
    if (raw is! Map) {
      throw const FormatException(AppStrings.assetsInvalidUploadIntentJson);
    }
    final map = Map<String, Object?>.from(raw);
    final assetId = map['assetId'];
    final uploadUrl = map['uploadUrl'];
    final uploadToken = map['uploadToken'];
    final expiresAt = map['expiresAt'];
    if (assetId is! String ||
        uploadUrl is! String ||
        uploadToken is! String ||
        expiresAt is! String) {
      throw const FormatException(AppStrings.assetsMissingUploadIntentFields);
    }
    return UploadIntent(
      assetId: assetId,
      uploadUrl: Uri.parse(uploadUrl),
      uploadToken: uploadToken,
      expiresAt: DateTime.parse(expiresAt).toUtc(),
    );
  }

  Future<TaskAsset> complete({
    required String workspaceId,
    required String taskId,
    required String uploadToken,
  }) async {
    final raw = await _api.post<Object?>(
      ApiPaths.completeTaskAsset(workspaceId, taskId),
      data: <String, Object?>{'uploadToken': uploadToken},
    );
    if (raw is! Map) {
      throw const FormatException(AppStrings.assetsInvalidCompleteJson);
    }
    return _parseAsset(Map<String, Object?>.from(raw));
  }

  Future<PageResult<TaskAsset>> list({
    required String workspaceId,
    required String taskId,
    String? cursor,
    int limit = 50,
  }) async {
    final raw = await _api.get<Object?>(
      ApiPaths.taskAssets(workspaceId, taskId),
      queryParameters: <String, Object?>{
        'limit': limit,
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
    if (raw is! Map) {
      throw const FormatException(AppStrings.assetsInvalidAssetsPage);
    }
    final map = Map<String, Object?>.from(raw);
    final items = map['items'];
    if (items is! List) {
      throw const FormatException(AppStrings.assetsInvalidAssetsItems);
    }
    return PageResult<TaskAsset>(
      items: items
          .whereType<Map>()
          .map((e) => _parseAsset(Map<String, Object?>.from(e)))
          .toList(growable: false),
      nextCursor: map['nextCursor'] as String?,
    );
  }

  Future<SignedDownloadUrl> getDownloadUrl({
    required String workspaceId,
    required String taskId,
    required String assetId,
  }) async {
    final raw = await _api.post<Object?>(
      ApiPaths.taskAssetDownloadUrl(workspaceId, taskId, assetId),
    );
    if (raw is! Map) {
      throw const FormatException(AppStrings.assetsInvalidDownloadUrlJson);
    }
    final map = Map<String, Object?>.from(raw);
    final url = map['url'];
    final expiresAt = map['expiresAt'];
    if (url is! String || expiresAt is! String) {
      throw const FormatException(AppStrings.assetsMissingDownloadUrlFields);
    }
    return SignedDownloadUrl(
      url: Uri.parse(url),
      expiresAt: DateTime.parse(expiresAt).toUtc(),
    );
  }
}

final class R2UploadDataSource {
  const R2UploadDataSource(this._uploadClient);

  final UploadClient _uploadClient;

  Future<void> putBytes({
    required Uri uploadUrl,
    required Uint8List bytes,
    required String mimeType,
    void Function(int sent, int total)? onProgress,
  }) => _uploadClient.putSignedBytes(
    signedUploadUrl: uploadUrl,
    bytes: bytes,
    mimeType: mimeType,
    onSendProgress: onProgress,
  );
}

final class AssetRepositoryImpl implements AssetRepository {
  const AssetRepositoryImpl({required this.remote, required this.r2Upload});

  final AssetRemoteDataSource remote;
  final R2UploadDataSource r2Upload;

  Future<Result<T>> _guard<T>(Future<T> Function() fn) async {
    try {
      return Success(await fn());
    } catch (error) {
      return Failed(ApiErrorMapper.fromUnknown(error));
    }
  }

  @override
  Future<Result<UploadIntent>> createUploadIntent({
    required String workspaceId,
    required String taskId,
    required String fileName,
    required String mimeType,
    required int byteSize,
  }) => _guard(
    () => remote.createIntent(
      workspaceId: workspaceId,
      taskId: taskId,
      fileName: fileName,
      mimeType: mimeType,
      byteSize: byteSize,
    ),
  );

  @override
  Future<Result<void>> putBytesToSignedUrl({
    required Uri uploadUrl,
    required Uint8List bytes,
    required String mimeType,
    void Function(int sent, int total)? onProgress,
  }) => _guard(
    () => r2Upload.putBytes(
      uploadUrl: uploadUrl,
      bytes: bytes,
      mimeType: mimeType,
      onProgress: onProgress,
    ),
  );

  @override
  Future<Result<TaskAsset>> completeUpload({
    required String workspaceId,
    required String taskId,
    required String uploadToken,
  }) => _guard(
    () => remote.complete(
      workspaceId: workspaceId,
      taskId: taskId,
      uploadToken: uploadToken,
    ),
  );

  @override
  Future<Result<PageResult<TaskAsset>>> listTaskAssets({
    required String workspaceId,
    required String taskId,
    String? cursor,
    int limit = 50,
  }) => _guard(
    () => remote.list(
      workspaceId: workspaceId,
      taskId: taskId,
      cursor: cursor,
      limit: limit,
    ),
  );

  @override
  Future<Result<SignedDownloadUrl>> getDownloadUrl({
    required String workspaceId,
    required String taskId,
    required String assetId,
  }) => _guard(
    () => remote.getDownloadUrl(
      workspaceId: workspaceId,
      taskId: taskId,
      assetId: assetId,
    ),
  );
}
