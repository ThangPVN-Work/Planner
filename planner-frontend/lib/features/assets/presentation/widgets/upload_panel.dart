import 'package:planner_frontend/core/l10n/app_strings.dart';

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/core_providers.dart';
import '../../../../app/di/repository_providers.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../shared/presentation/formatters/progress_formatter.dart';
import '../../../../shared/presentation/widgets/app_button.dart';
import '../../../../shared/presentation/widgets/planner_svg_icon.dart';
import '../../domain/entities/task_asset.dart';
import '../../domain/use_cases/upload_task_asset.dart';

final class AssetUploadState {
  const AssetUploadState({
    this.stage,
    this.progress = 0,
    this.fileName,
    this.pendingBytes,
    this.pendingMimeType,
    this.reusableIntentAfterPut,
    this.completedAsset,
    this.failure,
  });

  final AssetUploadStage? stage;
  final double progress;
  final String? fileName;
  final Uint8List? pendingBytes;
  final String? pendingMimeType;
  final UploadIntent? reusableIntentAfterPut;
  final TaskAsset? completedAsset;
  final Failure? failure;

  bool get isUploading =>
      stage == AssetUploadStage.creatingIntent ||
      stage == AssetUploadStage.uploading ||
      stage == AssetUploadStage.finalizing;

  bool get canRetryFinalize =>
      stage == AssetUploadStage.failed &&
      reusableIntentAfterPut != null &&
      pendingBytes != null;
}

typedef TaskScopeKey = ({String workspaceId, String taskId});

final class AssetUploadViewModel extends Notifier<AssetUploadState> {
  AssetUploadViewModel(this.scope);
  final TaskScopeKey scope;

  @override
  AssetUploadState build() => const AssetUploadState();

  Future<TaskAsset?> pickAndUpload() async {
    if (state.isUploading) return null;
    final picked = await ref.read(fileSelectionGatewayProvider).pickTaskImage();
    if (picked == null) return null;

    state = AssetUploadState(
      stage: AssetUploadStage.selected,
      fileName: picked.fileName,
      pendingBytes: picked.bytes,
      pendingMimeType: picked.mimeType,
    );

    return _executeUpload(
      fileName: picked.fileName,
      mimeType: picked.mimeType,
      bytes: picked.bytes,
    );
  }

  Future<TaskAsset?> retryFinalize() async {
    final intent = state.reusableIntentAfterPut;
    final bytes = state.pendingBytes;
    final mime = state.pendingMimeType;
    final name = state.fileName;
    if (intent == null || bytes == null || mime == null || name == null) {
      return null;
    }
    if (intent.isExpiredAt(ref.read(clockProvider).serverNowUtc)) {
      // Intent expired -> run full upload flow again
      return _executeUpload(fileName: name, mimeType: mime, bytes: bytes);
    }
    return _executeUpload(
      fileName: name,
      mimeType: mime,
      bytes: bytes,
      reusableIntent: intent,
    );
  }

  Future<TaskAsset?> _executeUpload({
    required String fileName,
    required String mimeType,
    required Uint8List bytes,
    UploadIntent? reusableIntent,
  }) async {
    UploadIntent? putIntent = reusableIntent;
    final result = await ref
        .read(uploadTaskAssetUseCaseProvider)
        .execute(
          workspaceId: scope.workspaceId,
          taskId: scope.taskId,
          fileName: fileName,
          mimeType: mimeType,
          bytes: bytes,
          reusableIntentAfterPut: reusableIntent,
          onStageChanged: (stage, progress) {
            state = AssetUploadState(
              stage: stage,
              progress: progress,
              fileName: fileName,
              pendingBytes: bytes,
              pendingMimeType: mimeType,
              reusableIntentAfterPut: putIntent,
            );
          },
          onPutSucceeded: (intent) {
            putIntent = intent;
          },
        );

    switch (result) {
      case Success(:final value):
        state = AssetUploadState(
          stage: AssetUploadStage.ready,
          progress: 1,
          fileName: value.fileName,
          completedAsset: value,
        );
        return value;
      case Failed(:final failure):
        state = AssetUploadState(
          stage: AssetUploadStage.failed,
          fileName: fileName,
          pendingBytes: bytes,
          pendingMimeType: mimeType,
          reusableIntentAfterPut: putIntent,
          failure: failure,
        );
        return null;
    }
  }
}

final assetUploadViewModelProvider = NotifierProvider.autoDispose
    .family<AssetUploadViewModel, AssetUploadState, TaskScopeKey>(
      AssetUploadViewModel.new,
    );

/// Resolves an `assetId` to a short-lived signed R2 download URL on demand.
/// Does NOT loop infinitely on 403/404 permission errors.
class ResolvedTaskAssetImage extends ConsumerStatefulWidget {
  const ResolvedTaskAssetImage({
    super.key,
    required this.workspaceId,
    required this.taskId,
    required this.assetId,
    required this.alt,
    this.compact = false,
  });

  final String workspaceId;
  final String taskId;
  final String assetId;
  final String alt;
  final bool compact;

  @override
  ConsumerState<ResolvedTaskAssetImage> createState() =>
      _ResolvedTaskAssetImageState();
}

