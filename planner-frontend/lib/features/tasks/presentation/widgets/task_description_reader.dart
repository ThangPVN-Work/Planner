import 'package:disnote_flutter/disnote_flutter.dart' as disnote;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../../app/di/core_providers.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/domain/models/disnote_document.dart';
import 'disnote_sdk_bridge.dart';

/// Renders canonical `DisNoteDocumentValue` blocks using the official
/// `disnote_flutter` [disnote.DisNoteDocumentView] widget, supporting rich
/// blocks (headings, lists, checklists, quotes, code, math, bookmarks, tables,
/// callouts), `@mentions`, and authenticated task image blocks.
class TaskDescriptionReader extends ConsumerWidget {
  const TaskDescriptionReader({
    super.key,
    required this.document,
    this.imageBuilder,
  });

  final DisNoteDocumentValue document;
  final Widget Function(String assetId, String alt)? imageBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasAnyText = document.toPlainText(includeMentions: true).isNotEmpty;
    final hasImages = document.images.isNotEmpty;
    final hasStructuralBlocks = document.blocks.any((block) {
      final type = block['type']?.toString();
      return type == disnote.DisNoteBlockType.divider ||
          type == disnote.DisNoteBlockType.codeBlock ||
          type == disnote.DisNoteBlockType.math ||
          type == disnote.DisNoteBlockType.checklistItem;
    });
    if (!hasAnyText && !hasImages && !hasStructuralBlocks) {
      return Text(
        AppStrings.tasksChuaCoMoTaChiTietCho,
        style: AppTypography.bodyS.copyWith(color: AppColors.slateSecondary),
      );
    }

    final sdkDoc = toSdkDisNoteDocument(document);
    return disnote.DisNoteDocumentView(
      document: sdkDoc,
      locale: 'vi',
      scrollable: false,
      theme: disnote.DisNoteRendererTheme(
        padding: EdgeInsets.zero,
        blockSpacing: 8,
        maxContentWidth: 920,
        textStyle: AppTypography.bodyM,
        headingStyles: <int, TextStyle>{
          1: AppTypography.h2,
          2: AppTypography.h3,
          3: AppTypography.h4,
        },
        quoteDecoration: const BoxDecoration(
          border: Border(
            left: BorderSide(color: AppColors.tealPrimary, width: 3),
          ),
        ),
        codeDecoration: BoxDecoration(
          color: AppColors.slateCharcoal.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      onLinkTap: (uri) {
        if (uri.scheme == 'https' || uri.scheme == 'http') {
          ref.read(externalNavigationGatewayProvider).openExternalUrl(uri);
        }
      },
      blockBuilders: <String, disnote.DisNoteBlockBuilder>{
        disnote.DisNoteBlockType.heading: (context, block) {
          final level =
              (block.props['level'] is int ? block.props['level']! as int : 1)
                  .clamp(1, 3);
          final style = switch (level) {
            1 => AppTypography.h2,
            2 => AppTypography.h3,
            _ => AppTypography.h4,
          };
          final text = block.content.map((node) {
            if (node is disnote.DisNoteText) return node.text;
            if (node is disnote.DisNoteMention) return '@${node.label}';
            if (node is disnote.DisNoteLink) {
              return node.content.map((c) => c.text).join();
            }
            return '';
          }).join();
          return Padding(
            padding: EdgeInsets.only(top: level == 1 ? 8 : 6, bottom: 2),
            child: SelectableText(text, style: style),
          );
        },
        if (imageBuilder != null)
          disnote.DisNoteBlockType.image: (context, block) {
            final assetId = block.props['assetId'] as String? ?? '';
            final alt = block.props['alt'] as String? ?? '';
            if (assetId.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 4),
              child: imageBuilder!(assetId, alt),
            );
          },
      },
    );
  }
}
