import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../topic_colors.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/repository_providers.dart';
import '../../../../app/di/session_provider.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../shared/domain/models/page_result.dart';
import '../../../../shared/presentation/widgets/app_button.dart';
import '../../domain/entities/topic.dart';

final workspaceTopicsProvider = FutureProvider.autoDispose
    .family<List<Topic>, String>((ref, workspaceId) async {
      ref.watch(sessionProvider);
      final repo = ref.watch(topicRepositoryProvider);
      final result = await collectPages<Topic>(
        (cursor) => repo.listTopics(workspaceId: workspaceId, cursor: cursor),
        active: () => ref.mounted,
      );
      return switch (result) {
        Success(:final value) => value.items,
        Failed(:final failure) => throw failure,
      };
    });

Future<Topic?> showTopicFormDialog(
  BuildContext context,
  WidgetRef ref, {
  required String workspaceId,
  required int expectedWorkspaceVersion,
  Topic? existing,
}) async {
  final controller = TextEditingController(text: existing?.title ?? '');
  final description = TextEditingController(text: existing?.description ?? '');
  final existingTopics =
      ref.read(workspaceTopicsProvider(workspaceId)).value ?? const <Topic>[];
  final palette = topicColors.keys.toList(growable: false);
  final usedColors = existingTopics.map((t) => t.color).toSet();
  final autoColor = palette.firstWhere(
    (c) => !usedColors.contains(c),
    orElse: () => palette[existingTopics.length % palette.length],
  );
  String color = existing?.color ?? autoColor;
  Failure? localFailure;
  var saving = false;

  final result = await showDialog<Topic>(
    context: context,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (context, setModalState) => AlertDialog(
        title: Text(
          existing == null
              ? AppStrings.topicsTaoTopicMoi
              : AppStrings.tasksDoiTenTopic,
          style: AppTypography.h3,
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.topicsTenTopicModuleNhomCongViec,
                  style: AppTypography.labelM,
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: controller,
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: AppStrings.topicsViDuAuthentication,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: description,
                  maxLines: 3,
                  maxLength: 2000,
                  decoration: const InputDecoration(
                    labelText: AppStrings.taskReviewsMoTa,
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final entry in topicColors.entries)
                      ChoiceChip(
                        avatar: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: entry.value.$3,
                            shape: BoxShape.circle,
                          ),
                        ),
                        label: Text(
                          entry.value.$1,
                          style: AppTypography.labelS.copyWith(
                            color: entry.value.$3,
                          ),
                        ),
                        backgroundColor: entry.value.$2,
                        selectedColor: entry.value.$2,
                        side: BorderSide(
                          color: color == entry.key
                              ? entry.value.$3
                              : entry.value.$3.withValues(alpha: 0.25),
                          width: color == entry.key ? 1.5 : 1,
                        ),
                        showCheckmark: true,
                        checkmarkColor: entry.value.$3,
                        selected: color == entry.key,
                        onSelected: (_) =>
                            setModalState(() => color = entry.key),
                      ),
                  ],
                ),
                if (localFailure != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    localFailure!.message,
                    style: AppTypography.bodyS.copyWith(
                      color: AppColors.danger,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          AppButton(
            label: AppStrings.commonCancel,
            variant: AppButtonVariant.outline,
            onPressed: saving ? null : () => Navigator.of(dialogCtx).pop(),
          ),
          AppButton(
            label: existing == null
                ? AppStrings.topicsTaoTopic
                : AppStrings.commonSaveChanges,
            isLoading: saving,
            onPressed: () async {
              final title = controller.text.trim();
              if (title.isEmpty || title.length > 200) {
                setModalState(() {
                  localFailure = const Failure(
                    FailureCodes.validationFailed,
                    AppStrings.topicsTenTopicPhaiTu1Den200,
                  );
                });
                return;
              }
              setModalState(() {
                saving = true;
                localFailure = null;
              });
              final repo = ref.read(topicRepositoryProvider);
              final result = existing == null
                  ? await repo.createTopic(
                      workspaceId: workspaceId,
                      title: title,
                      description: description.text,
                      color: color,
                    )
                  : await repo.updateTopic(
                      workspaceId: workspaceId,
                      topicId: existing.id,
                      title: title,
                      description: description.text,
                      color: color,
                      expectedWorkspaceVersion: expectedWorkspaceVersion,
                    );
              if (!dialogCtx.mounted) return;
              switch (result) {
                case Success(:final value):
                  ref.invalidate(workspaceTopicsProvider(workspaceId));
                  ref.invalidate(activeWorkspaceProvider(workspaceId));
                  if (dialogCtx.mounted) Navigator.of(dialogCtx).pop(value);
                case Failed(:final failure):
                  setModalState(() {
                    saving = false;
                    localFailure = failure;
                  });
              }
            },
          ),
        ],
      ),
    ),
  );
  controller.dispose();
  description.dispose();
  return result;
}
