import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/domain/models/disnote_document.dart';

/// Renders canonical `DisNoteDocumentValue` paragraphs, `@mentions`, and image blocks
/// without importing internal asset ViewModels across feature boundaries.
class TaskDescriptionReader extends StatelessWidget {
  const TaskDescriptionReader({
    super.key,
    required this.document,
    this.imageBuilder,
  });

  final DisNoteDocumentValue document;
  final Widget Function(String assetId, String alt)? imageBuilder;

  @override
  Widget build(BuildContext context) {
    final text = document.toPlainText(includeMentions: true);
    final mentions = document.mentions;
    final images = document.images;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text.isEmpty ? AppStrings.tasksChuaCoMoTaChiTietCho : text,
          style: AppTypography.bodyM.copyWith(
            fontSize: 13,
            color: text.isEmpty
                ? AppColors.slateMuted
                : AppColors.slateCharcoal,
          ),
        ),
        if (mentions.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final mention in mentions)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.tealBadgeBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    AppStrings.tasksFormatted(mention.label),
                    style: AppTypography.labelS.copyWith(
                      color: AppColors.tealDeep,
                    ),
                  ),
                ),
            ],
          ),
        ],
        if (images.isNotEmpty && imageBuilder != null)
          for (final img in images) imageBuilder!(img.assetId, img.alt),
      ],
    );
  }
}
