import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/presentation/widgets/app_error_view.dart';
import '../../../../shared/presentation/widgets/planner_page.dart';
import '../../../../shared/presentation/widgets/planner_svg_icon.dart';
import '../../../../shared/presentation/formatters/date_time_formatter.dart';
import '../../../../core/error/failure.dart';
import '../../../workspaces/presentation/view_models/workspace_view_model.dart';
import '../../domain/entities/task_notification.dart';
import '../view_models/task_tools_providers.dart';

class TaskNotificationsView extends ConsumerStatefulWidget {
  const TaskNotificationsView({super.key, required this.workspaceId});
  final String workspaceId;
  @override
  ConsumerState<TaskNotificationsView> createState() => _Notifications();
}

class _Notifications extends ConsumerState<TaskNotificationsView> {
  bool unread = false, busy = false;
  String? error;
  String get w => widget.workspaceId;
  Future<void> mark([TaskNotification? item]) async {
    setState(() => busy = true);
    final result = await ref
        .read(taskNotificationViewModelProvider)
        .markRead(w, id: item?.id);
    if (!mounted) return;
    setState(() {
      busy = false;
      error = result.failureOrNull?.message;
    });
    if (item != null && result.isSuccess) {
      final target = switch (item.type) {
        'member_joined' => AppRoutes.workspaceMembers(w),
        'submission' => AppRoutes.submissionReview(w, item.taskId, item.id),
        _ => AppRoutes.taskDetail(w, item.taskId),
      };
      context.go(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(notificationsProvider(w)),
        members = ref.watch(workspaceMembersProvider(w)).value ?? [];
    return data.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => AppErrorView(
        failure: e is Failure
            ? e
            : const Failure(
                FailureCodes.loadFailed,
                AppStrings.tasksKhongTaiDuocThongBao,
              ),
        onRetry: () => ref.invalidate(notificationsProvider(w)),
      ),
      data: (items) {
        final visible = items.where((n) => !unread || !n.read).toList();
        return ListView(
          padding: EdgeInsets.all(
            MediaQuery.sizeOf(context).width < 600 ? 16 : 24,
          ),
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Text(AppStrings.appThongBao, style: AppTypography.h3),
                OutlinedButton(
                  onPressed: busy ? null : () => mark(),
                  child: const Text(AppStrings.tasksDanhDauDaDoc),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: Text(AppStrings.tasksTatCa(items.length)),
                  selected: !unread,
                  onSelected: (_) => setState(() => unread = false),
                ),
                ChoiceChip(
                  label: Text(
                    AppStrings.tasksChuaDoc(items.where((n) => !n.read).length),
                  ),
                  selected: unread,
                  onSelected: (_) => setState(() => unread = true),
                ),
              ],
            ),
            const SizedBox(height: 24),
            if (error != null)
              Text(error!, style: const TextStyle(color: AppColors.danger)),
            if (visible.isEmpty)
              const PlannerPanel(
                child: Text(AppStrings.tasksKhongCoThongBaoTrongMucNay),
              ),
            for (final item in visible)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Material(
                  color: item.read
                      ? AppColors.canvasWarm
                      : AppColors.tealBadgeBg,
                  borderRadius: BorderRadius.circular(8),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    leading: const PlannerSvgIcon(
                      PlannerAssets.iconBell,
                      size: 22,
                    ),
                    title: Text(
                      AppStrings.formatSeparatedPair(item.taskKey, item.label),
                      style: AppTypography.labelM,
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.title),
                          const SizedBox(height: 8),
                          Text(
                            AppStrings.formatSeparatedPair(
                              members
                                      .where((m) => m.id == item.actor)
                                      .firstOrNull
                                      ?.displayName ??
                                  AppStrings.graphThanhVien,
                              DateTimeFormatter.stageLogTimestamp(
                                item.createdAt,
                              ),
                            ),
                            style: AppTypography.bodyS,
                          ),
                        ],
                      ),
                    ),
                    trailing: item.read
                        ? null
                        : const CircleAvatar(
                            radius: 4,
                            backgroundColor: AppColors.tealPrimary,
                          ),
                    onTap: busy ? null : () => mark(item),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
