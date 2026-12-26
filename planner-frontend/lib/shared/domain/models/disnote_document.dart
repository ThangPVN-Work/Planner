import 'package:planner_frontend/core/l10n/app_strings.dart';

import 'dart:convert';

/// Pure Dart representation of canonical `disnote-document` (schemaVersion = 1).
/// Preserves unknown block types and custom props without loss on round-trip.
final class DisNoteDocumentValue {
  DisNoteDocumentValue._(this._raw);

  final Map<String, Object?> _raw;

  static const String canonicalFormat = 'disnote-document';
  static const int supportedSchemaVersion = 1;
  static final RegExp _mongoIdPattern = RegExp(r'^[a-fA-F0-9]{24}$');

  factory DisNoteDocumentValue.fromJson(Map<String, Object?> json) {
    final cloned = _deepCopyMap(json);
    final format = cloned['format'];
    final schemaVersion = cloned['schemaVersion'];
    final id = cloned['id'];
    final blocks = cloned['blocks'];
    final metadata = cloned['metadata'];

    if (format != canonicalFormat) {
      throw FormatException(AppStrings.appUnsupportedDocumentFormat(format));
    }
    if (schemaVersion is! int || schemaVersion != supportedSchemaVersion) {
      throw FormatException(
        AppStrings.appUnsupportedSchemaversion(schemaVersion),
      );
    }
    if (id is! String || id.trim().isEmpty) {
      throw const FormatException(AppStrings.appDocumentIdIsRequired);
    }
    if (blocks is! List) {
      throw const FormatException(AppStrings.appDocumentBlocksMustBeAList);
    }
    if (metadata is! Map) {
      throw const FormatException(AppStrings.appDocumentMetadataMustBeAnObject);
    }
    return DisNoteDocumentValue._(cloned);
  }

  factory DisNoteDocumentValue.fromPlainText(
    String text, {
    String? documentId,
    List<DisNoteMentionRef> mentions = const [],
    List<DisNoteImageBlockRef> images = const [],
    DateTime? timestampUtc,
  }) {
    final nowIso = (timestampUtc ?? DateTime.now().toUtc()).toIso8601String();
    final id = documentId ?? 'doc-${DateTime.now().microsecondsSinceEpoch}';
    final blocks = <Map<String, Object?>>[];

    final paragraphs = text.trim().isEmpty
        ? <String>['']
        : text.trim().split(RegExp(r'\n{2,}|\r\n\r\n'));

    for (var i = 0; i < paragraphs.length; i++) {
      final line = paragraphs[i];
      final inlineNodes = <Map<String, Object?>>[];
      if (line.isNotEmpty) {
        inlineNodes.add(<String, Object?>{'type': 'text', 'text': line});
      }
      if (i == paragraphs.length - 1 && mentions.isNotEmpty) {
        for (final mention in mentions) {
          if (inlineNodes.isNotEmpty) {
            inlineNodes.add(const <String, Object?>{
              'type': 'text',
              'text': ' ',
            });
          }
          inlineNodes.add(<String, Object?>{
            'type': 'mention',
            'props': <String, Object?>{
              'entityType': 'user',
              'entityId': mention.userId,
              'label': mention.label,
            },
          });
        }
      }
      blocks.add(<String, Object?>{
        'id': '$id-p-${i + 1}',
        'type': 'paragraph',
        'version': 1,
        'props': const <String, Object?>{},
        'content': inlineNodes,
      });
    }

    for (var j = 0; j < images.length; j++) {
      final img = images[j];
      blocks.add(<String, Object?>{
        'id': '$id-img-${j + 1}',
        'type': 'image',
        'version': 1,
        'props': <String, Object?>{'assetId': img.assetId, 'alt': img.alt},
      });
    }

    return DisNoteDocumentValue.fromJson(<String, Object?>{
      'format': canonicalFormat,
      'schemaVersion': supportedSchemaVersion,
      'id': id,
      'blocks': blocks,
      'metadata': <String, Object?>{
        'createdAt': nowIso,
        'updatedAt': nowIso,
        'locale': 'vi',
      },
    });
  }

  String get id => _raw['id'] as String;

  List<Map<String, Object?>> get blocks => (_raw['blocks'] as List)
      .whereType<Map>()
      .map((item) => _deepCopyMap(Map<String, Object?>.from(item)))
      .toList(growable: false);

  Map<String, Object?> toJson() => _deepCopyMap(_raw);

  /// Updates editable text/mentions/images while preserving unknown blocks intact.
  DisNoteDocumentValue copyWithUpdatedContent({
    required String plainText,
    List<DisNoteMentionRef> mentions = const [],
    List<DisNoteImageBlockRef> images = const [],
    DateTime? updatedAtUtc,
  }) {
    final nowIso = (updatedAtUtc ?? DateTime.now().toUtc()).toIso8601String();
    final preservedUnknownBlocks = blocks
        .where((b) => b['type'] != 'paragraph' && b['type'] != 'image')
        .toList();

    final rebuilt = DisNoteDocumentValue.fromPlainText(
      plainText,
      documentId: id,
      mentions: mentions,
      images: images,
      timestampUtc: updatedAtUtc,
    );

    final nextRaw = _deepCopyMap(_raw);
    nextRaw['blocks'] = <Object?>[...rebuilt.blocks, ...preservedUnknownBlocks];
    final nextMeta = Map<String, Object?>.from(
      (nextRaw['metadata'] as Map?) ?? const <String, Object?>{},
    );
    nextMeta['updatedAt'] = nowIso;
    nextMeta.putIfAbsent('createdAt', () => nowIso);
    nextMeta.putIfAbsent('locale', () => 'vi');
    nextRaw['metadata'] = nextMeta;
    return DisNoteDocumentValue.fromJson(nextRaw);
  }

