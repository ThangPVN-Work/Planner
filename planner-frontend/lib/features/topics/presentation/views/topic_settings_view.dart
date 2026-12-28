import 'package:planner_frontend/core/constants/task_view_modes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../topic_colors.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../view_models/topic_settings_view_model.dart';
import '../../../../app/di/session_provider.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/presentation/widgets/app_button.dart';
import '../../../../shared/presentation/widgets/planner_page.dart';
import '../../../tasks/domain/entities/planner_task.dart';
import '../../../tasks/domain/task_label_parser.dart';
import '../../../tasks/presentation/view_models/task_board_view_model.dart';
import '../../../workspaces/domain/entities/workspace.dart';
import '../../domain/entities/topic.dart';
import '../view_models/topic_view_model.dart';

class TopicSettingsView extends ConsumerStatefulWidget {
  const TopicSettingsView({super.key, required this.workspaceId});
  final String workspaceId;
  @override
  ConsumerState<TopicSettingsView> createState() => _TopicSettings();
}

class _TopicSettings extends ConsumerState<TopicSettingsView> {
  final name = TextEditingController(), description = TextEditingController();
  String? selected;
  String color = 'butter';
  bool creating = false, busy = false;
  String? error;
  String? seeded;
  List<String> labels = [];
  String get w => widget.workspaceId;
  @override
  void dispose() {
    name.dispose();
    description.dispose();
    super.dispose();
  }

  void choose(Topic? topic, Workspace workspace) {
    selected = topic?.id;
    creating = topic == null;
    seeded = topic?.id;
    name.text = topic?.title ?? '';
    description.text = topic?.description ?? '';
    color = topic?.color ?? 'butter';
    labels = [...workspace.labels];
  }