class _ResolvedTaskAssetImageState
    extends ConsumerState<ResolvedTaskAssetImage> {
  SignedDownloadUrl? _signed;
  Failure? _failure;
  bool _loading = true;
  int _refreshAttempts = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(_resolve);
  }

  Future<void> _resolve() async {
    if (_refreshAttempts >= 2) return;
    _refreshAttempts++;
    setState(() {
      _loading = true;
      _failure = null;
    });

    final result = await ref
        .read(assetRepositoryProvider)
        .getDownloadUrl(
          workspaceId: widget.workspaceId,
          taskId: widget.taskId,
          assetId: widget.assetId,
        );
    if (!mounted) return;
    switch (result) {
      case Success(:final value):
        setState(() {
          _loading = false;
          _signed = value;
        });
      case Failed(:final failure):
        setState(() {
          _loading = false;
          _failure = failure;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDemoUrl = _signed?.url.host == 'demo-r2.local';
    final imageHeight = widget.compact ? 110.0 : 180.0;

    final content = _loading
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox.square(
                dimension: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  AppStrings.assetsDangTaiAnhDinhKem,
                  style: AppTypography.bodyS,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          )
        : _failure != null
        ? Row(
            children: [
              const PlannerSvgIcon(
                PlannerAssets.iconAlertCircle,
                size: 15,
                color: AppColors.coralDark,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppStrings.assetsKhongTaiDuocAnh(
                    widget.alt,
                    _failure!.message,
                  ),
                  style: AppTypography.bodyS,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (!_failure!.isForbidden && _refreshAttempts < 2)
                TextButton(
                  onPressed: _resolve,
                  child: const Text(AppStrings.assetsTaiLaiUrl),
                ),
            ],
          )
        : isDemoUrl
        ? Row(
            children: [
              const PlannerSvgIcon(
                PlannerAssets.iconPaperclip,
                size: 15,
                color: AppColors.tealDeep,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppStrings.assetsAnhR2DaXacThucAssetid(
                    widget.alt,
                    widget.assetId,
                  ),
                  style: AppTypography.labelS.copyWith(
                    color: AppColors.tealDeep,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.network(
                  _signed!.url.toString(),
                  height: imageHeight,
                  width: widget.compact ? double.infinity : null,
                  cacheHeight: 360,
                  fit: BoxFit.cover,
                  errorBuilder: (ctx, _, _) => Padding(
                    padding: const EdgeInsets.all(8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            AppStrings.assetsUrlAnhDaHetHan(widget.alt),
                            style: AppTypography.bodyS,
                          ),
                        ),
                        if (_refreshAttempts < 2)
                          TextButton(
                            onPressed: _resolve,
                            child: const Text(AppStrings.assetsLamMoiUrl),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (!widget.compact) ...[
                const SizedBox(height: 4),
                Text(widget.alt, style: AppTypography.bodyS),
              ],
            ],
          );

    if (widget.compact) return content;

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.warmDivider),
      ),
      child: content,
    );
  }
}

class AssetUploadPanel extends ConsumerWidget {
  const AssetUploadPanel({
    super.key,
    required this.workspaceId,
    required this.taskId,
    required this.onAssetReady,
    this.buttonLabel = AppStrings.assetsTaiAnhLenR2,
  });

  final String workspaceId;
  final String taskId;
  final ValueChanged<TaskAsset> onAssetReady;
  final String buttonLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (workspaceId: workspaceId, taskId: taskId);
    final uploadState = ref.watch(assetUploadViewModelProvider(key));
    final vm = ref.read(assetUploadViewModelProvider(key).notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AppButton(
              label: buttonLabel,
              variant: AppButtonVariant.outline,
              size: AppButtonSize.sm,
              svgIcon: PlannerAssets.iconPaperclip,
              isLoading: uploadState.isUploading,
              onPressed: () async {
                final asset = await vm.pickAndUpload();
                if (asset != null) onAssetReady(asset);
              },
            ),
            if (uploadState.isUploading)
              Text(
                AppStrings.assetsDangXuLy(
                  uploadState.fileName ?? '',
                  (uploadState.progress * 100).round(),
                ),
                style: AppTypography.bodyS,
              ),
            if (uploadState.completedAsset != null && !uploadState.isUploading)
              Text(
                AppStrings.assetsDaTaiLen(
                  uploadState.completedAsset!.fileName,
                  ProgressFormatter.byteSize(
                    uploadState.completedAsset!.byteSize,
                  ),
                ),
                style: AppTypography.labelS.copyWith(color: AppColors.success),
              ),
          ],
        ),
        if (uploadState.failure != null) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  uploadState.failure!.message,
                  style: AppTypography.bodyS.copyWith(color: AppColors.danger),
                ),
              ),
              if (uploadState.canRetryFinalize)
                AppButton(
                  label: AppStrings.assetsThuHoanTatLaiComplete,
                  size: AppButtonSize.sm,
                  variant: AppButtonVariant.outline,
                  onPressed: () async {
                    final asset = await vm.retryFinalize();
                    if (asset != null) onAssetReady(asset);
                  },
                ),
            ],
          ),
        ],
      ],
    );
  }
}
