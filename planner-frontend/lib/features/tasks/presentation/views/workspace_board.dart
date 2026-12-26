import '../../../../shared/presentation/formatters/date_time_formatter.dart';

import 'package:planner_frontend/core/constants/task_view_modes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import 'task_review_queue.dart';
import '../../../topics/presentation/topic_colors.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/core_providers.dart';
import '../../../../app/di/session_provider.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/presentation/widgets/app_button.dart';
import '../../../../shared/presentation/widgets/app_error_view.dart';
import '../../../../shared/presentation/widgets/planner_svg_icon.dart';
import '../../../topics/domain/entities/topic.dart';
import '../../../topics/presentation/view_models/topic_view_model.dart';
import '../../../workspaces/presentation/view_models/workspace_view_model.dart';
import '../../domain/entities/planner_task.dart';
import '../../domain/entities/task_status.dart';
import '../states/task_board_state.dart';
import '../view_models/task_board_view_model.dart';
import 'task_import_view.dart';
part 'schedule.dart';

class WorkspaceBoard extends ConsumerStatefulWidget {
  const WorkspaceBoard({
    super.key,
    required this.workspaceId,
    required this.mode,
    required this.onTransition,
    this.topicId,
    this.query,
    this.overdue = false,
    this.batchId,
  });
  final String workspaceId, mode;
  final String? topicId, query;
  final bool overdue;
  final String? batchId;
  final void Function(PlannerTask, TaskStatus) onTransition;
  @override
  ConsumerState<WorkspaceBoard> createState() => _Board();
}

class _Board extends ConsumerState<WorkspaceBoard> {
  String? topic, status, person, priority, label, batch;
  late final TextEditingController search;
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  late bool overdue;
  bool showFilters = false;
  final Set<String?> collapsedTopics = {};
  TaskStatus mobileStatus = TaskStatus.inProgress;
  bool get compact => MediaQuery.sizeOf(context).width < 1000;
  String get w => widget.workspaceId;
  String get mode => widget.mode;
  String get user => ref.watch(sessionProvider).session?.id ?? '';
  bool get owner =>
      ref.watch(sessionProvider).session?.ownsWorkspace(w) ?? false;
  DateTime get now => ref.read(clockProvider).serverNowUtc;
  Map<String, String> people = {}, topics = {};
  @override
  void initState() {
    super.initState();
    ref.read(taskBoardViewModelProvider(w).notifier).loadEntireWorkspace = true;
    topic = widget.topicId;
    search = TextEditingController(text: widget.query);
    overdue = widget.overdue;
    batch = widget.batchId;
  }

  void open(PlannerTask t) =>
      context.go("${AppRoutes.taskDetail(w, t.id)}?from=$mode");
  String names(PlannerTask t) =>
      t.assigneeIds.map((id) => people[id] ?? '…').join(', ');
  String topicName(PlannerTask t) =>
      topics[t.topicId] ?? AppStrings.tasksChuaCoTopic;
  String statusName(TaskStatus s) =>
      s == TaskStatus.done ? AppStrings.statusDone : s.englishLabel;
  String due(PlannerTask t) => _date(_day(t.dueAt));
  Color color(PlannerTask t) {
    final item = ref
        .read(workspaceTopicsProvider(w))
        .value
        ?.where((topic) => topic.id == t.topicId)
        .firstOrNull;
    return item == null
        ? AppColors.surface
        : (topicColors[item.color] ?? topicColors['teal']!).$2;
  }

