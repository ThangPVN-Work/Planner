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
import '../../domain/task_label_parser.dart';
import '../../domain/entities/task_status.dart';
import '../states/task_board_state.dart';
import '../view_models/task_board_view_model.dart';
import 'task_import_view.dart';
import 'create_task_view.dart';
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
  String _sortBy = 'manual';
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
  late DateTime scheduleAnchor = _day(now);
  ScheduleScale scheduleScale = ScheduleScale.month;
  DateTimeRange? ganttRange;
  bool get compact => MediaQuery.sizeOf(context).width < 1000;
  String get w => widget.workspaceId;
  String get mode => widget.mode;
  String get user => ref.watch(sessionProvider).session?.id ?? '';
  bool get owner =>
      ref.watch(sessionProvider).session?.ownsWorkspace(w) ?? false;
  DateTime get now => ref.read(clockProvider).serverNowUtc;
  Map<String, String> people = {}, topics = {}, topicColorKeys = {};
  @override
  void initState() {
    super.initState();
    ref.read(taskBoardViewModelProvider(w).notifier).loadEntireWorkspace =
        false;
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
    final key = topicColorKeys[t.topicId];
    return key == null
        ? AppColors.surface
        : (topicColors[key] ?? topicColors['teal']!).$2;
  }

  Widget filter(
    String title,
    String? value,
    Map<String, String> options,
    ValueChanged<String?> change, {
    bool allowClear = true,
  }) {
    final activeKey = options.containsKey(value) ? value : null;
    final active = allowClear && activeKey != null;
    final displayLabel = activeKey != null ? options[activeKey]! : title;
    final width = MediaQuery.sizeOf(context).width < 1350 ? 124.0 : 144.0;
    return PopupMenuButton<String>(
      tooltip: title,
      offset: const Offset(0, 44),
      constraints: const BoxConstraints(minWidth: 180, maxWidth: 280),
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 10,
      shadowColor: const Color(0x2B0F172A),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.warmBorder),
      ),
      onSelected: (v) => setState(() => change(v == '' ? null : v)),
      itemBuilder: (_) => [
        if (allowClear)
          _filterMenuItem(value: '', label: title, selected: activeKey == null),
        for (final entry in options.entries)
          _filterMenuItem(
            value: entry.key,
            label: entry.value,
            selected: activeKey == entry.key,
          ),
      ],
      child: Container(
        width: width,
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          color: active
              ? AppColors.tealBadgeBg.withValues(alpha: 0.65)
              : AppColors.surface,
          border: Border.all(
            color: active ? AppColors.tealPrimary : AppColors.warmBorder,
            width: active ? 1.2 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                displayLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyS.copyWith(
                  color: active ? AppColors.tealDeep : AppColors.slateCharcoal,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            const SizedBox(width: 4),
            PlannerSvgIcon(
              PlannerAssets.iconChevronDown,
              size: 15,
              color: active ? AppColors.tealDeep : AppColors.slateSecondary,
            ),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<String> _filterMenuItem({
    required String value,
    required String label,
    required bool selected,
  }) => PopupMenuItem<String>(
    value: value,
    height: 38,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: selected ? AppColors.tealBadgeBg : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodyS.copyWith(
                color: selected ? AppColors.tealDeep : AppColors.slateCharcoal,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          if (selected) ...[
            const SizedBox(width: 8),
            const Icon(Icons.check, size: 15, color: AppColors.tealDeep),
          ],
        ],
      ),
    ),
  );

  int _priorityRank(String p) => switch (p) {
    'urgent' => 4,
    'high' => 3,
    'medium' => 2,
    _ => 1,
  };

  int _compareTasks(PlannerTask a, PlannerTask b) {
    switch (_sortBy) {
      case 'due_asc':
        final cmp = a.dueAt.compareTo(b.dueAt);
        if (cmp != 0) return cmp;
      case 'due_desc':
        final cmp = b.dueAt.compareTo(a.dueAt);
        if (cmp != 0) return cmp;
      case 'priority_desc':
        final cmp = _priorityRank(b.priority)
            .compareTo(_priorityRank(a.priority));
        if (cmp != 0) return cmp;
      case 'progress_desc':
        final cmp = b.progress.compareTo(a.progress);
        if (cmp != 0) return cmp;
      case 'key_asc':
        final cmp = a.key.compareTo(b.key);
        if (cmp != 0) return cmp;
      default:
        break;
    }
    final pa = double.tryParse(a.position) ?? 0;
    final pb = double.tryParse(b.position) ?? 0;
    final posCmp = pa.compareTo(pb);
    if (posCmp != 0) return posCmp;
    return a.id.compareTo(b.id);
  }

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
    topicColorKeys = {for (final t in topicList) t.id: t.color};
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
          ..sort(_compareTasks);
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
    final isScheduleMode =
        mode == TaskViewModes.calendar || mode == TaskViewModes.gantt;
    final scheduleFirst = _scheduleFirst(
      scheduleAnchor,
      scheduleScale,
      ref.watch(activeWorkspaceProvider(w)).value?.weekStartsOn ?? 1,
    );
    final scheduleDays = (mode == TaskViewModes.gantt && ganttRange != null)
        ? _rangeDays(ganttRange!)
        : _scheduleDays(
            scheduleFirst,
            scheduleScale,
            mode == TaskViewModes.gantt,
            ref.watch(activeWorkspaceProvider(w)).value?.weekStartsOn ?? 1,
          );
    final scheduleTitle = (mode == TaskViewModes.gantt && ganttRange != null)
        ? AppStrings.tasksFormatted2(
            _date(_day(ganttRange!.start)),
            _date(_day(ganttRange!.end)),
          )
        : _scheduleTitle(scheduleFirst, scheduleDays, scheduleScale);
    Future<void> pickGanttRange() async {
      final messenger = ScaffoldMessenger.of(context);
      final current =
          ganttRange ??
          DateTimeRange(start: scheduleDays.first, end: scheduleDays.last);
      final picked = await showDateRangePicker(
        context: context,
        initialDateRange: current,
        firstDate: DateTime(2020),
        lastDate: DateTime(2035),
      );
      if (picked == null || !mounted) return;
      final diffDays =
          _day(picked.end).difference(_day(picked.start)).inDays + 1;
      if (diffDays > 31) {
        messenger.showSnackBar(
          const SnackBar(content: Text(AppStrings.ganttToiDa31Ngay)),
        );
        return;
      }
      setState(() => ganttRange = picked);
    }

    void shiftSchedule(int delta) => setState(() {
      scheduleAnchor = switch (scheduleScale) {
        ScheduleScale.day => scheduleAnchor.add(Duration(days: delta)),
        ScheduleScale.week => scheduleAnchor.add(Duration(days: 7 * delta)),
        ScheduleScale.month => DateTime.utc(
          scheduleAnchor.year,
          scheduleAnchor.month + delta,
        ),
      };
    });
    void newTask() => showCreateTaskDialog(
      context,
      workspaceId: w,
      initialTopicId: topic == "__none" ? null : topic,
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
                          filter(
                            AppStrings.tasksSapXep,
                            _sortBy,
                            const {
                              'manual': AppStrings.tasksSapXepThuCong,
                              'due_asc': AppStrings.tasksSapXepDeadlineGanNhat,
                              'due_desc': AppStrings.tasksSapXepDeadlineXaNhat,
                              'priority_desc': AppStrings.tasksSapXepUuTienCao,
                              'progress_desc': AppStrings.tasksSapXepTienDoCao,
                              'key_asc': AppStrings.tasksSapXepMaTask,
                            },
                            (v) => _sortBy = v ?? 'manual',
                            allowClear: false,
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
            const SizedBox(height: 12),
            if (basic &&
                !typing &&
                !(compact && mode == TaskViewModes.kanban) &&
                MediaQuery.sizeOf(context).height >= 500)
              Wrap(
                alignment: isScheduleMode
                    ? WrapAlignment.spaceBetween
                    : WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  if (isScheduleMode)
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        Text(scheduleTitle, style: AppTypography.labelM),
                        for (final item in [
                          if (mode == TaskViewModes.gantt) ...[
                            (ScheduleScale.month, AppStrings.tasksNgay),
                            (ScheduleScale.week, AppStrings.tasksTuan),
                          ] else ...[
                            (ScheduleScale.day, AppStrings.tasksNgay),
                            (ScheduleScale.week, AppStrings.tasksTuan),
                            (ScheduleScale.month, AppStrings.tasksThang2),
                          ],
                        ])
                          ChoiceChip(
                            label: Text(item.$2),
                            selected:
                                (mode != TaskViewModes.gantt ||
                                    ganttRange == null) &&
                                scheduleScale == item.$1,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) => setState(() {
                              ganttRange = null;
                              scheduleScale = item.$1;
                            }),
                          ),
                        if (mode == TaskViewModes.gantt)
                          ChoiceChip(
                            label: const Text(AppStrings.ganttKhoangNgay),
                            selected: ganttRange != null,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) => pickGanttRange(),
                          )
                        else
                          OutlinedButton(
                            onPressed: () =>
                                setState(() => scheduleAnchor = _day(now)),
                            child: const Text(AppStrings.tasksHomNay),
                          ),
                        IconButton(
                          onPressed: () => shiftSchedule(-1),
                          visualDensity: VisualDensity.compact,
                          icon: const PlannerSvgIcon(
                            PlannerAssets.iconChevronLeft,
                            size: 18,
                          ),
                        ),
                        IconButton(
                          onPressed: () => shiftSchedule(1),
                          visualDensity: VisualDensity.compact,
                          icon: const PlannerSvgIcon(
                            PlannerAssets.iconChevronRight,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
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
                  anchor: scheduleAnchor,
                  scale: scheduleScale,
                  customDays: mode == TaskViewModes.gantt && ganttRange != null
                      ? scheduleDays
                      : null,
                  hideDesktopToolbar: !compact,
                  onAnchorChanged: (d) => setState(() => scheduleAnchor = d),
                  onScaleChanged: (s) => setState(() {
                    ganttRange = null;
                    scheduleScale = s;
                  }),
                  weekStartsOn:
                      ref
                          .watch(activeWorkspaceProvider(w))
                          .value
                          ?.weekStartsOn ??
                      1,
                ),
                TaskViewModes.queue => queue(filtered, isOwner, uid),
                (TaskViewModes.list || TaskViewModes.mine)
                    when filtered.isEmpty =>
                  Center(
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
    onWillAcceptWithDetails: (d) => d.data.status != s,
    onAcceptWithDetails: (d) => widget.onTransition(d.data, s),
    builder: (context, candidates, rejected) {
      final isCrossHover = candidates.isNotEmpty;
      return AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.symmetric(horizontal: 5),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: isCrossHover
              ? AppColors.tealSoft
              : switch (s) {
                  TaskStatus.todo => const Color(0xFFF4F2ED),
                  TaskStatus.inProgress => const Color(0xFFEDF6F6),
                  TaskStatus.inReview => const Color(0xFFFDF8E6),
                  TaskStatus.done => const Color(0xFFEDF6EF),
                },
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isCrossHover
                ? AppColors.tealPrimary
                : AppColors.warmDivider.withValues(alpha: 0.7),
            width: isCrossHover ? 1.8 : 1,
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = constraints.maxWidth.clamp(200.0, 360.0);
            return Column(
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
                        child: Text(
                          '${items.length}',
                          style: AppTypography.labelS,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: AppStrings.tasksLocTheoTrangThai,
                        onPressed: () => setState(
                          () =>
                              status = status == s.apiValue ? null : s.apiValue,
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
                        return DragTarget<PlannerTask>(
                          onWillAcceptWithDetails: (detail) =>
                              items.isNotEmpty &&
                              detail.data.id != items.last.id &&
                              detail.data.status == s &&
                              detail.data.status.isEditableByPolicy,
                          onAcceptWithDetails: (detail) {
                            if (_sortBy != 'manual') {
                              setState(() => _sortBy = 'manual');
                            }
                            ref
                                .read(taskBoardViewModelProvider(w).notifier)
                                .moveTask(
                                  task: detail.data,
                                  topicId: detail.data.topicId,
                                  standalone: detail.data.topicId == null,
                                  afterId: items.last.id,
                                );
                          },
                          builder: (_, bottomCandidates, _) => Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 140),
                                curve: Curves.easeOutCubic,
                                height: bottomCandidates.isNotEmpty ? 4 : 0,
                                margin: EdgeInsets.only(
                                  bottom: bottomCandidates.isNotEmpty ? 8 : 0,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.tealPrimary,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              TextButton(
                                onPressed: create,
                                child: const Text(AppStrings.tasksThemTask),
                              ),
                            ],
                          ),
                        );
                      }
                      final t = items[i];
                      return DragTarget<PlannerTask>(
                        onWillAcceptWithDetails: (detail) =>
                            detail.data.id != t.id &&
                            detail.data.status == t.status &&
                            detail.data.status.isEditableByPolicy,
                        onAcceptWithDetails: (detail) {
                          if (_sortBy != 'manual') {
                            setState(() => _sortBy = 'manual');
                          }
                          ref
                              .read(taskBoardViewModelProvider(w).notifier)
                              .moveTask(
                                task: detail.data,
                                topicId: detail.data.topicId,
                                standalone: detail.data.topicId == null,
                                beforeId: t.id,
                              );
                        },
                        builder: (_, cardCandidates, _) {
                          final hovering = cardCandidates.isNotEmpty;
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 140),
                                curve: Curves.easeOutCubic,
                                height: hovering ? 4 : 0,
                                margin: EdgeInsets.only(
                                  bottom: hovering ? 8 : 0,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.tealPrimary,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              Draggable<PlannerTask>(
                                data: t,
                                feedback: Transform.rotate(
                                  angle: -0.015,
                                  child: Material(
                                    elevation: 14,
                                    shadowColor: const Color(0x330F172A),
                                    borderRadius: BorderRadius.circular(10),
                                    color: Colors.transparent,
                                    child: SizedBox(
                                      width: cardWidth,
                                      child: card(t),
                                    ),
                                  ),
                                ),
                                childWhenDragging: Opacity(
                                  opacity: 0.28,
                                  child: card(t),
                                ),
                                child: card(t),
                              ),
                            ],
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      );
    },
  );
  Widget card(PlannerTask t) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    decoration: _border(color(t)),
    child: InkWell(
      onTap: () => open(t),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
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
              [
                topicName(t),
                for (final label in t.labels) formatTaskHashtags([label]),
              ].where((s) => s.isNotEmpty).join(' · '),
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
                        if (group != '__none') ...[
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color:
                                  (topicColors[topicColorKeys[group]] ??
                                          topicColors['teal']!)
                                      .$3,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: Text(
                            topics[group] ?? AppStrings.tasksChuaCoTopic,
                            style: AppTypography.labelM,
                          ),
                        ),
                        if (group != '__none')
                          IconButton(
                            tooltip: AppStrings.tasksDoiTenTopic,
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              final item =
                                  (ref.read(workspaceTopicsProvider(w)).value ??
                                          const <Topic>[])
                                      .where((t) => t.id == group)
                                      .firstOrNull;
                              if (item != null) topicForm(item);
                            },
                            icon: const PlannerSvgIcon(
                              PlannerAssets.iconEdit3,
                              size: 15,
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
                          formatTaskHashtags(t.labels),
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

  Widget queue(List<PlannerTask> tasks, bool owner, String uid) {
    final activeSpace = ref.watch(activeWorkspaceProvider(w)).value;
    final canReview =
        owner || (activeSpace?.reviewerIds.contains(uid) ?? false);
    return TaskReviewQueue(
      workspace: w,
      tasks: tasks,
      owner: canReview,
      canManageReviewers: owner,
      user: uid,
      names: names,
      tint: color,
    );
  }
}
