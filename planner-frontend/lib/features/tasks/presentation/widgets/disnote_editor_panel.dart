import 'package:disnote_flutter/disnote_flutter.dart' as disnote;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../../app/di/core_providers.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/platform/file_selection_gateway.dart';
import '../../../../shared/domain/models/disnote_document.dart';
import '../../../../shared/presentation/widgets/planner_svg_icon.dart';
import 'disnote_sdk_bridge.dart';

final class StagedDisNoteImage {
  const StagedDisNoteImage({required this.blockId, required this.file});

  final String blockId;
  final SelectedImageFile file;
}

class DisNoteEditorController {
  final TextEditingController textController = TextEditingController();
  disnote.DisNoteDocument _doc = _emptySdkDocument();
  List<disnote.DisNoteBlock> _existingImages = const <disnote.DisNoteBlock>[];
  final List<StagedDisNoteImage> _staged = <StagedDisNoteImage>[];
  int _counter = 1;
  VoidCallback? _onChanged;

  static disnote.DisNoteDocument _emptySdkDocument() {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    return disnote.DisNoteDocument(
      id: 'doc-${DateTime.now().microsecondsSinceEpoch}',
      metadata: disnote.DisNoteMetadata(
        locale: 'vi',
        createdAt: nowIso,
        updatedAt: nowIso,
      ),
      blocks: const <disnote.DisNoteBlock>[
        disnote.DisNoteBlock(
          id: 'blk-1',
          type: disnote.DisNoteBlockType.paragraph,
          version: 1,
        ),
      ],
    );
  }

  void _attach(VoidCallback listener) => _onChanged = listener;

  void _notify() => _onChanged?.call();

  disnote.DisNoteDocument get sdkDocument => _doc;

  List<disnote.DisNoteBlock> get existingImageBlocks =>
      List.unmodifiable(_existingImages);

  List<StagedDisNoteImage> get stagedImages => List.unmodifiable(_staged);

  void loadFromDocument(DisNoteDocumentValue document, {bool notify = true}) {
    _staged.clear();
    _doc = toSdkDisNoteDocument(document);
    _existingImages = _doc.blocks
        .where((b) => b.type == disnote.DisNoteBlockType.image)
        .toList(growable: false);
    final nonImageDoc = _doc.copyWith(
      metadata: disnote.DisNoteMetadata(
        locale: _doc.metadata.locale,
        createdAt: _doc.metadata.createdAt,
        updatedAt: _doc.metadata.updatedAt,
      ),
      blocks: _doc.blocks
          .where((b) => b.type != disnote.DisNoteBlockType.image)
          .toList(growable: false),
    );
    final markdown = disnote.DisNoteMarkdown.toMarkdown(nonImageDoc).trim();
    textController.text = markdown;
    if (notify) _notify();
  }

  void stageImage(SelectedImageFile file) {
    _counter++;
    _staged.add(
      StagedDisNoteImage(blockId: 'img-staged-$_counter', file: file),
    );
    _notify();
  }

  void removeStagedImage(String blockId) {
    _staged.removeWhere((item) => item.blockId == blockId);
    _notify();
  }

  void removeExistingImage(String blockId) {
    _existingImages = _existingImages
        .where((b) => b.id != blockId)
        .toList(growable: false);
    _doc = _doc.copyWith(
      blocks: List<disnote.DisNoteBlock>.unmodifiable(
        _doc.blocks.where((b) => b.id != blockId),
      ),
    );
    _notify();
  }

  DisNoteDocumentValue buildDocument({
    String? existingId,
    List<DisNoteMentionRef> mentions = const [],
    Map<String, String> uploadedAssetIdsByBlockId = const {},
    DateTime? timestampUtc,
  }) {
    final docId = (existingId != null && existingId.isNotEmpty)
        ? existingId
        : _doc.id;
    final nowIso = (timestampUtc ?? DateTime.now().toUtc()).toIso8601String();
    final rawText = textController.text;
    final parsed = disnote.DisNoteMarkdown.fromMarkdown(
      rawText,
      id: docId,
      locale: 'vi',
      timestamp: nowIso,
    ).document;

    var workingBlocks = <disnote.DisNoteBlock>[
      ...parsed.blocks,
      ..._existingImages,
    ];

    var working = disnote.DisNoteDocument(
      id: docId,
      format: disnote.DisNoteContract.documentFormat,
      schemaVersion: disnote.DisNoteContract.schemaVersion,
      metadata: disnote.DisNoteMetadata(
        locale: 'vi',
        createdAt: _doc.metadata.createdAt.isNotEmpty
            ? _doc.metadata.createdAt
            : nowIso,
        updatedAt: nowIso,
      ),
      blocks: List<disnote.DisNoteBlock>.unmodifiable(workingBlocks),
    );

    for (final item in _staged) {
      final assetId = uploadedAssetIdsByBlockId[item.blockId];
      if (assetId != null && assetId.isNotEmpty) {
        working = appendImageToSdkDocument(
          working,
          assetId: assetId,
          alt: item.file.fileName,
        );
      }
    }

    if (working.blocks.isEmpty) {
      working = working.copyWith(
        blocks: const <disnote.DisNoteBlock>[
          disnote.DisNoteBlock(
            id: 'blk-fallback',
            type: disnote.DisNoteBlockType.paragraph,
            version: 1,
          ),
        ],
      );
    }

    final domainDoc = fromSdkDisNoteDocument(working);
    if (mentions.isEmpty) return domainDoc;

    final json = Map<String, Object?>.from(domainDoc.toJson());
    final rawBlocks = List<Map<String, Object?>>.from(
      (json['blocks'] as List).map((e) => Map<String, Object?>.from(e as Map)),
    );
    final idx = rawBlocks.lastIndexWhere((b) => b['type'] != 'image');
    if (idx >= 0) {
      final content = List<Map<String, Object?>>.from(
        (rawBlocks[idx]['content'] as List? ?? const []).map(
          (e) => Map<String, Object?>.from(e as Map),
        ),
      );
      for (final m in mentions) {
        final already = content.any(
          (n) =>
              n['type'] == 'mention' &&
              n['props'] is Map &&
              (n['props'] as Map)['entityId'] == m.userId,
        );
        if (already) continue;
        if (content.isNotEmpty) {
          content.add(const <String, Object?>{'type': 'text', 'text': ' '});
        }
        content.add(<String, Object?>{
          'type': 'mention',
          'props': <String, Object?>{
            'entityType': 'user',
            'entityId': m.userId,
            'label': m.label,
          },
        });
      }
      rawBlocks[idx]['content'] = content;
      json['blocks'] = rawBlocks;
    }
    return DisNoteDocumentValue.fromJson(json);
  }