  DisNoteDocumentValue appendImageBlock({
    required String assetId,
    required String alt,
  }) {
    if (!_mongoIdPattern.hasMatch(assetId)) {
      throw FormatException(AppStrings.appInvalidAssetid(assetId));
    }
    final nextRaw = _deepCopyMap(_raw);
    final nextBlocks = List<Object?>.from(nextRaw['blocks'] as List);
    nextBlocks.add(<String, Object?>{
      'id': '$id-img-${DateTime.now().microsecondsSinceEpoch}',
      'type': 'image',
      'version': 1,
      'props': <String, Object?>{'assetId': assetId, 'alt': alt},
    });
    nextRaw['blocks'] = nextBlocks;
    final nextMeta = Map<String, Object?>.from(nextRaw['metadata'] as Map);
    nextMeta['updatedAt'] = DateTime.now().toUtc().toIso8601String();
    nextRaw['metadata'] = nextMeta;
    return DisNoteDocumentValue.fromJson(nextRaw);
  }

  String toPlainText({bool includeMentions = true}) {
    final paragraphs = <String>[];
    for (final block in blocks) {
      if (block['type'] == 'image') continue;
      final buffer = StringBuffer();
      _collectBlockText(block, buffer, includeMentions: includeMentions);
      final line = buffer.toString().trim();
      if (line.isNotEmpty) {
        paragraphs.add(line);
      }
    }
    return paragraphs.join('\n\n');
  }

  List<DisNoteMentionRef> get mentions {
    final found = <String, DisNoteMentionRef>{};
    void walk(Object? node) {
      if (node is List) {
        for (final item in node) {
          walk(item);
        }
        return;
      }
      if (node is Map) {
        if (node['type'] == 'mention') {
          final props = node['props'];
          final map = props is Map ? props : node;
          final entityId = (map['entityId'] ?? map['userId'])?.toString();
          final label = map['label']?.toString() ?? entityId ?? '';
          if (entityId != null && _mongoIdPattern.hasMatch(entityId)) {
            found[entityId] = DisNoteMentionRef(userId: entityId, label: label);
          }
        }
        for (final value in node.values) {
          walk(value);
        }
      }
    }

    walk(_raw['blocks']);
    return found.values.toList(growable: false);
  }

  List<DisNoteImageBlockRef> get images {
    final found = <DisNoteImageBlockRef>[];
    for (final block in blocks) {
      if (block['type'] == 'image' && block['props'] is Map) {
        final props = Map<String, Object?>.from(block['props'] as Map);
        final assetId = props['assetId']?.toString() ?? '';
        if (_mongoIdPattern.hasMatch(assetId)) {
          found.add(
            DisNoteImageBlockRef(
              blockId: block['id']?.toString() ?? assetId,
              assetId: assetId,
              alt: props['alt']?.toString() ?? AppStrings.appAnhDinhKem,
            ),
          );
        }
      }
    }
    return found;
  }

  void _collectBlockText(
    Object? node,
    StringBuffer buffer, {
    required bool includeMentions,
  }) {
    if (node is List) {
      for (final item in node) {
        _collectBlockText(item, buffer, includeMentions: includeMentions);
      }
      return;
    }
    if (node is Map) {
      final type = node['type'];
      if (type == 'text' && node['text'] is String) {
        buffer.write(node['text'] as String);
        return;
      }
      if (type == 'mention') {
        if (includeMentions) {
          final props = node['props'];
          final label =
              (props is Map ? props['label'] : node['label'])?.toString() ??
              'user';
          buffer.write('@$label');
        }
        return;
      }
      if (node['content'] != null) {
        _collectBlockText(
          node['content'],
          buffer,
          includeMentions: includeMentions,
        );
      }
      if (node['children'] != null) {
        _collectBlockText(
          node['children'],
          buffer,
          includeMentions: includeMentions,
        );
      }
    }
  }

  static Map<String, Object?> _deepCopyMap(Map<Object?, Object?> input) {
    final encoded = jsonEncode(input);
    return Map<String, Object?>.from(jsonDecode(encoded) as Map);
  }
}

final class DisNoteMentionRef {
  const DisNoteMentionRef({required this.userId, required this.label});
  final String userId;
  final String label;
}

final class DisNoteImageBlockRef {
  const DisNoteImageBlockRef({
    required this.blockId,
    required this.assetId,
    required this.alt,
  });

  final String blockId;
  final String assetId;
  final String alt;
}
