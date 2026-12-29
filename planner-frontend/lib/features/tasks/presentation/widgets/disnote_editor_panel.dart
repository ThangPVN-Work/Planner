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

final class StagedDisNoteImage {
  const StagedDisNoteImage({required this.blockId, required this.file});

  final String blockId;
  final SelectedImageFile file;
}

/// TextEditingController that renders inline Markdown (`**bold**`, `*italic*`,
/// `` `code` ``, `[label](url)`) live while keeping exact text offsets intact.
class _InlineMarkdownTextController extends TextEditingController {
  _InlineMarkdownTextController({super.text});

  bool hideSyntax = true;

  static final RegExp _tokenPattern = RegExp(
    r'(\*\*[^*]+\*\*)|(\*[^*\n]+\*)|(`[^`\n]+`)|(\[[^\]]+\]\([^)\s]+\))',
  );

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final baseStyle = style ?? const TextStyle();
    final source = text;
    if (source.isEmpty) {
      return TextSpan(style: baseStyle, text: source);
    }

    final hiddenStyle = baseStyle.copyWith(
      fontSize: 0.1,
      color: Colors.transparent,
      letterSpacing: 0,
    );
    final syntaxStyle = hideSyntax
        ? hiddenStyle
        : baseStyle.copyWith(color: AppColors.slatePlaceholder);

    final children = <InlineSpan>[];
    var cursor = 0;

    const boldMarker = '**';
    const italicMarker = '*';
    const codeMarker = '`';
    const openBracket = '[';

    for (final match in _tokenPattern.allMatches(source)) {
      if (match.start > cursor) {
        children.add(
          TextSpan(
            text: source.substring(cursor, match.start),
            style: baseStyle,
          ),
        );
      }
      final raw = match.group(0)!;
      if (raw.startsWith(boldMarker) &&
          raw.endsWith(boldMarker) &&
          raw.length > 4) {
        final inner = raw.substring(2, raw.length - 2);
        children
          ..add(TextSpan(text: boldMarker, style: syntaxStyle))
          ..add(
            TextSpan(
              text: inner,
              style: baseStyle.copyWith(fontWeight: FontWeight.w700),
            ),
          )
          ..add(TextSpan(text: boldMarker, style: syntaxStyle));
      } else if (raw.startsWith(italicMarker) &&
          raw.endsWith(italicMarker) &&
          raw.length > 2) {
        final inner = raw.substring(1, raw.length - 1);
        children
          ..add(TextSpan(text: italicMarker, style: syntaxStyle))
          ..add(
            TextSpan(
              text: inner,
              style: baseStyle.copyWith(fontStyle: FontStyle.italic),
            ),
          )
          ..add(TextSpan(text: italicMarker, style: syntaxStyle));
      } else if (raw.startsWith(codeMarker) &&
          raw.endsWith(codeMarker) &&
          raw.length > 2) {
        final inner = raw.substring(1, raw.length - 1);
        children
          ..add(TextSpan(text: codeMarker, style: syntaxStyle))
          ..add(
            TextSpan(
              text: inner,
              style: baseStyle.copyWith(
                fontFamily: 'monospace',
                fontSize: (baseStyle.fontSize ?? 14) - 1,
                backgroundColor: AppColors.slateCharcoal.withValues(
                  alpha: 0.07,
                ),
                color: AppColors.tealDeep,
              ),
            ),
          )
          ..add(TextSpan(text: codeMarker, style: syntaxStyle));
      } else if (raw.startsWith(openBracket)) {
        final closeBracket = raw.indexOf('](');
        if (closeBracket > 0 && raw.endsWith(')')) {
          final label = raw.substring(1, closeBracket);
          final urlPart = raw.substring(closeBracket, raw.length);
          children
            ..add(TextSpan(text: openBracket, style: syntaxStyle))
            ..add(
              TextSpan(
                text: label,
                style: baseStyle.copyWith(
                  color: AppColors.tealDeep,
                  decoration: TextDecoration.underline,
                ),
              ),
            )
            ..add(TextSpan(text: urlPart, style: syntaxStyle));
        } else {
          children.add(TextSpan(text: raw, style: baseStyle));
        }
      } else {
        children.add(TextSpan(text: raw, style: baseStyle));
      }
      cursor = match.end;
    }

    if (cursor < source.length) {
      children.add(TextSpan(text: source.substring(cursor), style: baseStyle));
    }
    return TextSpan(style: baseStyle, children: children);
  }
}

final class _LiveBlock {
  _LiveBlock({
    required this.id,
    required this.type,
    this.level = 1,
    this.checked = false,
    this.language = 'text',
    String text = '',
  }) : textController = _InlineMarkdownTextController(text: text),
       focusNode = FocusNode();

  final String id;
  String type;
  int level;
  bool checked;
  String language;
  final _InlineMarkdownTextController textController;
  final FocusNode focusNode;