  void dispose() {
    _onChanged = null;
    _staged.clear();
    textController.dispose();
  }
}

class DisNoteEditorPanel extends ConsumerStatefulWidget {
  const DisNoteEditorPanel({
    super.key,
    required this.controller,
    this.existingImageBuilder,
    this.onChanged,
    this.flat = false,
  });

  final DisNoteEditorController controller;
  final Widget Function(String assetId, String alt)? existingImageBuilder;
  final VoidCallback? onChanged;
  final bool flat;

  @override
  ConsumerState<DisNoteEditorPanel> createState() => _DisNoteEditorPanelState();
}

class _DisNoteEditorPanelState extends ConsumerState<DisNoteEditorPanel> {
  @override
  void initState() {
    super.initState();
    widget.controller._attach(() {
      if (mounted) setState(() {});
      widget.onChanged?.call();
    });
  }

  Future<void> _pickImage() async {
    final picked = await ref.read(fileSelectionGatewayProvider).pickTaskImage();
    if (picked != null && mounted) {
      widget.controller.stageImage(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final staged = widget.controller.stagedImages;
    final existingImages = widget.controller.existingImageBlocks;

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: widget.controller.textController,
          minLines: widget.flat ? 14 : 10,
          maxLines: null,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.newline,
          style: AppTypography.bodyM.copyWith(height: 1.6),
          onChanged: (_) => widget.onChanged?.call(),
          decoration: InputDecoration(
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            isDense: false,
            contentPadding: EdgeInsets.symmetric(
              horizontal: widget.flat ? 2 : 12,
              vertical: widget.flat ? 6 : 12,
            ),
            hintText: AppStrings.editorGoiYNoiDung,
            hintStyle: AppTypography.bodyM.copyWith(
              color: AppColors.slatePlaceholder,
              height: 1.6,
            ),
          ),
        ),
        if (existingImages.isNotEmpty || staged.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final block in existingImages)
                if (widget.existingImageBuilder != null &&
                    (block.props['assetId'] as String?)?.isNotEmpty == true)
                  _ImageThumbCard(
                    label: block.props['alt'] as String? ?? '',
                    onDelete: () =>
                        widget.controller.removeExistingImage(block.id),
                    child: widget.existingImageBuilder!(
                      block.props['assetId']! as String,
                      block.props['alt'] as String? ?? '',
                    ),
                  ),
              for (final item in staged)
                _ImageThumbCard(
                  label: item.file.fileName,
                  onDelete: () =>
                      widget.controller.removeStagedImage(item.blockId),
                  child: Image.memory(
                    item.file.bytes,
                    height: 110,
                    fit: BoxFit.cover,
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _pickImage,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.slateSecondary,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
            icon: const PlannerSvgIcon(PlannerAssets.iconPaperclip, size: 15),
            label: const Text(AppStrings.editorChenAnh),
          ),
        ),
      ],
    );

    if (widget.flat) return body;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warmDivider),
      ),
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.only(bottom: 10, left: 6, right: 6),
      child: body,
    );
  }
}

final class _ImageThumbCard extends StatelessWidget {
  const _ImageThumbCard({
    required this.label,
    required this.child,
    required this.onDelete,
  });

  final String label;
  final Widget child;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 210,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.canvasWarm,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.warmDivider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label.isEmpty ? AppStrings.appAnhDinhKem : label,
                  style: AppTypography.labelS,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                onPressed: onDelete,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 24,
                  height: 24,
                ),
                icon: const PlannerSvgIcon(PlannerAssets.iconX, size: 14),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(borderRadius: BorderRadius.circular(6), child: child),
        ],
      ),
    );
  }
}
