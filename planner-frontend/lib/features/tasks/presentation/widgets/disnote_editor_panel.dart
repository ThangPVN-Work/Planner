import 'package:disnote_flutter/disnote_flutter.dart' as disnote;
import 'package:flutter/services.dart';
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
import 'task_description_reader.dart';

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

class _SlashCommandItem {
  const _SlashCommandItem({
    required this.id,
    required this.label,
    required this.token,
    required this.keywords,
    required this.replacement,
    this.cursorOffset,
    this.isImage = false,
  });

  final String id;
  final String label;
  final String token;
  final List<String> keywords;
  final String replacement;
  final int? cursorOffset;
  final bool isImage;

  bool matches(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return true;
    return label.toLowerCase().contains(normalized) ||
        token.toLowerCase().contains(normalized) ||
        keywords.any((keyword) => keyword.contains(normalized));
  }
}

final List<_SlashCommandItem> _slashCommands = <_SlashCommandItem>[
  const _SlashCommandItem(
    id: 'h1',
    label: AppStrings.editorSlashH1,
    token: 'H1',
    keywords: ['h1', 'heading', 'title', 'tieude'],
    replacement: '# ',
  ),
  const _SlashCommandItem(
    id: 'h2',
    label: AppStrings.editorSlashH2,
    token: 'H2',
    keywords: ['h2', 'heading', 'subtitle', 'tieude'],
    replacement: '## ',
  ),
  const _SlashCommandItem(
    id: 'h3',
    label: AppStrings.editorSlashH3,
    token: 'H3',
    keywords: ['h3', 'heading', 'tieude'],
    replacement: '### ',
  ),
  const _SlashCommandItem(
    id: 'bullet',
    label: AppStrings.editorDanhSach,
    token: '•',
    keywords: ['bullet', 'list', 'ul', 'danhsach'],
    replacement: '- ',
  ),
  const _SlashCommandItem(
    id: 'numbered',
    label: AppStrings.editorSlashNumbered,
    token: '1.',
    keywords: ['number', 'numbered', 'ol', 'list', 'so'],
    replacement: '1. ',
  ),
  const _SlashCommandItem(
    id: 'checklist',
    label: AppStrings.editorChecklist,
    token: '[]',
    keywords: ['check', 'checklist', 'todo', 'task'],
    replacement: '- [ ] ',
  ),
  const _SlashCommandItem(
    id: 'quote',
    label: AppStrings.editorTrichDan,
    token: '“',
    keywords: ['quote', 'blockquote', 'trichdan'],
    replacement: '> ',
  ),
  const _SlashCommandItem(
    id: 'code',
    label: AppStrings.editorMaCode,
    token: '</>',
    keywords: ['code', 'snippet', 'pre'],
    replacement: '```\n\n```',
    cursorOffset: 4,
  ),
  const _SlashCommandItem(
    id: 'divider',
    label: AppStrings.editorSlashDivider,
    token: '—',
    keywords: ['divider', 'line', 'hr', 'separator'],
    replacement: '---\n',
  ),
  const _SlashCommandItem(
    id: 'image',
    label: AppStrings.editorChenAnh,
    token: 'IMG',
    keywords: ['image', 'img', 'photo', 'anh', 'chenanh'],
    replacement: '',
    isImage: true,
  ),
];

class _SlashTrigger {
  const _SlashTrigger({
    required this.start,
    required this.end,
    required this.query,
  });

  final int start;
  final int end;
  final String query;
}

class _DisNoteEditorPanelState extends ConsumerState<DisNoteEditorPanel> {
  final FocusNode _focusNode = FocusNode();
  final ScrollController _slashScrollController = ScrollController();
  _SlashTrigger? _slashTrigger;
  int _activeSlashIndex = 0;
  bool _slashDismissedForRange = false;
  bool _previewing = false;