  Widget filter(
    String title,
    String? value,
    Map<String, String> options,
    ValueChanged<String?> change,
  ) => SizedBox(
    width: MediaQuery.sizeOf(context).width < 1350 ? 116 : 136,
    height: 40,
    child: DecoratedBox(
      decoration: _border(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            isDense: true,
            isExpanded: true,
            value: options.containsKey(value) ? value : '',
            style: AppTypography.bodyS,
            icon: const PlannerSvgIcon(PlannerAssets.iconChevronDown, size: 16),
            items: [
              DropdownMenuItem(value: '', child: Text(title)),
              for (final entry in options.entries)
                DropdownMenuItem(
                  value: entry.key,
                  child: Text(entry.value, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) => setState(() => change(v == '' ? null : v)),
          ),
        ),
      ),
    ),
  );
  BoxDecoration _border([Color background = AppColors.surface]) =>
      BoxDecoration(
        color: background,
        border: Border.all(color: AppColors.warmBorder),
        borderRadius: BorderRadius.circular(8),
      );
  Future<void> topicForm([Topic? item]) async {
    final space = await ref.read(activeWorkspaceProvider(w).future);
    if (mounted) {
      await showTopicFormDialog(
        context,
        ref,
        workspaceId: w,
        expectedWorkspaceVersion: space.version,
        existing: item,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    final data = ref.watch(taskBoardViewModelProvider(w));
    final vm = ref.read(taskBoardViewModelProvider(w).notifier);
    final topicData = ref.watch(workspaceTopicsProvider(w));
    final memberData = ref.watch(workspaceMembersProvider(w));
    final topicList = topicData.value ?? [];
    final members = memberData.value ?? [];
    final uid = user, isOwner = owner;
    people = {for (final m in members) m.id: m.displayName};
    topics = {for (final t in topicList) t.id: t.title};
    if (data.loadStatus == BoardLoadStatus.error && data.failure != null) {
      return AppErrorView(
        failure: data.failure!,
        onRetry: () => vm.loadInitial(),
      );
    }
    if (data.tasks.isEmpty && data.loadStatus != BoardLoadStatus.loaded) {
      return const Center(child: CircularProgressIndicator());
    }
    final all = data.tasks;
    if (mode == TaskViewModes.importTasks && isOwner) {
      if (topicData.hasError || memberData.hasError) {
        return Center(
          child: TextButton(
            onPressed: () {
              ref.invalidate(workspaceTopicsProvider(w));
              ref.invalidate(workspaceMembersProvider(w));
            },
            child: const Text(AppStrings.tasksTaiLaiTopicVaThanhVien),
          ),
        );
      }
      if (!topicData.hasValue || !memberData.hasValue) {
        return const Center(child: CircularProgressIndicator());
      }
      return TaskImportView(
        workspaceId: w,
        tasks: all,
        members: members,
        topics: topicList,
      );
    }
    final labels = {
      for (final l
          in ref.watch(activeWorkspaceProvider(w)).value?.labels ?? <String>[])
        l: l,
      for (final t in all)
        for (final l in t.labels) l: l,
    };
    final filtered =
        all
            .where(
              (t) =>
                  (mode != TaskViewModes.mine || t.assigneeIds.contains(uid)) &&
                  (status == null || status == t.status.apiValue) &&
                  (topic == null ||
                      (topic == "__none"
                          ? t.topicId == null
                          : t.topicId == topic)) &&
                  (person == null || t.assigneeIds.contains(person)) &&
                  (priority == null || priority == t.priority) &&
                  (label == null || t.labels.contains(label)) &&
                  (batch == null || batch == t.importBatch) &&
                  (!overdue || t.isOverdueAt(now)) &&
                  ('${t.key} ${t.title} ${names(t)} ${people[t.reopenRequest?.requester] ?? ''}'
                      .toLowerCase()
                      .contains(search.text.toLowerCase().trim())),
            )
            .toList()
          ..sort(
            (a, b) => (double.tryParse(a.position) ?? 0).compareTo(
              double.tryParse(b.position) ?? 0,
            ),
          );
    final isQueue = mode == TaskViewModes.queue;
    final basic = ![
      TaskViewModes.queue,
      TaskViewModes.notifications,
      TaskViewModes.topics,
    ].contains(mode);
    final batches = {
      for (final task in all)
        if (task.importBatch != null)
          task.importBatch!: 'IMP-${task.importBatch!.substring(16)}',
    };
    void newTask() => context.go(
      AppRoutes.createTask(w, topicId: topic == "__none" ? null : topic),
    );
    return Material(
      color: isQueue ? AppColors.canvasWarm : AppColors.surface,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          compact ? 12 : 24,
          12,
          compact ? 12 : 24,
          16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (basic && compact)
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: search,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        hintText: AppStrings.tasksTimCongViec,
                        prefixIcon: PlannerSvgIcon(
                          PlannerAssets.iconSearch,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: AppStrings.tasksBoLoc,
                    onPressed: () => setState(() => showFilters = !showFilters),
                    icon: PlannerSvgIcon(
                      showFilters
                          ? PlannerAssets.iconX
                          : PlannerAssets.iconFilter,
                      size: 22,
                    ),
                  ),
                  IconButton(
                    tooltip: AppStrings.tasksTaoTask,
                    onPressed: newTask,
                    icon: const PlannerSvgIcon(
                      PlannerAssets.iconPlus,
                      size: 22,
                    ),
                  ),
                ],
              ),
            if (basic && (!compact || showFilters) && !typing)
              Flexible(
                flex: 0,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: compact
                        ? (MediaQuery.sizeOf(context).height * 0.15).clamp(
                            56,
                            160,
                          )
                        : 240,
                  ),
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width:
                              MediaQuery.sizeOf(context).width >= 1380 &&
                                  batches.isEmpty
                              ? 336
                              : 228,
                          height: 40,
                          child: TextFormField(
                            controller: search,
                            onChanged: (_) => setState(() {}),
                            style: AppTypography.bodyS,
                            decoration: InputDecoration(
                              isDense: true,
                              prefixIcon: const PlannerSvgIcon(
                                PlannerAssets.iconSearch,
                                size: 19,
                              ),
                              hintText: isQueue
                                  ? AppStrings.tasksTimTheoMaTaskNguoiGui
                                  : AppStrings.tasksTimTheoMaHoacTieuDe,
                            ),
                          ),
                        ),
                        if (!isQueue) ...[
                          filter(AppStrings.tasksMoiStatus, status, {
                            for (final s in TaskStatus.values)
                              s.apiValue: statusName(s),
                          }, (v) => status = v),
                          filter(AppStrings.tasksMoiTopic, topic, {
                            ...topics,
                            '__none': AppStrings.tasksChuaCoTopic,
                          }, (v) => topic = v),
                        ],
                        filter(
                          AppStrings.tasksMoiNguoi,
                          person,
                          people,
                          (v) => person = v,
                        ),
                        if (!isQueue) ...[
                          filter(
                            AppStrings.tasksMoiUuTien,
                            priority,
                            priorities,
                            (v) => priority = v,
                          ),
                          filter(
                            AppStrings.tasksMoiLabel,
                            label,
                            labels,
                            (v) => label = v,
                          ),
                          if (batches.isNotEmpty)
                            filter(
                              AppStrings.tasksMoiLoNhap,
                              batch,
                              batches,
                              (v) => batch = v,
                            ),
                          OutlinedButton(
                            onPressed: () => topicForm(),
                            child: const Text(AppStrings.tasksTopicMoi),
                          ),
                          AppButton(
                            label: AppStrings.tasksTaskMoi,
                            onPressed: newTask,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            if (data.actionFailure != null)
              Text(
                data.actionFailure!.message,
                style: const TextStyle(color: AppColors.danger),
              ),
            const SizedBox(height: 16),
            if (basic &&
                !typing &&
                !(compact && mode == TaskViewModes.kanban) &&
                MediaQuery.sizeOf(context).height >= 500)
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(switch (mode) {
                    TaskViewModes.mine => AppStrings.profileCongViecCuaToi,
                    TaskViewModes.gantt => AppStrings.tasksTienDoCongViec,
                    TaskViewModes.calendar => AppStrings.tasksLichCongViec,
                    _ => topics[topic] ?? AppStrings.tasksTatCaCongViec,
                  }, style: AppTypography.h3),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        AppStrings.tasksTaskTienDo(
                          filtered.length,
                          _percent(filtered),
                        ),
                        style: AppTypography.bodyS,
                      ),
                      TextButton(
                        onPressed: () => setState(() => overdue = !overdue),
                        child: Text(
                          overdue
                              ? AppStrings.tasksBoLocQuaHan
                              : AppStrings.tasksQuaHan(
                                  all.where((t) => t.isOverdueAt(now)).length,
                                ),
                          style: const TextStyle(color: AppColors.coralDark),
                        ),
                      ),
                      IconButton(
                        tooltip: AppStrings.commonReload,
                        onPressed: () => vm.loadInitial(),
                        icon: const PlannerSvgIcon(
                          PlannerAssets.iconRefreshCw,
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            if (compact &&
                !typing &&
                !showFilters &&
                ![
                  TaskViewModes.list,
                  TaskViewModes.mine,
                  TaskViewModes.calendar,
                  TaskViewModes.gantt,
                  TaskViewModes.queue,
                  TaskViewModes.importTasks,
                  TaskViewModes.topics,
                  TaskViewModes.notifications,
                ].contains(mode))
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final s in TaskStatus.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(
                            AppStrings.tasksFormatted11(
                              statusName(s),
                              filtered.where((t) => t.status == s).length,
                            ),
                          ),
                          selected: mobileStatus == s,
                          onSelected: (_) => setState(() => mobileStatus = s),
                        ),
                      ),
                  ],
                ),
              ),
            if (compact &&
                mode == TaskViewModes.kanban &&
                !typing &&
                MediaQuery.sizeOf(context).height >= 500)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        statusName(mobileStatus),
                        style: AppTypography.h3,
                      ),
                    ),
                    AppButton(
                      label: AppStrings.tasksTaskMoi,
                      onPressed: newTask,
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            Expanded(
              child: switch (mode) {
                TaskViewModes.calendar || TaskViewModes.gantt => _Schedule(
                  tasks: filtered,
                  gantt: mode == TaskViewModes.gantt,
                  now: now,
                  open: open,
                  tint: color,
                  card: card,
                  weekStartsOn:
                      ref
                          .watch(activeWorkspaceProvider(w))
                          .value
                          ?.weekStartsOn ??
                      1,
                ),
                TaskViewModes.queue => queue(filtered, isOwner, uid),
                _ when filtered.isEmpty => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        all.isEmpty
                            ? AppStrings.tasksChuaCoCongViec
                            : AppStrings.tasksKhongTimThayCongViec,
                        style: AppTypography.h3,
                      ),
                      const SizedBox(height: 16),
                      AppButton(
                        label: all.isEmpty
                            ? AppStrings.tasksTaoTaskDauTien
                            : AppStrings.tasksXoaBoLoc,
                        onPressed: all.isEmpty
                            ? newTask
                            : () => setState(() {
                                search.clear();
                                person = priority = label = topic = status =
                                    batch = null;
                                overdue = false;
                              }),
                      ),
                    ],
                  ),
                ),
                TaskViewModes.list ||
                TaskViewModes.mine when compact => ListView(
                  children: [
                    if (mode == TaskViewModes.mine)
                      _mineSummary(
                        all.where((t) => t.assigneeIds.contains(uid)).toList(),
                      ),
                    for (final t in filtered) card(t),
                  ],
                ),
                TaskViewModes.list || TaskViewModes.mine => table(filtered),
                _ when compact => ListView(
                  children: [
                    for (final t in filtered.where(
                      (t) => t.status == mobileStatus,
                    ))
                      card(t),
                    TextButton(
                      onPressed: newTask,
                      child: const Text(AppStrings.tasksThemTask),
                    ),
                  ],
                ),
                _ => Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final s in TaskStatus.values)
                      Expanded(
                        child: column(
                          s,
                          filtered.where((t) => t.status == s).toList(),
                          newTask,
                        ),
                      ),
                  ],
                ),
              },
            ),
            if (data.hasMore)
              TextButton(
                onPressed: data.isLoadingMore ? null : vm.loadMore,
                child: const Text(AppStrings.tasksXemThemCongViec),
              ),
          ],
        ),
      ),
    );
  }

  int _percent(List<PlannerTask> tasks) => tasks.isEmpty
      ? 0
      : (tasks.fold<int>(0, (a, b) => a + b.progress) / tasks.length).round();
  Widget column(
    TaskStatus s,
    List<PlannerTask> items,
    VoidCallback create,
  ) => DragTarget<PlannerTask>(
    onAcceptWithDetails: (d) => widget.onTransition(d.data, s),
    builder: (context, candidates, rejected) => Container(
      margin: const EdgeInsets.symmetric(horizontal: 6),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: candidates.isNotEmpty
            ? AppColors.tealSoft
            : AppColors.canvasWarm,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    statusName(s),
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelM,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: switch (s) {
                      TaskStatus.todo => AppColors.canvasWarm,
                      TaskStatus.inProgress => AppColors.tealBadgeBg,
                      TaskStatus.inReview => AppColors.butterBannerBg,
                      TaskStatus.done => AppColors.successSoft,
                    },
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text('${items.length}', style: AppTypography.labelS),
                ),
                const Spacer(),
                IconButton(
                  tooltip: AppStrings.tasksLocTheoTrangThai,
                  onPressed: () => setState(
                    () => status = status == s.apiValue ? null : s.apiValue,
                  ),
                  icon: const PlannerSvgIcon(
                    PlannerAssets.iconMoreHorizontal,
                    size: 18,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: items.length + 1,
              itemBuilder: (context, i) {
                if (i == items.length) {
                  return TextButton(
                    onPressed: create,
                    child: const Text(AppStrings.tasksThemTask),
                  );
                }
                final t = items[i];
                return DragTarget<PlannerTask>(
                  onWillAcceptWithDetails: (detail) =>
                      detail.data.id != t.id &&
                      detail.data.status == t.status &&
                      detail.data.status.isEditableByPolicy,
                  onAcceptWithDetails: (detail) => ref
                      .read(taskBoardViewModelProvider(w).notifier)
                      .moveTask(
                        task: detail.data,
                        topicId: t.topicId,
                        standalone: t.topicId == null,
                        beforeId: t.id,
                      ),
                  builder: (_, candidates, _) => Draggable<PlannerTask>(
                    data: t,
                    feedback: Material(
                      child: SizedBox(width: 270, child: card(t)),
                    ),
                    childWhenDragging: Opacity(opacity: 0.4, child: card(t)),
                    child: card(t),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
  Widget card(PlannerTask t) => Container(
    constraints: const BoxConstraints(minHeight: 178),
    margin: const EdgeInsets.only(bottom: 10),
    decoration: _border(color(t)),
    child: InkWell(
      onTap: () => open(t),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: 12,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    t.key,
                    style: AppTypography.labelS,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  priorities[t.priority] ?? '',
                  style: AppTypography.labelS.copyWith(
                    color: t.priority == 'urgent'
                        ? AppColors.coralDark
                        : AppColors.tealDeep,
                  ),
                ),
              ],
            ),
            Text(
              t.title,
              style: AppTypography.labelM,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              [topicName(t), ...t.labels].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelS,
            ),
            LinearProgressIndicator(
              value: t.progress / 100,
              color: AppColors.tealPrimary,
              backgroundColor: AppColors.tealBadgeBg,
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${t.isOverdueAt(now) ? AppStrings.tasksQuaHan2 : ""}${due(t)}',
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelS.copyWith(
                      color: t.isOverdueAt(now)
                          ? AppColors.coralDark
                          : AppColors.slateBody,
                    ),
                  ),
                ),
                Tooltip(
                  message: names(t),
                  child: Text(
                    names(t)
                        .split(' ')
                        .where((e) => e.isNotEmpty)
                        .take(2)
                        .map((e) => e[0])
                        .join(),
                    style: AppTypography.labelS,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  Widget _mineSummary(List<PlannerTask> tasks) => LayoutBuilder(
    builder: (_, box) => Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final entry in {
          AppStrings.graphDangLam: tasks
              .where((t) => t.status == TaskStatus.inProgress)
              .length,
          AppStrings.tasksChoReview2: tasks
              .where((t) => t.status == TaskStatus.inReview)
              .length,
          AppStrings.graphQuaHan: tasks.where((t) => t.isOverdueAt(now)).length,
          AppStrings.tasksSapToi: tasks
              .where((t) => t.status == TaskStatus.todo && !t.isOverdueAt(now))
              .length,
        }.entries)
          Container(
            width: (box.maxWidth - 12) / 2,
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: _border(AppColors.canvasWarm),
            child: Text(
              AppStrings.formatSeparatedPair(entry.value, entry.key),
              style: AppTypography.labelM,
            ),
          ),
      ],
    ),
  );
  Widget table(List<PlannerTask> tasks) {
    Widget row(List<String> cells) => SizedBox(
      height: 48,
      child: Row(
        children: [
          for (final (i, c) in cells.indexed)
            Expanded(
              flex: [7, 25, 12, 11, 10, 11, 11, 8, 12][i],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Tooltip(
                  message: c,
                  child: Text(
                    c,
                    style: AppTypography.bodyS,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    return ListView(
      children: [
        if (mode == TaskViewModes.mine)
          Row(
            children: [
              for (final entry in {
                AppStrings.graphDangLam: tasks.where(
                  (t) => t.status == TaskStatus.inProgress,
                ),
                AppStrings.tasksChoReview2: tasks.where(
                  (t) => t.status == TaskStatus.inReview,
                ),
                AppStrings.graphQuaHan: tasks.where((t) => t.isOverdueAt(now)),
                AppStrings.tasksSapToi: tasks.where(
                  (t) => t.status == TaskStatus.todo && !t.isOverdueAt(now),
                ),
              }.entries)
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    margin: const EdgeInsets.only(right: 12, bottom: 16),
                    color: AppColors.canvasWarm,
                    child: Text(
                      '${entry.value.length}   ${entry.key}',
                      style: AppTypography.labelM,
                    ),
                  ),
                ),
            ],
          ),
        DecoratedBox(
          decoration: _border(AppColors.canvasWarm),
          child: Column(
            children: [
              row([
                AppStrings.tasksMa,
                AppStrings.tasksTieuDe2,
                AppStrings.fieldTopic,
                AppStrings.fieldStatus,
                AppStrings.tasksUuTien,
                AppStrings.tasksNguoiLam,
                AppStrings.fieldLabel,
                AppStrings.graphTienDo,
                AppStrings.fieldDeadline,
              ]),
              for (final group in tasks.map((t) => t.topicId).toSet()) ...[
                InkWell(
                  onTap: () => setState(() {
                    if (!collapsedTopics.add(group)) {
                      collapsedTopics.remove(group);
                    }
                  }),
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    color: AppColors.surface,
                    child: Row(
                      children: [
                        PlannerSvgIcon(
                          collapsedTopics.contains(group)
                              ? PlannerAssets.iconChevronRight
                              : PlannerAssets.iconChevronDown,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            topics[group] ?? AppStrings.tasksChuaCoTopic,
                            style: AppTypography.labelM,
                          ),
                        ),
                        Text(
                          AppStrings.tasksTask(
                            tasks.where((t) => t.topicId == group).length,
                            _percent(
                              tasks.where((t) => t.topicId == group).toList(),
                            ),
                          ),
                          style: AppTypography.bodyS,
                        ),
                      ],
                    ),
                  ),
                ),
                if (!collapsedTopics.contains(group))
                  for (final t in tasks.where((t) => t.topicId == group))
                    ColoredBox(
                      color: color(t),
                      child: InkWell(
                        onTap: () => open(t),
                        child: row([
                          t.key,
                          t.title,
                          topicName(t),
                          statusName(t.status),
                          priorities[t.priority] ?? '',
                          names(t),
                          t.labels.join(' · '),
                          '${t.progress}%',
                          due(t),
                        ]),
                      ),
                    ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget queue(List<PlannerTask> tasks, bool owner, String uid) =>
      TaskReviewQueue(
        workspace: w,
        tasks: tasks,
        owner: owner,
        user: uid,
        names: names,
        tint: color,
      );
}