  bool get isTextBlock => type != disnote.DisNoteBlockType.divider;
  bool get isListBlock =>
      type == disnote.DisNoteBlockType.bulletListItem ||
      type == disnote.DisNoteBlockType.numberedListItem ||
      type == disnote.DisNoteBlockType.checklistItem;

  void dispose() {
    textController.dispose();
    focusNode.dispose();
  }
}

class DisNoteEditorController {
  DisNoteEditorController() {
    _blocks.add(
      _LiveBlock(id: 'blk-1', type: disnote.DisNoteBlockType.paragraph),
    );
  }

  final List<_LiveBlock> _blocks = <_LiveBlock>[];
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

  String _nextBlockId() => 'blk-${++_counter}';

  void _attach(VoidCallback listener) => _onChanged = listener;

  void _notify() => _onChanged?.call();

  disnote.DisNoteDocument get sdkDocument => _doc;

  List<disnote.DisNoteBlock> get existingImageBlocks =>
      List.unmodifiable(_existingImages);

  List<StagedDisNoteImage> get stagedImages => List.unmodifiable(_staged);

  int get blockCount => _blocks.length;

  /// Returns a Markdown representation of the current live blocks.
  String toMarkdown() =>
      disnote.DisNoteMarkdown.toMarkdown(toSdkDisNoteDocument(buildDocument()));

  String _inlineNodesToMarkdown(List<disnote.DisNoteInline> content) {
    final buffer = StringBuffer();
    for (final node in content) {
      if (node is disnote.DisNoteText) {
        var value = node.text;
        final hasBold = node.marks.any(
          (m) => m.type == disnote.DisNoteMarkType.bold,
        );
        final hasItalic = node.marks.any(
          (m) => m.type == disnote.DisNoteMarkType.italic,
        );
        final hasCode = node.marks.any(
          (m) => m.type == disnote.DisNoteMarkType.code,
        );
        if (hasCode) {
          value = '`$value`';
        } else {
          if (hasItalic) value = '*$value*';
          if (hasBold) value = '**$value**';
        }
        buffer.write(value);
      } else if (node is disnote.DisNoteLink) {
        final label = node.content.map((c) => c.text).join();
        buffer.write('[$label](${node.href})');
      } else if (node is disnote.DisNoteMention) {
        buffer.write('@${node.label}');
      }
    }
    return buffer.toString();
  }

  _LiveBlock _liveFromSdkBlock(disnote.DisNoteBlock block) {
    final id = _nextBlockId();
    switch (block.type) {
      case disnote.DisNoteBlockType.heading:
        final level = block.props['level'] is int
            ? (block.props['level']! as int).clamp(1, 3)
            : 1;
        return _LiveBlock(
          id: id,
          type: disnote.DisNoteBlockType.heading,
          level: level,
          text: _inlineNodesToMarkdown(block.content),
        );
      case disnote.DisNoteBlockType.bulletListItem:
        return _LiveBlock(
          id: id,
          type: disnote.DisNoteBlockType.bulletListItem,
          text: _inlineNodesToMarkdown(block.content),
        );
      case disnote.DisNoteBlockType.numberedListItem:
        return _LiveBlock(
          id: id,
          type: disnote.DisNoteBlockType.numberedListItem,
          text: _inlineNodesToMarkdown(block.content),
        );
      case disnote.DisNoteBlockType.checklistItem:
        return _LiveBlock(
          id: id,
          type: disnote.DisNoteBlockType.checklistItem,
          checked: block.props['checked'] == true,
          text: _inlineNodesToMarkdown(block.content),
        );
      case disnote.DisNoteBlockType.quote:
        return _LiveBlock(
          id: id,
          type: disnote.DisNoteBlockType.quote,
          text: _inlineNodesToMarkdown(block.content),
        );
      case disnote.DisNoteBlockType.codeBlock:
        return _LiveBlock(
          id: id,
          type: disnote.DisNoteBlockType.codeBlock,
          language:
              (block.props['language'] as String?)?.trim().isNotEmpty == true
              ? (block.props['language']! as String).trim()
              : 'text',
          text: block.props['code'] as String? ?? '',
        );
      case disnote.DisNoteBlockType.divider:
        return _LiveBlock(id: id, type: disnote.DisNoteBlockType.divider);
      default:
        return _LiveBlock(
          id: id,
          type: disnote.DisNoteBlockType.paragraph,
          text: _inlineNodesToMarkdown(block.content),
        );
    }
  }

  void _disposeLiveBlocks() {
    for (final block in _blocks) {
      block.dispose();
    }
    _blocks.clear();
  }