  static const double _slashItemHeight = 40;
  static final RegExp _slashPattern = RegExp(r'(?:^|\s)/([^\s/]*)$');
  static final RegExp _checklistLinePattern = RegExp(
    r'^(\s*[-*+]\s+\[[ xX]\]\s+)(.*)$',
  );
  static final RegExp _bulletLinePattern = RegExp(r'^(\s*[-*+]\s+)(.*)$');
  static final RegExp _numberedLinePattern = RegExp(r'^(\s*)(\d+)\.\s+(.*)$');

  @override
  void initState() {
    super.initState();
    _focusNode.onKeyEvent = _handleKeyEvent;
    widget.controller.textController.addListener(_syncSlashMenu);
    widget.controller._attach(() {
      if (mounted) setState(() {});
      widget.onChanged?.call();
    });
  }

  @override
  void didUpdateWidget(covariant DisNoteEditorPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.textController.removeListener(_syncSlashMenu);
      widget.controller.textController.addListener(_syncSlashMenu);
      widget.controller._attach(() {
        if (mounted) setState(() {});
        widget.onChanged?.call();
      });
      _syncSlashMenu();
    }
  }

  @override
  void dispose() {
    widget.controller.textController.removeListener(_syncSlashMenu);
    _slashScrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  List<_SlashCommandItem> get _filteredCommands {
    final query = _slashTrigger?.query ?? '';
    return _slashCommands
        .where((item) => item.matches(query))
        .toList(growable: false);
  }

  void _syncSlashMenu() {
    if (!mounted) return;
    final value = widget.controller.textController.value;
    final selection = value.selection;
    if (!selection.isValid || !selection.isCollapsed) {
      if (_slashTrigger != null || _slashDismissedForRange) {
        setState(() {
          _slashTrigger = null;
          _activeSlashIndex = 0;
          _slashDismissedForRange = false;
        });
      }
      return;
    }

    final caret = selection.baseOffset;
    if (caret < 0 || caret > value.text.length) return;
    final lineStart = value.text.lastIndexOf('\n', caret > 0 ? caret - 1 : 0);
    final beforeCaret = value.text.substring(lineStart + 1, caret);
    final match = _slashPattern.firstMatch(beforeCaret);
    if (match == null) {
      if (_slashTrigger != null || _slashDismissedForRange) {
        setState(() {
          _slashTrigger = null;
          _activeSlashIndex = 0;
          _slashDismissedForRange = false;
        });
      }
      return;
    }

    final query = match.group(1) ?? '';
    final slashStart = caret - query.length - 1;
    final prev = _slashTrigger;
    final isSameTrigger = prev != null && prev.start == slashStart;
    if (_slashDismissedForRange && isSameTrigger) return;
    if (!isSameTrigger || prev.query != query || prev.end != caret) {
      final matches = _slashCommands
          .where((item) => item.matches(query))
          .toList(growable: false);
      setState(() {
        _slashDismissedForRange = false;
        _slashTrigger = _SlashTrigger(
          start: slashStart,
          end: caret,
          query: query,
        );
        if (_activeSlashIndex >= matches.length) {
          _activeSlashIndex = 0;
        }
      });
    }
  }

  void _scrollActiveSlashItemIntoView() {
    if (!_slashScrollController.hasClients) return;
    final targetOffset = _activeSlashIndex * _slashItemHeight;
    final viewport = _slashScrollController.position.viewportDimension;
    final current = _slashScrollController.offset;
    if (targetOffset < current) {
      _slashScrollController.animateTo(
        targetOffset,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
      );
    } else if (targetOffset + _slashItemHeight > current + viewport) {
      _slashScrollController.animateTo(
        targetOffset + _slashItemHeight - viewport,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
      );
    }
  }

  KeyEventResult _handleListEnter() {
    final ctrl = widget.controller.textController;
    final value = ctrl.value;
    final selection = value.selection;
    if (!selection.isValid || !selection.isCollapsed) {
      return KeyEventResult.ignored;
    }
    final caret = selection.baseOffset;
    if (caret < 0 || caret > value.text.length) return KeyEventResult.ignored;
    final lineStart =
        value.text.lastIndexOf('\n', caret > 0 ? caret - 1 : 0) + 1;
    final beforeCaret = value.text.substring(lineStart, caret);
    final afterCaret = value.text.substring(caret);

    final checklist = _checklistLinePattern.firstMatch(beforeCaret);
    if (checklist != null) {
      final prefix = checklist.group(1)!;
      final body = checklist.group(2)!;
      if (body.trim().isEmpty) {
        final updated = value.text.substring(0, lineStart) + afterCaret;
        ctrl.value = TextEditingValue(
          text: updated,
          selection: TextSelection.collapsed(offset: lineStart),
        );
      } else {
        final nextPrefix =
            '\n${prefix.replaceFirst(RegExp(r'\[[xX]\]'), '[ ]')}';
        final updated =
            value.text.substring(0, caret) + nextPrefix + afterCaret;
        ctrl.value = TextEditingValue(
          text: updated,
          selection: TextSelection.collapsed(offset: caret + nextPrefix.length),
        );
      }
      widget.onChanged?.call();
      return KeyEventResult.handled;
    }

    final bullet = _bulletLinePattern.firstMatch(beforeCaret);
    if (bullet != null) {
      final prefix = bullet.group(1)!;
      final body = bullet.group(2)!;
      if (body.trim().isEmpty) {
        final updated = value.text.substring(0, lineStart) + afterCaret;
        ctrl.value = TextEditingValue(
          text: updated,
          selection: TextSelection.collapsed(offset: lineStart),
        );
      } else {
        final nextPrefix = '\n$prefix';
        final updated =
            value.text.substring(0, caret) + nextPrefix + afterCaret;
        ctrl.value = TextEditingValue(
          text: updated,
          selection: TextSelection.collapsed(offset: caret + nextPrefix.length),
        );
      }
      widget.onChanged?.call();
      return KeyEventResult.handled;
    }

    final numbered = _numberedLinePattern.firstMatch(beforeCaret);
    if (numbered != null) {
      final indent = numbered.group(1)!;
      final numValue = int.tryParse(numbered.group(2)!) ?? 1;
      final body = numbered.group(3)!;
      if (body.trim().isEmpty) {
        final updated = value.text.substring(0, lineStart) + afterCaret;
        ctrl.value = TextEditingValue(
          text: updated,
          selection: TextSelection.collapsed(offset: lineStart),
        );
      } else {
        final nextPrefix = '\n$indent${numValue + 1}. ';
        final updated =
            value.text.substring(0, caret) + nextPrefix + afterCaret;
        ctrl.value = TextEditingValue(
          text: updated,
          selection: TextSelection.collapsed(offset: caret + nextPrefix.length),
        );
      }
      widget.onChanged?.call();
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final trigger = _slashTrigger;
    if (trigger == null || _slashDismissedForRange) {
      if (event.logicalKey == LogicalKeyboardKey.enter) {
        return _handleListEnter();
      }
      return KeyEventResult.ignored;
    }
    final items = _filteredCommands;
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      setState(() => _slashDismissedForRange = true);
      return KeyEventResult.handled;
    }
    if (items.isEmpty) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      setState(() {
        _activeSlashIndex = (_activeSlashIndex + 1) % items.length;
      });
      _scrollActiveSlashItemIntoView();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      setState(() {
        _activeSlashIndex =
            (_activeSlashIndex - 1 + items.length) % items.length;
      });
      _scrollActiveSlashItemIntoView();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.tab) {
      _applySlashCommand(items[_activeSlashIndex.clamp(0, items.length - 1)]);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _applySlashCommand(_SlashCommandItem item) {
    final trigger = _slashTrigger;
    final ctrl = widget.controller.textController;
    final text = ctrl.text;
    if (trigger == null || trigger.start < 0 || trigger.end > text.length) {
      return;
    }

    final prefix = text.substring(0, trigger.start);
    final suffix = text.substring(trigger.end);
    final replacement = item.replacement;
    final updated = '$prefix$replacement$suffix';
    final cursorOffset =
        trigger.start + (item.cursorOffset ?? replacement.length);

    setState(() {
      _slashTrigger = null;
      _activeSlashIndex = 0;
      _slashDismissedForRange = false;
    });

    ctrl.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(
        offset: cursorOffset.clamp(0, updated.length),
      ),
    );
    _focusNode.requestFocus();
    widget.onChanged?.call();

    if (item.isImage) {
      _pickImage();
    }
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
    final showSlashMenu = _slashTrigger != null && !_slashDismissedForRange;
    final slashItems = showSlashMenu
        ? _filteredCommands
        : const <_SlashCommandItem>[];

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_previewing)
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: widget.flat ? 280 : 200),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: widget.flat ? 2 : 12,
                vertical: widget.flat ? 6 : 12,
              ),
              child: TaskDescriptionReader(
                document: widget.controller.buildDocument(),
              ),
            ),
          )
        else ...[
          TextField(
            focusNode: _focusNode,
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
          if (showSlashMenu) ...[
            const SizedBox(height: 6),
            _SlashCommandMenu(
              scrollController: _slashScrollController,
              items: slashItems,
              activeIndex: _activeSlashIndex,
              onSelect: _applySlashCommand,
            ),
          ],
        ],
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
        Row(
          children: [
            TextButton.icon(
              onPressed: _pickImage,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.slateSecondary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
              ),
              icon: const PlannerSvgIcon(PlannerAssets.iconPaperclip, size: 15),
              label: const Text(AppStrings.editorChenAnh),
            ),
            const Spacer(),
            TextButton(
              onPressed: () => setState(() => _previewing = !_previewing),
              style: TextButton.styleFrom(
                foregroundColor: _previewing
                    ? AppColors.tealDeep
                    : AppColors.slateSecondary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
              ),
              child: Text(
                _previewing
                    ? AppStrings.editorSoanThao
                    : AppStrings.editorXemTruoc,
              ),
            ),
          ],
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

final class _SlashCommandMenu extends StatelessWidget {
  const _SlashCommandMenu({
    required this.scrollController,
    required this.items,
    required this.activeIndex,
    required this.onSelect,
  });

  final ScrollController scrollController;
  final List<_SlashCommandItem> items;
  final int activeIndex;
  final ValueChanged<_SlashCommandItem> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warmDivider),
        boxShadow: [
          BoxShadow(
            color: AppColors.slateCharcoal.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      constraints: const BoxConstraints(maxHeight: 260),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
            child: Text(
              AppStrings.editorSlashTitle,
              style: AppTypography.labelS.copyWith(
                color: AppColors.slateSecondary,
              ),
            ),
          ),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
              child: Text(
                AppStrings.editorSlashEmpty,
                style: AppTypography.bodyS.copyWith(
                  color: AppColors.slatePlaceholder,
                ),
              ),
            )
          else
            Flexible(
              child: ListView.builder(
                controller: scrollController,
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: 6),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  final selected = index == activeIndex;
                  return InkWell(
                    onTap: () => onSelect(item),
                    child: Container(
                      height: _DisNoteEditorPanelState._slashItemHeight,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      color: selected
                          ? AppColors.canvasWarm
                          : AppColors.surface,
                      child: Row(
                        children: [
                          Container(
                            width: 30,
                            height: 26,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.surface
                                  : AppColors.canvasWarm,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.warmDivider),
                            ),
                            child: Text(
                              item.token,
                              style: AppTypography.labelS.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.tealDeep,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item.label,
                              style: AppTypography.bodyS.copyWith(
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: AppColors.slateCharcoal,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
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
