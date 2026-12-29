import 'package:disnote_flutter/disnote_flutter.dart' as disnote;

import '../../../../shared/domain/models/disnote_document.dart';

Map<String, Object?> _normalizeInline(Map<String, Object?> node) {
  final type = node['type']?.toString() ?? 'text';
  if (type == 'mention') {
    final props = node['props'] is Map
        ? Map<String, Object?>.from(node['props'] as Map)
        : const <String, Object?>{};
    final entityType =
        (node['entityType'] ?? props['entityType'])?.toString() ?? 'user';
    final entityId = (node['entityId'] ?? props['entityId'])?.toString() ?? '';
    final label = (node['label'] ?? props['label'])?.toString() ?? entityId;
    return <String, Object?>{
      'type': 'mention',
      'entityType': entityType.isEmpty ? 'user' : entityType,
      'entityId': entityId.isEmpty ? 'unknown' : entityId,
      'label': label.isEmpty ? 'user' : label,
    };
  }
  if (type == 'text') {
    final marks = node['marks'] is List
        ? (node['marks'] as List)
              .whereType<Map>()
              .map((m) => Map<String, Object?>.from(m))
              .where(
                (m) => m['type'] is String && (m['type'] as String).isNotEmpty,
              )
              .toList(growable: false)
        : null;
    return <String, Object?>{
      'type': 'text',
      'text': node['text']?.toString() ?? '',
      if (marks != null && marks.isNotEmpty) 'marks': marks,
    };
  }
  if (type == 'link') {
    final href = node['href']?.toString() ?? '';
    final content = node['content'] is List
        ? (node['content'] as List)
              .whereType<Map>()
              .map(
                (n) => <String, Object?>{
                  'type': 'text',
                  'text': n['text']?.toString() ?? '',
                },
              )
              .toList(growable: false)
        : <Map<String, Object?>>[
            <String, Object?>{'type': 'text', 'text': href},
          ];
    if (href.isNotEmpty) {
      return <String, Object?>{
        'type': 'link',
        'href': href,
        'content': content,
      };
    }
    return <String, Object?>{
      'type': 'text',
      'text': content.map((c) => c['text'] ?? '').join(),
    };
  }
  if (type == 'reference') {
    final entityType = node['entityType']?.toString() ?? 'document';
    final entityId = node['entityId']?.toString() ?? '';
    final label = node['label']?.toString() ?? entityId;
    if (entityId.isNotEmpty) {
      return <String, Object?>{
        'type': 'reference',
        'entityType': entityType,
        'entityId': entityId,
        'label': label.isEmpty ? entityId : label,
      };
    }
  }
  // Fallback unknown inline nodes to plain text so SDK parsing never throws.
  final fallbackText =
      node['text']?.toString() ?? node['label']?.toString() ?? '';
  return <String, Object?>{'type': 'text', 'text': fallbackText};
}

Map<String, Object?> _normalizeBlock(Map<String, Object?> block, int index) {
  final copy = Map<String, Object?>.from(block);
  final rawId = copy['id']?.toString().trim() ?? '';
  copy['id'] = rawId.isEmpty ? 'blk-norm-$index' : rawId;
  final rawType = copy['type']?.toString().trim() ?? '';
  copy['type'] = rawType.isEmpty ? disnote.DisNoteBlockType.paragraph : rawType;
  final rawVersion = copy['version'];
  copy['version'] = rawVersion is int && rawVersion > 0 ? rawVersion : 1;
  copy['props'] = copy['props'] is Map
      ? Map<String, Object?>.from(copy['props'] as Map)
      : <String, Object?>{};
  if (copy['content'] is List) {
    copy['content'] = (copy['content'] as List)
        .whereType<Map>()
        .map((n) => _normalizeInline(Map<String, Object?>.from(n)))
        .toList(growable: false);
  } else {
    copy.remove('content');
  }
  if (copy['children'] is List) {
    var childIdx = 0;
    copy['children'] = (copy['children'] as List)
        .whereType<Map>()
        .map((c) => _normalizeBlock(Map<String, Object?>.from(c), ++childIdx))
        .toList(growable: false);
  } else {
    copy.remove('children');
  }
  return copy;
}