  void loadFromDocument(DisNoteDocumentValue document, {bool notify = true}) {
    _staged.clear();
    _doc = toSdkDisNoteDocument(document);
    _existingImages = _doc.blocks
        .where((b) => b.type == disnote.DisNoteBlockType.image)
        .toList(growable: false);
    _disposeLiveBlocks();
    final contentBlocks = _doc.blocks
        .where((b) => b.type != disnote.DisNoteBlockType.image)
        .toList(growable: false);
    if (contentBlocks.isEmpty) {
      _blocks.add(
        _LiveBlock(
          id: _nextBlockId(),
          type: disnote.DisNoteBlockType.paragraph,
        ),
      );
    } else {
      for (final block in contentBlocks) {
        _blocks.add(_liveFromSdkBlock(block));
      }
    }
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
    final builtBlocks = <disnote.DisNoteBlock>[];
    var numberedRun = 0;

    for (final live in _blocks) {
      if (live.type == disnote.DisNoteBlockType.numberedListItem) {
        numberedRun += 1;
      } else {
        numberedRun = 0;
      }
      final rawText = live.textController.text;
      switch (live.type) {
        case disnote.DisNoteBlockType.heading:
          builtBlocks.add(
            disnote.DisNoteBlock(
              id: live.id,
              type: disnote.DisNoteBlockType.heading,
              version: 1,
              props: <String, Object?>{'level': live.level.clamp(1, 3)},
              content: disnote.DisNoteMarkdown.parseInline(rawText),
            ),
          );
        case disnote.DisNoteBlockType.bulletListItem:
          builtBlocks.add(
            disnote.DisNoteBlock(
              id: live.id,
              type: disnote.DisNoteBlockType.bulletListItem,
              version: 1,
              content: disnote.DisNoteMarkdown.parseInline(rawText),
            ),
          );
        case disnote.DisNoteBlockType.numberedListItem:
          builtBlocks.add(
            disnote.DisNoteBlock(
              id: live.id,
              type: disnote.DisNoteBlockType.numberedListItem,
              version: 1,
              props: <String, Object?>{'index': numberedRun},
              content: disnote.DisNoteMarkdown.parseInline(rawText),
            ),
          );
        case disnote.DisNoteBlockType.checklistItem:
          builtBlocks.add(
            disnote.DisNoteBlock(
              id: live.id,
              type: disnote.DisNoteBlockType.checklistItem,
              version: 1,
              props: <String, Object?>{'checked': live.checked},
              content: disnote.DisNoteMarkdown.parseInline(rawText),
            ),
          );
        case disnote.DisNoteBlockType.quote:
          builtBlocks.add(
            disnote.DisNoteBlock(
              id: live.id,
              type: disnote.DisNoteBlockType.quote,
              version: 1,
              content: disnote.DisNoteMarkdown.parseInline(rawText),
            ),
          );
        case disnote.DisNoteBlockType.codeBlock:
          builtBlocks.add(
            disnote.DisNoteBlock(
              id: live.id,
              type: disnote.DisNoteBlockType.codeBlock,
              version: 1,
              props: <String, Object?>{
                'language': live.language.trim().isEmpty
                    ? 'text'
                    : live.language.trim(),
                'code': rawText,
              },
            ),
          );
        case disnote.DisNoteBlockType.divider:
          builtBlocks.add(
            disnote.DisNoteBlock(
              id: live.id,
              type: disnote.DisNoteBlockType.divider,
              version: 1,
            ),
          );
        default:
          if (rawText.isEmpty && _blocks.length > 1) {
            continue;
          }
          builtBlocks.add(
            disnote.DisNoteBlock(
              id: live.id,
              type: disnote.DisNoteBlockType.paragraph,
              version: 1,
              content: disnote.DisNoteMarkdown.parseInline(rawText),
            ),
          );
      }
    }

    builtBlocks.addAll(_existingImages);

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
      blocks: List<disnote.DisNoteBlock>.unmodifiable(builtBlocks),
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
      final existingPlainText = domainDoc.toPlainText(includeMentions: true);
      for (final m in mentions) {
        final already = content.any(
          (n) =>
              n['type'] == 'mention' &&
              n['props'] is Map &&
              (n['props'] as Map)['entityId'] == m.userId,
        );
        final alreadyInText =
            m.label.isNotEmpty && existingPlainText.contains('@${m.label}');
        if (already || alreadyInText) continue;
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
    _disposeLiveBlocks();
  }
}

class _SlashCommandItem {
  const _SlashCommandItem({
    required this.id,
    required this.label,
    required this.token,
    required this.keywords,
    required this.targetType,
    this.level = 1,
    this.isImage = false,
  });

