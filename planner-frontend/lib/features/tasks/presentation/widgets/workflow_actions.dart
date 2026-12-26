import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/entities/planner_task.dart';
import '../../domain/entities/task_status.dart';
import '../view_models/task_detail_view_model.dart';

class WorkflowActions extends StatelessWidget {
  const WorkflowActions({
    super.key,
    required this.task,
    required this.owner,
    required this.user,
    required this.vm,
  });
  final PlannerTask task;
  final bool owner;
  final String user;
  final TaskDetailViewModel vm;
  static const labels = {
    'withdraw': AppStrings.taskUpdatesRutReview,
    'request': AppStrings.taskUpdatesYeuCauMoLai,
    'cancel': AppStrings.tasksHuyYeuCau,
    'approve': AppStrings.tasksDuyetMoLai,
    'reject': AppStrings.tasksTuChoi,
    'reopen': AppStrings.tasksMoLaiTrucTiep,
  };
  @override
  Widget build(BuildContext context) {
    final pending = task.reopenRequest;
    final assigned = task.assigneeIds.contains(user);
    final actions = <String>[
      if (task.status == TaskStatus.inReview && assigned) 'withdraw',
      if (task.status == TaskStatus.done)
        if (pending == null) ...[
          if (owner) 'reopen' else if (assigned) 'request',
        ] else ...[
          if (owner) ...['approve', 'reject'],
          if (pending.requester == user) 'cancel',
        ],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (pending != null)
          Text(
            AppStrings.tasksChoDuyet(
              pending.target.englishLabel,
              pending.progress,
              pending.reason,
            ),
          ),
        for (final action in actions)
          OutlinedButton(
            onPressed: () => confirm(context, action),
            child: Text(labels[action]!),
          ),
      ],
    );
  }

  Future<void> confirm(BuildContext context, String action) async {
    final choose = action == 'request' || action == 'reopen';
    final edit = choose || action == 'withdraw';
    var review = false;
    var raw = action == 'withdraw' ? '90' : '40';
    var reason = '';
    String? error;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(labels[action]!),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(AppStrings.formatSeparatedPair(task.key, task.title)),
                  if (action == 'request')
                    const Text(AppStrings.tasksTaskVanGiuDoneChoDenKhi),
                  if (choose)
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final choice in [false, true])
                          ChoiceChip(
                            label: Text(
                              choice
                                  ? AppStrings.statusInReview
                                  : AppStrings.statusInProgress,
                            ),
                            selected: choice == review,
                            onSelected: (_) => set(() => review = choice),
                          ),
                      ],
                    ),
                  if (edit)
                    if (review)
                      const Text(AppStrings.tasksInReview100GiuNguyenMinhChung)
                    else
                      TextFormField(
                        initialValue: raw,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: AppStrings.tasksTienDoSauKhiChuyen099,
                        ),
                        onChanged: (v) => raw = v,
                      ),
                  const SizedBox(height: 16),
                  if (action != 'cancel')
                    TextField(
                      maxLines: 3,
                      onChanged: (v) => reason = v.trim(),
                      decoration: const InputDecoration(
                        labelText: AppStrings.taskReviewsLyDoGhiChu,
                      ),
                    )
                  else
                    const Text(AppStrings.tasksHuyYeuCauNayVaGiuNguyen),
                  if (error != null)
                    Text(
                      error!,
                      style: const TextStyle(color: AppColors.danger),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(AppStrings.commonBack),
            ),
            FilledButton(
              onPressed: () {
                final n = int.tryParse(raw);
                if (edit && !review && (n == null || n < 0 || n > 99)) {
                  set(() => error = AppStrings.tasksNhapSoNguyenTu0Den99);
                  return;
                }
                if (reason.isEmpty && action != 'cancel') {
                  set(() => error = AppStrings.tasksVuiLongNhapLyDo);
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text(AppStrings.commonConfirm),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true && context.mounted) {
      await vm.workflow(
        action,
        reason.isEmpty ? labels[action]! : reason,
        target: choose ? (review ? 'in_review' : 'in_progress') : null,
        progress: edit ? (review ? 100 : int.parse(raw)) : null,
      );
    }
  }
}