/// Converts Planner's domain [DisNoteDocumentValue] into the official
/// `disnote_flutter` [disnote.DisNoteDocument] model, defensively normalizing
/// legacy/partial blocks and mentions so rendering or editing never crashes.
disnote.DisNoteDocument toSdkDisNoteDocument(
  DisNoteDocumentValue value, {
  String? title,
}) {
  final nowIso = DateTime.now().toUtc().toIso8601String();
  try {
    final raw = Map<String, Object?>.from(value.toJson());
    final meta = raw['metadata'] is Map
        ? Map<String, Object?>.from(raw['metadata'] as Map)
        : <String, Object?>{};
    if (meta['createdAt'] is! String ||
        (meta['createdAt'] as String).trim().isEmpty) {
      meta['createdAt'] = nowIso;
    }
    if (meta['updatedAt'] is! String ||
        (meta['updatedAt'] as String).trim().isEmpty) {
      meta['updatedAt'] = nowIso;
    }
    meta.putIfAbsent('locale', () => 'vi');
    if (title != null && title.trim().isNotEmpty) {
      meta['title'] = title.trim();
    }
    if (meta['tags'] is List) {
      meta['tags'] = (meta['tags'] as List).whereType<String>().toList(
        growable: false,
      );
    } else {
      meta.remove('tags');
    }
    if (meta['attributes'] is! Map) {
      meta.remove('attributes');
    }
    raw['metadata'] = meta;
    raw['format'] = disnote.DisNoteContract.documentFormat;
    raw['schemaVersion'] = disnote.DisNoteContract.schemaVersion;
    final rawId = raw['id']?.toString().trim() ?? '';
    raw['id'] = rawId.isEmpty
        ? 'doc-${DateTime.now().microsecondsSinceEpoch}'
        : rawId;
    if (raw['blocks'] is List) {
      var idx = 0;
      var numberedRun = 0;
      raw['blocks'] = (raw['blocks'] as List)
          .whereType<Map>()
          .map((b) {
            final normalized = _normalizeBlock(
              Map<String, Object?>.from(b),
              ++idx,
            );
            if (normalized['type'] ==
                disnote.DisNoteBlockType.numberedListItem) {
              numberedRun += 1;
              final props = Map<String, Object?>.from(
                normalized['props'] as Map? ?? const <String, Object?>{},
              );
              props['index'] = numberedRun;
              normalized['props'] = props;
            } else {
              numberedRun = 0;
            }
            return normalized;
          })
          .toList(growable: false);
    } else {
      raw['blocks'] = const <Map<String, Object?>>[];
    }
    final parsed = disnote.DisNoteDocument.fromJson(raw);
    if (parsed.blocks.isNotEmpty) return parsed;
    return parsed.copyWith(
      blocks: <disnote.DisNoteBlock>[
        disnote.DisNoteBlock(
          id: 'blk-${DateTime.now().microsecondsSinceEpoch}',
          type: disnote.DisNoteBlockType.paragraph,
          version: 1,
        ),
      ],
    );
  } catch (_) {
    final fallbackText = value.toPlainText(includeMentions: true);
    final images = value.images;
    final blocks = <disnote.DisNoteBlock>[
      disnote.DisNoteBlock(
        id: 'blk-fallback-1',
        type: disnote.DisNoteBlockType.paragraph,
        version: 1,
        content: fallbackText.isEmpty
            ? const <disnote.DisNoteInline>[]
            : <disnote.DisNoteInline>[disnote.DisNoteText(fallbackText)],
      ),
      for (final img in images)
        disnote.DisNoteBlock(
          id: img.blockId,
          type: disnote.DisNoteBlockType.image,
          version: 1,
          props: <String, Object?>{'assetId': img.assetId, 'alt': img.alt},
        ),
    ];
    return disnote.DisNoteDocument(
      id: value.id,
      metadata: disnote.DisNoteMetadata(
        locale: 'vi',
        createdAt: nowIso,
        updatedAt: nowIso,
      ),
      blocks: List<disnote.DisNoteBlock>.unmodifiable(blocks),
    );
  }
}

/// Converts an edited [disnote.DisNoteDocument] back into Planner's domain
/// [DisNoteDocumentValue], preserving canonical format and schema version.
DisNoteDocumentValue fromSdkDisNoteDocument(disnote.DisNoteDocument document) {
  final json = Map<String, Object?>.from(document.toJson());
  json['format'] = DisNoteDocumentValue.canonicalFormat;
  json['schemaVersion'] = DisNoteDocumentValue.supportedSchemaVersion;
  return DisNoteDocumentValue.fromJson(json);
}

/// Appends an image block to [document] using `disnote_flutter`'s immutable model.
disnote.DisNoteDocument appendImageToSdkDocument(
  disnote.DisNoteDocument document, {
  required String assetId,
  String alt = '',
}) {
  final id = 'img_${DateTime.now().microsecondsSinceEpoch}';
  final block = disnote.DisNoteBlock(
    id: id,
    type: disnote.DisNoteBlockType.image,
    version: 1,
    props: <String, Object?>{'assetId': assetId, 'alt': alt},
  );
  return document.copyWith(
    blocks: List<disnote.DisNoteBlock>.unmodifiable(<disnote.DisNoteBlock>[
      ...document.blocks,
      block,
    ]),
  );
}