  final String id;
  final String label;
  final String token;
  final List<String> keywords;
  final String targetType;
  final int level;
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
    targetType: disnote.DisNoteBlockType.heading,
    level: 1,
  ),
  const _SlashCommandItem(
    id: 'h2',
    label: AppStrings.editorSlashH2,
    token: 'H2',
    keywords: ['h2', 'heading', 'subtitle', 'tieude'],
    targetType: disnote.DisNoteBlockType.heading,
    level: 2,
  ),
  const _SlashCommandItem(
    id: 'h3',
    label: AppStrings.editorSlashH3,
    token: 'H3',
    keywords: ['h3', 'heading', 'tieude'],
    targetType: disnote.DisNoteBlockType.heading,
    level: 3,
  ),
  const _SlashCommandItem(
    id: 'bullet',
    label: AppStrings.editorDanhSach,
    token: '•',
    keywords: ['bullet', 'list', 'ul', 'danhsach'],
    targetType: disnote.DisNoteBlockType.bulletListItem,
  ),
  const _SlashCommandItem(
    id: 'numbered',
    label: AppStrings.editorSlashNumbered,
    token: '1.',
    keywords: ['number', 'numbered', 'ol', 'list', 'so'],
    targetType: disnote.DisNoteBlockType.numberedListItem,
  ),
  const _SlashCommandItem(
    id: 'checklist',
    label: AppStrings.editorChecklist,
    token: '[]',
    keywords: ['check', 'checklist', 'todo', 'task'],
    targetType: disnote.DisNoteBlockType.checklistItem,
  ),
  const _SlashCommandItem(
    id: 'quote',
    label: AppStrings.editorTrichDan,
    token: '“',
    keywords: ['quote', 'blockquote', 'trichdan'],
    targetType: disnote.DisNoteBlockType.quote,
  ),
  const _SlashCommandItem(
    id: 'code',
    label: AppStrings.editorMaCode,
    token: '</>',
    keywords: ['code', 'snippet', 'pre'],
    targetType: disnote.DisNoteBlockType.codeBlock,
  ),
  const _SlashCommandItem(
    id: 'divider',
    label: AppStrings.editorSlashDivider,
    token: '—',
    keywords: ['divider', 'line', 'hr', 'separator'],
    targetType: disnote.DisNoteBlockType.divider,
  ),
  const _SlashCommandItem(
    id: 'image',
    label: AppStrings.editorChenAnh,
    token: 'IMG',
    keywords: ['image', 'img', 'photo', 'anh', 'chenanh'],
    targetType: disnote.DisNoteBlockType.image,
    isImage: true,
  ),
];

class _SlashTrigger {
  const _SlashTrigger({
    required this.blockId,
    required this.start,
    required this.end,
    required this.query,
  });

  final String blockId;
  final int start;
  final int end;
  final String query;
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
  final ScrollController _slashScrollController = ScrollController();
  final Set<String> _wiredBlockIds = <String>{};
  _SlashTrigger? _slashTrigger;
  int _activeSlashIndex = 0;
  bool _slashDismissed = false;
  bool _isMutating = false;

  static const double _slashItemHeight = 40;
  static final RegExp _slashPattern = RegExp(r'(?:^|\s)/([^\s/]*)$');
  static final RegExp _headingShortcut = RegExp(r'^(#{1,3})\s(.*)$');
  static final RegExp _checklistShortcut = RegExp(
    r'^[-*+]\s+\[([ xX])\]\s(.*)$',
  );
  static final RegExp _shortChecklist = RegExp(r'^\[([ xX])\]\s(.*)$');
  static final RegExp _bulletShortcut = RegExp(r'^[-*+]\s(.*)$');
  static final RegExp _numberedShortcut = RegExp(r'^\d+\.\s(.*)$');
  static final RegExp _codeFenceShortcut = RegExp(r'^```([a-zA-Z0-9_+-]*)$');

  @override
  void initState() {
    super.initState();
    _syncBlockListeners();
    widget.controller._attach(() {
      _syncBlockListeners();
      if (mounted) setState(() {});
      widget.onChanged?.call();
    });
  }