  Future<void> save(Workspace workspace) async {
    if (name.text.trim().isEmpty || name.text.trim().length > 200) {
      setState(() => error = AppStrings.topicsTenTopicPhaiTu1Den2002);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    final result = await ref
        .read(topicSettingsViewModelProvider)
        .save(
          workspace: workspace,
          topicId: creating ? null : selected,
          title: name.text.trim(),
          description: description.text,
          color: color,
          labels: labels,
        );
    if (!mounted) return;
    setState(() {
      busy = false;
      error = result.error;
      if (result.topic != null) {
        creating = false;
        selected = result.topic!.id;
        seeded = selected;
      }
    });
    if (result.topic != null && error == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.topicsDaLuuTopic)),
      );
    }
  }

  Future<void> addLabel() async {
    final text = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(AppStrings.topicsThemLabel),
        content: TextField(
          controller: text,
          autofocus: true,
          maxLength: 48,
          decoration: const InputDecoration(
            hintText: AppStrings.topicsViDuFrontend,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(AppStrings.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, text.text.trim()),
            child: const Text(AppStrings.topicsThemLabel),
          ),
        ],
      ),
    );
    text.dispose();
    final normalized = value == null ? '' : normalizeSingleTaskLabel(value);
    if (normalized.isNotEmpty && mounted) {
      setState(() => labels = {...labels, normalized}.toList());
    }
  }

  @override
  Widget build(BuildContext context) {
    final workspace = ref.watch(activeWorkspaceProvider(w));
    final topicData = ref.watch(workspaceTopicsProvider(w));
    final tasks = ref.watch(taskBoardViewModelProvider(w)).tasks;
    return workspace.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: TextButton(
          onPressed: () => ref.invalidate(activeWorkspaceProvider(w)),
          child: const Text(AppStrings.commonRetry),
        ),
      ),
      data: (space) {
        final topics = topicData.value ?? [];
        if (seeded == null && !creating && topics.isNotEmpty) {
          choose(topics.first, space);
        }
        if (topics.isEmpty && !creating && !topicData.isLoading) {
          choose(null, space);
        }
        final owner =
            ref.watch(sessionProvider).session?.ownsWorkspace(w) ?? false;
        Widget list() => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final topic in topics)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Material(
                  color: AppColors.canvasWarm,
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setState(() => choose(topic, space)),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  topic.title,
                                  style: AppTypography.labelM.copyWith(
                                    color:
                                        (topicColors[topic.color] ??
                                                topicColors['teal']!)
                                            .$3,
                                  ),
                                ),
                              ),
                              Text(
                                AppStrings.topicsTask(
                                  tasks
                                      .where((t) => t.topicId == topic.id)
                                      .length,
                                ),
                                style: AppTypography.bodyS,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          LinearProgressIndicator(
                            value: _progress(
                              tasks.where((t) => t.topicId == topic.id),
                            ),
                            color: AppColors.tealPrimary,
                            backgroundColor: AppColors.tealBadgeBg,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: AppButton(
                label: AppStrings.topicsTaoTopicMoi2,
                onPressed: () => setState(() => choose(null, space)),
              ),
            ),
          ],
        );
        final form = PlannerPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(AppStrings.topicsThongTinTopic, style: AppTypography.h3),
              const SizedBox(height: 24),
              plannerField(
                AppStrings.topicsTenTopic,
                TextField(
                  controller: name,
                  maxLength: 200,
                  decoration: const InputDecoration(counterText: ''),
                ),
              ),
              plannerField(
                AppStrings.taskReviewsMoTa,
                TextField(
                  controller: description,
                  maxLines: 3,
                  maxLength: 2000,
                  decoration: const InputDecoration(counterText: ''),
                ),
              ),
              Text(AppStrings.topicsMauHienThi, style: AppTypography.bodyS),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in topicColors.entries)
                    ChoiceChip(
                      avatar: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: c.value.$3,
                          shape: BoxShape.circle,
                        ),
                      ),
                      label: Text(
                        c.value.$1,
                        style: AppTypography.labelS.copyWith(color: c.value.$3),
                      ),
                      selected: color == c.key,
                      backgroundColor: c.value.$2,
                      selectedColor: c.value.$2,
                      side: BorderSide(
                        color: color == c.key
                            ? c.value.$3
                            : c.value.$3.withValues(alpha: 0.25),
                        width: color == c.key ? 1.5 : 1,
                      ),
                      showCheckmark: true,
                      checkmarkColor: c.value.$3,
                      onSelected: (_) => setState(() => color = c.key),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                AppStrings.topicsLabelTrongWorkspace,
                style: AppTypography.labelM,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final label in labels)
                    InputChip(
                      label: Text(label),
                      onDeleted: owner
                          ? () => setState(() => labels.remove(label))
                          : null,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (owner)
                Align(
                  alignment: Alignment.centerLeft,
                  child: AppButton(
                    label: AppStrings.topicsThemLabel,
                    variant: AppButtonVariant.outline,
                    onPressed: addLabel,
                  ),
                ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    error!,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                ),
              const SizedBox(height: 24),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  AppButton(
                    label: AppStrings.commonCancel,
                    variant: AppButtonVariant.outline,
                    onPressed: () {
                      final old = topics
                          .where((t) => t.id == selected)
                          .firstOrNull;
                      setState(() => choose(old, space));
                    },
                  ),
                  AppButton(
                    label: AppStrings.topicsLuuTopic,
                    isLoading: busy,
                    onPressed: () => save(space),
                  ),
                ],
              ),
            ],
          ),
        );
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(AppStrings.topicsTopicLabel, style: AppTypography.h3),
            const SizedBox(height: 16),
            WorkspaceSettingsTabs(workspace: w, selected: TaskViewModes.topics),
            const SizedBox(height: 16),
            if (topicData.hasError)
              TextButton(
                onPressed: () => ref.invalidate(workspaceTopicsProvider(w)),
                child: const Text(AppStrings.topicsTaiLaiTopic),
              ),
            LayoutBuilder(
              builder: (_, box) => box.maxWidth < 760
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [list(), const SizedBox(height: 24), form],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: box.maxWidth * .3, child: list()),
                        const SizedBox(width: 24),
                        Expanded(child: form),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }

  double _progress(Iterable<PlannerTask> tasks) => tasks.isEmpty
      ? 0
      : tasks.fold<int>(0, (n, t) => n + t.progress) / tasks.length / 100;
}
