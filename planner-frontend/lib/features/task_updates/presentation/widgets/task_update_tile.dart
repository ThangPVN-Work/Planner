import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/presentation/formatters/date_time_formatter.dart';
import '../../../../shared/presentation/formatters/progress_formatter.dart';
import '../../../../shared/presentation/widgets/app_badge.dart';
import '../../domain/entities/task_update.dart';

/// Single Stage Log row matching Figma node `36:36` (`21 Nov 09:30 | 65% | summary | bởi ...`).
class TaskUpdateTile extends StatelessWidget {
  const TaskUpdateTile({
    super.key,
    required this.update,
    required this.updaterName,
    this.onOpenSubmission,
  });

  final TaskUpdate update;
  final String updaterName;
  final VoidCallback? onOpenSubmission;

  @override
  Widget build(BuildContext context) {
    final pr = update.firstPullRequest;
    final isSubmission = update.snapshot != null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.warmDivider),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            DateTimeFormatter.stageLogTimestamp(update.createdAt),
            style: AppTypography.bodyS.copyWith(fontSize: 11),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.butterSoft,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              ProgressFormatter.percent(update.progress),
              style: AppTypography.labelS.copyWith(
                fontSize: 10.5,
                color: AppColors.slateCharcoal,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          AppPillBadge(
            label: update.type.label,
            backgroundColor: isSubmission
                ? AppColors.tealBadgeBg
                : AppColors.surfaceMuted,
            foregroundColor: isSubmission
                ? AppColors.tealDeep
                : AppColors.slateBody,
          ),
          if (pr != null) AppPillBadge.prProof(pr.badgeLabel),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 180, maxWidth: 460),
            child: Text(
              update.summary,
              style: AppTypography.labelM.copyWith(fontSize: 12),
            ),
          ),
          Text(
            AppStrings.taskUpdatesBoi(updaterName),
            style: AppTypography.bodyS.copyWith(fontSize: 11),
          ),
          if (isSubmission && onOpenSubmission != null)
            TextButton(
              onPressed: onOpenSubmission,
              child: Text(
                AppStrings.taskUpdatesDocSnapshot,
                style: AppTypography.labelS.copyWith(color: AppColors.tealDeep),
              ),
            ),
        ],
      ),
    );
  }
}