  @override
  void didUpdateWidget(covariant DisNoteEditorPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _wiredBlockIds.clear();
      _syncBlockListeners();
      widget.controller._attach(() {
        _syncBlockListeners();
        if (mounted) setState(() {});
        widget.onChanged?.call();
      });
    }
  }

  @override
  void dispose() {
    _slashScrollController.dispose();
    super.dispose();
  }

  void _syncBlockListeners() {
    final activeIds = widget.controller._blocks.map((b) => b.id).toSet();
    _wiredBlockIds.retainAll(activeIds);
    for (final block in widget.controller._blocks) {
      if (_wiredBlockIds.contains(block.id)) continue;
      _wiredBlockIds.add(block.id);
      block.focusNode.onKeyEvent = (node, event) =>
          _handleBlockKeyEvent(block, event);
      block.focusNode.addListener(() {
        final focused = block.focusNode.hasFocus;
        final isCode = block.type == disnote.DisNoteBlockType.codeBlock;
        block.textController.hideSyntax = isCode ? false : !focused;
        if (!focused && _slashTrigger?.blockId == block.id && mounted) {
          // Slight delay so tapping a slash menu item runs before dismissal.
          Future<void>.delayed(const Duration(milliseconds: 120), () {
            if (mounted &&
                !block.focusNode.hasFocus &&
                _slashTrigger?.blockId == block.id) {
              setState(() {
                _slashTrigger = null;
                _slashDismissed = false;
              });
            }
          });
        } else if (mounted) {
          setState(() {});
        }
      });
      block.textController.addListener(() => _onBlockTextChanged(block));
    }
  }

  void _focusBlock(_LiveBlock block, {int? offset}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final clamped = (offset ?? block.textController.text.length).clamp(
        0,
        block.textController.text.length,
      );
      block.textController.selection = TextSelection.collapsed(offset: clamped);
      block.focusNode.requestFocus();
    });
  }

  List<_SlashCommandItem> get _filteredCommands {
    final query = _slashTrigger?.query ?? '';
    return _slashCommands
        .where((item) => item.matches(query))
        .toList(growable: false);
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

  void _onBlockTextChanged(_LiveBlock block) {
    if (_isMutating || !mounted) return;
    final text = block.textController.text;
    final isCode = block.type == disnote.DisNoteBlockType.codeBlock;

    // 1. Multi-line Markdown paste (or fenced code paste) -> immediately
    //    parse into live WYSIWYG blocks!
    if (!isCode && text.contains('\n')) {
      _convertMultiLineMarkdown(block, text);
      return;
    }

    // 2. Single-line Markdown shortcut at the start of a paragraph -> convert
    //    block in place immediately!
    if (block.type == disnote.DisNoteBlockType.paragraph) {
      if (text == '---' || text == '***') {
        _convertToDivider(block);
        return;
      }
      final codeMatch = _codeFenceShortcut.firstMatch(text);
      if (codeMatch != null) {
        final lang = (codeMatch.group(1) ?? '').trim();
        _isMutating = true;
        block
          ..type = disnote.DisNoteBlockType.codeBlock
          ..language = lang.isEmpty ? 'text' : lang;
        block.textController
          ..hideSyntax = false
          ..value = const TextEditingValue(
            text: '',
            selection: TextSelection.collapsed(offset: 0),
          );
        _isMutating = false;
        setState(() => _slashTrigger = null);
        widget.onChanged?.call();
        return;
      }
      final headingMatch = _headingShortcut.firstMatch(text);
      if (headingMatch != null) {
        _replacePrefixAndConvert(
          block,
          type: disnote.DisNoteBlockType.heading,
          level: headingMatch.group(1)!.length,
          body: headingMatch.group(2)!,
        );
        return;
      }
      final checklistMatch =
          _checklistShortcut.firstMatch(text) ??
          _shortChecklist.firstMatch(text);
      if (checklistMatch != null) {
        _replacePrefixAndConvert(
          block,
          type: disnote.DisNoteBlockType.checklistItem,
          checked: checklistMatch.group(1)!.toLowerCase() == 'x',
          body: checklistMatch.group(2)!,
        );
        return;
      }
      final bulletMatch = _bulletShortcut.firstMatch(text);
      if (bulletMatch != null) {
        _replacePrefixAndConvert(
          block,
          type: disnote.DisNoteBlockType.bulletListItem,
          body: bulletMatch.group(1)!,
        );
        return;
      }
      final numberedMatch = _numberedShortcut.firstMatch(text);
      if (numberedMatch != null) {
        _replacePrefixAndConvert(
          block,
          type: disnote.DisNoteBlockType.numberedListItem,
          body: numberedMatch.group(1)!,
        );
        return;
      }
      if (text.startsWith('> ')) {
        _replacePrefixAndConvert(
          block,
          type: disnote.DisNoteBlockType.quote,
          body: text.substring(2),
        );
        return;
      }
    }

    // 3. Slash command detection inside the active block.
    _syncSlashTrigger(block);
    widget.onChanged?.call();
  }

  void _replacePrefixAndConvert(
    _LiveBlock block, {
    required String type,
    int level = 1,
    bool checked = false,
    required String body,
  }) {
    _isMutating = true;
    block
      ..type = type
      ..level = level
      ..checked = checked;
    block.textController.value = TextEditingValue(
      text: body,
      selection: TextSelection.collapsed(offset: body.length),
    );
    _isMutating = false;
    setState(() {
      _slashTrigger = null;
      _slashDismissed = false;
    });
    _focusBlock(block, offset: body.length);
    widget.onChanged?.call();
  }

  void _convertToDivider(_LiveBlock block) {
    final blocks = widget.controller._blocks;
    final idx = blocks.indexOf(block);
    if (idx < 0) return;

    _isMutating = true;
    block.type = disnote.DisNoteBlockType.divider;
    block.textController.clear();

    final nextParagraph = _LiveBlock(
      id: widget.controller._nextBlockId(),
      type: disnote.DisNoteBlockType.paragraph,
    );
    blocks.insert(idx + 1, nextParagraph);
    _syncBlockListeners();
    _isMutating = false;

    setState(() {
      _slashTrigger = null;
      _slashDismissed = false;
    });
    _focusBlock(nextParagraph, offset: 0);
    widget.onChanged?.call();
  }

  void _convertMultiLineMarkdown(_LiveBlock block, String raw) {
    final blocks = widget.controller._blocks;
    final idx = blocks.indexOf(block);
    if (idx < 0) return;

    final parsed = disnote.DisNoteMarkdown.fromMarkdown(
      raw,
      id: widget.controller._doc.id,
      locale: 'vi',
    ).document.blocks;

    if (parsed.isEmpty) return;

    _isMutating = true;
    final inserted = <_LiveBlock>[
      for (final sdkBlock in parsed)
        widget.controller._liveFromSdkBlock(sdkBlock),
    ];
    if (inserted.last.type == disnote.DisNoteBlockType.divider) {
      inserted.add(
        _LiveBlock(
          id: widget.controller._nextBlockId(),
          type: disnote.DisNoteBlockType.paragraph,
        ),
      );
    }

    final removed = blocks.removeAt(idx);
    blocks.insertAll(idx, inserted);
    _syncBlockListeners();
    _isMutating = false;

    setState(() {
      _slashTrigger = null;
      _slashDismissed = false;
    });
    final lastEditable = inserted.lastWhere(
      (b) => b.isTextBlock,
      orElse: () => inserted.last,
    );
    _focusBlock(lastEditable);
    WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
    widget.onChanged?.call();
  }

  void _syncSlashTrigger(_LiveBlock block) {
    if (block.type == disnote.DisNoteBlockType.codeBlock) {
      if (_slashTrigger?.blockId == block.id) {
        setState(() {
          _slashTrigger = null;
          _slashDismissed = false;
        });
      }
      return;
    }
    final value = block.textController.value;
    final selection = value.selection;
    if (!selection.isValid || !selection.isCollapsed) {
      if (_slashTrigger?.blockId == block.id) {
        setState(() {
          _slashTrigger = null;
          _slashDismissed = false;
        });
      }
      return;
    }

    final caret = selection.baseOffset;
    if (caret < 0 || caret > value.text.length) return;
    final beforeCaret = value.text.substring(0, caret);
    final match = _slashPattern.firstMatch(beforeCaret);
    if (match == null) {
      if (_slashTrigger?.blockId == block.id) {
        setState(() {
          _slashTrigger = null;
          _slashDismissed = false;
        });
      }
      return;
    }

    final query = match.group(1) ?? '';
    final slashStart = caret - query.length - 1;
    final prev = _slashTrigger;
    final same =
        prev != null && prev.blockId == block.id && prev.start == slashStart;
    if (_slashDismissed && same) return;

    final matches = _slashCommands
        .where((item) => item.matches(query))
        .toList(growable: false);
    setState(() {
      _slashDismissed = false;
      _slashTrigger = _SlashTrigger(
        blockId: block.id,
        start: slashStart,
        end: caret,
        query: query,
      );
      if (_activeSlashIndex >= matches.length) {
        _activeSlashIndex = 0;
      }
    });
  }

  KeyEventResult _handleBlockKeyEvent(_LiveBlock block, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final trigger = _slashTrigger;
    final menuOpenForBlock =
        trigger != null && trigger.blockId == block.id && !_slashDismissed;

    if (menuOpenForBlock) {
      final items = _filteredCommands;
      if (event.logicalKey == LogicalKeyboardKey.escape) {
        setState(() => _slashDismissed = true);
        return KeyEventResult.handled;
      }
      if (items.isNotEmpty) {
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
          _applySlashCommand(
            block,
            items[_activeSlashIndex.clamp(0, items.length - 1)],
          );
          return KeyEventResult.handled;
        }
      }
    }

    if (block.type == disnote.DisNoteBlockType.codeBlock) {
      if (event.logicalKey == LogicalKeyboardKey.backspace &&
          block.textController.text.isEmpty) {
        _replacePrefixAndConvert(
          block,
          type: disnote.DisNoteBlockType.paragraph,
          body: '',
        );
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    final blocks = widget.controller._blocks;
    final idx = blocks.indexOf(block);
    if (idx < 0) return KeyEventResult.ignored;
    final sel = block.textController.selection;

    if (event.logicalKey == LogicalKeyboardKey.enter) {
      final text = block.textController.text;
      // Empty list/checklist/quote -> turn back into normal paragraph.
      if ((block.isListBlock || block.type == disnote.DisNoteBlockType.quote) &&
          text.trim().isEmpty) {
        _replacePrefixAndConvert(
          block,
          type: disnote.DisNoteBlockType.paragraph,
          body: '',
        );
        return KeyEventResult.handled;
      }

      final caret = sel.isValid
          ? sel.baseOffset.clamp(0, text.length)
          : text.length;
      final before = text.substring(0, caret);
      final after = text.substring(caret);
      final nextType = block.isListBlock
          ? block.type
          : disnote.DisNoteBlockType.paragraph;

      _isMutating = true;
      block.textController.value = TextEditingValue(
        text: before,
        selection: TextSelection.collapsed(offset: before.length),
      );
      final newBlock = _LiveBlock(
        id: widget.controller._nextBlockId(),
        type: nextType,
        text: after,
      );
      blocks.insert(idx + 1, newBlock);
      _syncBlockListeners();
      _isMutating = false;

      setState(() => _slashTrigger = null);
      _focusBlock(newBlock, offset: 0);
      widget.onChanged?.call();
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.backspace &&
        sel.isValid &&
        sel.isCollapsed &&
        sel.baseOffset == 0) {
      if (block.type != disnote.DisNoteBlockType.paragraph) {
        _replacePrefixAndConvert(
          block,
          type: disnote.DisNoteBlockType.paragraph,
          body: block.textController.text,
        );
        return KeyEventResult.handled;
      }
      if (idx > 0) {
        final prev = blocks[idx - 1];
        if (!prev.isTextBlock) {
          blocks.removeAt(idx - 1);
          setState(() {});
          WidgetsBinding.instance.addPostFrameCallback((_) => prev.dispose());
          widget.onChanged?.call();
          return KeyEventResult.handled;
        }
        final prevText = prev.textController.text;
        final currentText = block.textController.text;
        _isMutating = true;
        prev.textController.value = TextEditingValue(
          text: '$prevText$currentText',
          selection: TextSelection.collapsed(offset: prevText.length),
        );
        final removed = blocks.removeAt(idx);
        _isMutating = false;

        setState(() => _slashTrigger = null);
        _focusBlock(prev, offset: prevText.length);
        WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
        widget.onChanged?.call();
        return KeyEventResult.handled;
      }
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowUp && idx > 0) {
      final prev = _findAdjacentEditableBlock(idx, -1);
      if (prev != null) {
        _focusBlock(prev);
        return KeyEventResult.handled;
      }
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown &&
        idx < blocks.length - 1) {
      final next = _findAdjacentEditableBlock(idx, 1);
      if (next != null) {
        _focusBlock(next, offset: 0);
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }

  _LiveBlock? _findAdjacentEditableBlock(int fromIndex, int step) {
    final blocks = widget.controller._blocks;
    var i = fromIndex + step;
    while (i >= 0 && i < blocks.length) {
      if (blocks[i].isTextBlock) return blocks[i];
      i += step;
    }
    return null;
  }

  void _applySlashCommand(_LiveBlock block, _SlashCommandItem item) {
    final trigger = _slashTrigger;
    final text = block.textController.text;
    final cleanedText =
        (trigger != null &&
            trigger.blockId == block.id &&
            trigger.start >= 0 &&
            trigger.end <= text.length)
        ? '${text.substring(0, trigger.start)}${text.substring(trigger.end)}'
        : text;

    setState(() {
      _slashTrigger = null;
      _activeSlashIndex = 0;
      _slashDismissed = false;
    });

    if (item.isImage) {
      _isMutating = true;
      block.textController.value = TextEditingValue(
        text: cleanedText,
        selection: TextSelection.collapsed(offset: cleanedText.length),
      );
      _isMutating = false;
      widget.onChanged?.call();
      _pickImage();
      return;
    }

    if (item.targetType == disnote.DisNoteBlockType.divider) {
      _convertToDivider(block);
      return;
    }

    _replacePrefixAndConvert(
      block,
      type: item.targetType,
      level: item.level,
      body: cleanedText.trimLeft(),
    );
  }

  void _removeDivider(_LiveBlock block) {
    final blocks = widget.controller._blocks;
    if (blocks.length <= 1) return;
    blocks.remove(block);
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) => block.dispose());
    widget.onChanged?.call();
  }

  Future<void> _pickImage() async {
    final picked = await ref.read(fileSelectionGatewayProvider).pickTaskImage();
    if (picked != null && mounted) {
      widget.controller.stageImage(picked);
    }
  }

  Widget _buildBlockRow(_LiveBlock block, int index, int numberedIndex) {
    final isFirst = index == 0;
    final hint = isFirst && block.type == disnote.DisNoteBlockType.paragraph
        ? AppStrings.editorGoiYNoiDung
        : null;
    final showSlashForBlock =
        _slashTrigger?.blockId == block.id && !_slashDismissed;

    Widget content;
    switch (block.type) {
      case disnote.DisNoteBlockType.divider:
        content = Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              const Expanded(
                child: Divider(height: 1, color: AppColors.warmDivider),
              ),
              IconButton(
                onPressed: () => _removeDivider(block),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 24,
                  height: 24,
                ),
                icon: const PlannerSvgIcon(PlannerAssets.iconX, size: 12),
              ),
            ],
          ),
        );
      case disnote.DisNoteBlockType.heading:
        final style = switch (block.level) {
          1 => AppTypography.h2,
          2 => AppTypography.h3,
          _ => AppTypography.h4,
        };
        content = Padding(
          padding: EdgeInsets.only(top: block.level == 1 ? 8 : 6, bottom: 2),
          child: _buildTextField(block, style: style, hint: hint),
        );
      case disnote.DisNoteBlockType.bulletListItem:
        content = Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 5, left: 6, right: 10),
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AppColors.slateCharcoal,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Expanded(
                child: _buildTextField(block, style: AppTypography.bodyM),
              ),
            ],
          ),
        );
      case disnote.DisNoteBlockType.numberedListItem:
        content = Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 26,
                child: Text(
                  '$numberedIndex.',
                  style: AppTypography.bodyM.copyWith(
                    color: AppColors.slateSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Expanded(
                child: _buildTextField(block, style: AppTypography.bodyM),
              ),
            ],
          ),
        );
      case disnote.DisNoteBlockType.checklistItem:
        final checked = block.checked;
        content = Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(4),
                onTap: () {
                  setState(() => block.checked = !block.checked);
                  widget.onChanged?.call();
                },
                child: Padding(
                  padding: const EdgeInsets.only(top: 2, right: 8),
                  child: Icon(
                    checked ? Icons.check_box : Icons.check_box_outline_blank,
                    size: 19,
                    color: checked
                        ? AppColors.tealPrimary
                        : AppColors.slateSecondary,
                  ),
                ),
              ),
              Expanded(
                child: _buildTextField(
                  block,
                  style: AppTypography.bodyM.copyWith(
                    decoration: checked ? TextDecoration.lineThrough : null,
                    color: checked
                        ? AppColors.slateSecondary
                        : AppColors.slateCharcoal,
                  ),
                ),
              ),
            ],
          ),
        );
      case disnote.DisNoteBlockType.quote:
        content = Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.only(left: 12, top: 2, bottom: 2),
          decoration: const BoxDecoration(
            border: Border(
              left: BorderSide(color: AppColors.tealPrimary, width: 3),
            ),
          ),
          child: _buildTextField(
            block,
            style: AppTypography.bodyM.copyWith(
              color: AppColors.slateSecondary,
              fontStyle: FontStyle.italic,
            ),
          ),
        );
      case disnote.DisNoteBlockType.codeBlock:
        content = Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          decoration: BoxDecoration(
            color: AppColors.slateCharcoal.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    block.language,
                    style: AppTypography.labelS.copyWith(
                      color: AppColors.slateSecondary,
                    ),
                  ),
                  const Spacer(),
                  InkWell(
                    onTap: () {
                      Clipboard.setData(
                        ClipboardData(text: block.textController.text),
                      );
                    },
                    child: const Icon(
                      Icons.copy_rounded,
                      size: 14,
                      color: AppColors.slateSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              _buildTextField(
                block,
                style: AppTypography.bodyS.copyWith(
                  fontFamily: 'monospace',
                  color: AppColors.slateCharcoal,
                  height: 1.5,
                ),
                multilineCode: true,
              ),
            ],
          ),
        );
      default:
        content = Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: _buildTextField(block, style: AppTypography.bodyM, hint: hint),
        );
    }

    return Column(
      key: ValueKey<String>(block.id),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        content,
        if (showSlashForBlock) ...[
          const SizedBox(height: 4),
          _SlashCommandMenu(
            scrollController: _slashScrollController,
            items: _filteredCommands,
            activeIndex: _activeSlashIndex,
            onSelect: (item) => _applySlashCommand(block, item),
          ),
        ],
      ],
    );
  }

  Widget _buildTextField(
    _LiveBlock block, {
    required TextStyle style,
    String? hint,
    bool multilineCode = false,
  }) {
    return TextField(
      focusNode: block.focusNode,
      controller: block.textController,
      minLines: multilineCode ? 2 : 1,
      maxLines: null,
      keyboardType: TextInputType.multiline,
      textInputAction: multilineCode
          ? TextInputAction.newline
          : TextInputAction.none,
      style: style.copyWith(height: multilineCode ? 1.5 : 1.45),
      decoration: InputDecoration(
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        filled: false,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 2),
        hintText: hint,
        hintStyle: AppTypography.bodyM.copyWith(
          color: AppColors.slatePlaceholder,
          height: 1.45,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final staged = widget.controller.stagedImages;
    final existingImages = widget.controller.existingImageBlocks;
    final blocks = widget.controller._blocks;
    var numberedRun = 0;

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () {
            final lastEditable = blocks.lastWhere(
              (b) => b.isTextBlock,
              orElse: () => blocks.last,
            );
            if (lastEditable.isTextBlock) {
              _focusBlock(lastEditable);
            }
          },
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: widget.flat ? 220 : 180),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: widget.flat ? 2 : 12,
                vertical: widget.flat ? 6 : 12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < blocks.length; i++)
                    () {
                      if (blocks[i].type ==
                          disnote.DisNoteBlockType.numberedListItem) {
                        numberedRun += 1;
                      } else {
                        numberedRun = 0;
                      }
                      return _buildBlockRow(blocks[i], i, numberedRun);
                    }(),
                ],
              ),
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
      margin: const EdgeInsets.symmetric(horizontal: 2),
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
