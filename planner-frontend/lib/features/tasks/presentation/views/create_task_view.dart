import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../../shared/presentation/widgets/planner_page.dart';
import '../../domain/entities/planner_task.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/core_providers.dart';
import '../../../../app/di/session_provider.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../features/topics/presentation/view_models/topic_view_model.dart';
import '../../../../features/workspaces/domain/entities/workspace_member.dart';
import '../../../../features/workspaces/presentation/view_models/workspace_view_model.dart';
import '../../../../shared/domain/models/disnote_document.dart';
import '../../../../shared/presentation/formatters/date_time_formatter.dart';
import '../../../../shared/presentation/widgets/app_button.dart';
import '../../../../shared/presentation/widgets/planner_svg_icon.dart';
import '../../domain/repositories/task_repository.dart';
import '../../domain/task_label_parser.dart';
import '../view_models/task_board_view_model.dart';
import '../widgets/assignee_picker.dart';
import '../widgets/disnote_editor_panel.dart';

Future<PlannerTask?> showCreateTaskDialog(
  BuildContext context, {
  required String workspaceId,
  String? initialTopicId,
}) {
  return showGeneralDialog<PlannerTask?>(
    context: context,
    barrierDismissible: true,
    barrierLabel: AppStrings.commonClose,
    barrierColor: AppColors.slateCharcoal.withValues(alpha: 0.45),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (dialogContext, _, _) {
      final phone = MediaQuery.sizeOf(dialogContext).width < 640;
      return SafeArea(
        child: AnimatedPadding(
          duration: const Duration(milliseconds: 160),
          padding: EdgeInsets.fromLTRB(
            phone ? 10 : 24,
            phone ? 10 : 24,
            phone ? 10 : 24,
            (phone ? 10 : 24) + MediaQuery.viewInsetsOf(dialogContext).bottom,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 1120,
                maxHeight: MediaQuery.sizeOf(dialogContext).height * 0.9,
              ),
              child: Material(
                color: AppColors.surface,
                elevation: 16,
                borderRadius: BorderRadius.circular(18),
                clipBehavior: Clip.antiAlias,
                child: CreateTaskView(
                  workspaceId: workspaceId,
                  initialTopicId: initialTopicId,
                  isDialog: true,
                ),
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class CreateTaskView extends ConsumerStatefulWidget {
  const CreateTaskView({
    super.key,
    required this.workspaceId,
    this.initialTopicId,
    this.isDialog = false,
  });

  final String workspaceId;
  final String? initialTopicId;
  final bool isDialog;

  @override
  ConsumerState<CreateTaskView> createState() => _CreateTaskViewState();
}

class _CreateTaskViewState extends ConsumerState<CreateTaskView> {
  final _titleCtrl = TextEditingController();
  final _labelsCtrl = TextEditingController();
  final _editorCtrl = DisNoteEditorController();
  String? _selectedTopicId;
  final Set<String> _selectedAssigneeIds = {};
  final Set<String> _mentionedUserIds = {};
  late DateTime _dueAt;
  DateTime _startAt = DateTime.now();
  String _priority = 'low';
  bool _started = false;
  bool _submitting = false;
  Failure? _failure;

  @override
  void initState() {
    super.initState();
    _selectedTopicId = widget.initialTopicId;
    _dueAt = DateTime.now().add(const Duration(days: 3));
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _labelsCtrl.dispose();
    _editorCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final now = ref
        .read(clockProvider)
        .serverNowUtc
        .add(const Duration(hours: 7));
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueAt.toUtc().add(const Duration(hours: 7)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 3, now.month, now.day),
    );
    if (picked != null && mounted) {
      setState(
        () => _dueAt = DateTime.utc(
          picked.year,
          picked.month,
          picked.day,
          16,
          59,
          59,
        ),
      );
    }
  }

  Future<void> _submit(List<WorkspaceMember> members) async {
    if (_submitting) return;
    final title = _titleCtrl.text.trim();
    if (title.isEmpty || title.length > 200) {
      setState(() {
        _failure = const Failure(
          FailureCodes.validationFailed,
          AppStrings.tasksTieuDeCongViecPhaiTu1,
        );
      });
      return;
    }

    final serverNow = ref.read(clockProvider).serverNowUtc;
    if (_startAt.isAfter(_dueAt)) {
      setState(
        () => _failure = const Failure(
          FailureCodes.validationFailed,
          AppStrings.tasksNgayBatDauPhaiTruocDeadline,
        ),
      );
      return;
    }
    if (!_dueAt.toUtc().isAfter(serverNow)) {
      setState(() {
        _failure = const Failure(
          FailureCodes.validationFailed,
          AppStrings.tasksDeadlineKhongTheTruocThoiDiemHien,
        );
      });
      return;
    }

    final membersById = {for (final m in members) m.id: m};
    final mentions = _mentionedUserIds
        .where(membersById.containsKey)
        .map(
          (uid) => DisNoteMentionRef(
            userId: uid,
            label: membersById[uid]!.displayName,
          ),
        )
        .toList(growable: false);

    final doc = _editorCtrl.buildDocument(
      mentions: mentions,
      timestampUtc: serverNow,
    );

    setState(() {
      _submitting = true;
      _failure = null;
    });

    final parsedLabels = parseTaskLabels(_labelsCtrl.text);
    if (parsedLabels.length > kMaxTaskLabels) {
      setState(() {
        _failure = Failure(
          FailureCodes.validationFailed,
          AppStrings.tasksLabelQuaGioiHan(kMaxTaskLabels),
        );
      });
      return;
    }
    if (parsedLabels.any((l) => l.length > kMaxTaskLabelLength)) {
      setState(() {
        _failure = Failure(
          FailureCodes.validationFailed,
          AppStrings.tasksLabelQuaDai(kMaxTaskLabelLength),
        );
      });
      return;
    }

    final result = await ref
        .read(taskBoardViewModelProvider(widget.workspaceId).notifier)
        .createTask(
          CreateTaskCommand(
            workspaceId: widget.workspaceId,
            title: title,
            description: doc,
            dueAt: _dueAt.toUtc(),
            startAt: _startAt,
            priority: _priority,
            labels: parsedLabels,
            initialProgress: _started ? 0 : null,
            assigneeIds: _selectedAssigneeIds.toList(growable: false),
            topicId: _selectedTopicId,
          ),
        );

    if (!mounted) return;
    switch (result) {
      case Success(:final value):
        var finalTask = value;
        final staged = _editorCtrl.stagedImages;
        if (staged.isNotEmpty) {
          final boardVm = ref.read(
            taskBoardViewModelProvider(widget.workspaceId).notifier,
          );
          final uploadedMap = <String, String>{};
          for (final item in staged) {
            final upResult = await boardVm.uploadTaskAsset(
              taskId: value.id,
              fileName: item.file.fileName,
              mimeType: item.file.mimeType,
              bytes: item.file.bytes,
            );
            if (upResult case Success(:final value)) {
              uploadedMap[item.blockId] = value;
            }
          }
          if (uploadedMap.isNotEmpty) {
            final updatedDoc = _editorCtrl.buildDocument(
              mentions: mentions,
              uploadedAssetIdsByBlockId: uploadedMap,
              timestampUtc: serverNow,
            );
            final patchResult = await ref
                .read(taskBoardViewModelProvider(widget.workspaceId).notifier)
                .editTask(
                  EditTaskCommand(
                    workspaceId: widget.workspaceId,
                    taskId: value.id,
                    expectedVersion: value.version,
                    description: updatedDoc,
                  ),
                );
            if (patchResult case Success(:final value)) {
              finalTask = value;
            }
          }
        }
        if (!mounted) return;
        if (widget.isDialog) {
          Navigator.of(context).pop(finalTask);
        } else {
          context.go(AppRoutes.taskDetail(widget.workspaceId, finalTask.id));
        }
      case Failed(:final failure):
        setState(() {
          _submitting = false;
          _failure = failure;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final topics =
        ref.watch(workspaceTopicsProvider(widget.workspaceId)).value ?? [];
    final members =
        ref.watch(workspaceMembersProvider(widget.workspaceId)).value ??
        const <WorkspaceMember>[];
    final labels =
        ref.watch(activeWorkspaceProvider(widget.workspaceId)).value?.labels ??
        [];
    void close() {
      if (widget.isDialog) {
        Navigator.of(context).pop();
      } else {
        context.go(AppRoutes.workspaceTasks(widget.workspaceId));
      }
    }

    Future<void> assignees() async {
      var selected = {..._selectedAssigneeIds};
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (_, setDialog) => AlertDialog(
            title: const Text(AppStrings.tasksNguoiThucHien),
            content: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: AssigneePicker(
                  members: members,
                  selectedIds: selected,
                  onChanged: (value) => setDialog(() => selected = value),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(AppStrings.commonCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text(AppStrings.tasksChon),
              ),
            ],
          ),
        ),
      );
      if (ok == true && mounted) {
        setState(() {
          _selectedAssigneeIds
            ..clear()
            ..addAll(selected);
        });
      }
    }

    Widget field(String label, Widget child) => plannerField(label, child);
    Widget pair(Widget a, Widget b, {bool stackOnPhone = false}) =>
        LayoutBuilder(
          builder: (_, box) =>
              box.maxWidth < 340 || (stackOnPhone && box.maxWidth < 600)
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [a, b],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: a),
                    const SizedBox(width: 16),
                    Expanded(child: b),
                  ],
                ),
        );
    const createTopicSentinel = '__create_topic__';
    Future<void> createTopicInline() async {
      final space = await ref.read(
        activeWorkspaceProvider(widget.workspaceId).future,
      );
      if (!context.mounted) return;
      final created = await showTopicFormDialog(
        context,
        ref,
        workspaceId: widget.workspaceId,
        expectedWorkspaceVersion: space.version,
      );
      if (created != null && mounted) {
        setState(() => _selectedTopicId = created.id);
      }
    }

    final phone = MediaQuery.sizeOf(context).width < 600;
    final header = Padding(
      padding: EdgeInsets.fromLTRB(
        phone ? 16 : 24,
        phone ? 16 : 20,
        phone ? 12 : 20,
        14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(AppStrings.appTaoTaskMoi, style: AppTypography.h2),
              ),
              IconButton(
                tooltip: AppStrings.commonClose,
                onPressed: close,
                icon: const PlannerSvgIcon(PlannerAssets.iconX, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            AppStrings.tasksThongTinRoRangGiupCaNhom,
            style: AppTypography.bodyS,
          ),
        ],
      ),
    );
    final leftFields = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.isDialog && !phone) ...[
          Row(
            children: [
              Expanded(
                child: Text(AppStrings.appTaoTaskMoi, style: AppTypography.h2),
              ),
              IconButton(
                tooltip: AppStrings.commonClose,
                onPressed: close,
                icon: const PlannerSvgIcon(PlannerAssets.iconX, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            AppStrings.tasksThongTinRoRangGiupCaNhom,
            style: AppTypography.bodyS,
          ),
          const SizedBox(height: 24),
        ],
        field(
          AppStrings.tasksTieuDe,
          TextField(
            controller: _titleCtrl,
            maxLength: 200,
            decoration: const InputDecoration(
              hintText: AppStrings.tasksNhapTieuDeCongViec,
              counterText: '',
            ),
          ),
        ),
        pair(
          field(
            AppStrings.fieldTopic,
            DropdownButtonFormField<String?>(
              initialValue: _selectedTopicId,
              isExpanded: true,
              dropdownColor: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              elevation: 4,
              menuMaxHeight: 280,
              icon: const PlannerSvgIcon(
                PlannerAssets.iconChevronDown,
                size: 16,
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text(AppStrings.tasksChuaCoTopic),
                ),
                for (final topic in topics)
                  DropdownMenuItem(
                    value: topic.id,
                    child: Text(topic.title, overflow: TextOverflow.ellipsis),
                  ),
                DropdownMenuItem<String?>(
                  value: createTopicSentinel,
                  child: Row(
                    children: [
                      const PlannerSvgIcon(
                        PlannerAssets.iconPlus,
                        size: 15,
                        color: AppColors.tealDeep,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        AppStrings.tasksTopicMoi,
                        style: AppTypography.labelM.copyWith(
                          color: AppColors.tealDeep,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              onChanged: (v) {
                if (v == createTopicSentinel) {
                  setState(() => _selectedTopicId = _selectedTopicId);
                  createTopicInline();
                  return;
                }
                setState(() => _selectedTopicId = v);
              },
            ),
          ),
          field(
            AppStrings.tasksNguoiThucHien,
            OutlinedButton(
              onPressed: assignees,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _selectedAssigneeIds.isEmpty
                        ? AppStrings.tasksChonThanhVien
                        : members
                              .where((m) => _selectedAssigneeIds.contains(m.id))
                              .map((m) => m.displayName)
                              .join(', '),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ),
          stackOnPhone: true,
        ),
        pair(
          field(
            AppStrings.fieldStatus,
            DropdownButtonFormField<bool>(
              initialValue: _started,
              isExpanded: true,
              dropdownColor: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              elevation: 4,
              menuMaxHeight: 240,
              icon: const PlannerSvgIcon(
                PlannerAssets.iconChevronDown,
                size: 16,
              ),
              items: const [
                DropdownMenuItem(
                  value: false,
                  child: Text(AppStrings.statusTodo),
                ),
                DropdownMenuItem(
                  value: true,
                  child: Text(AppStrings.statusInProgress),
                ),
              ],
              onChanged: (v) => setState(() => _started = v!),
            ),
          ),
          field(
            AppStrings.tasksUuTien,
            DropdownButtonFormField<String>(
              initialValue: _priority,
              isExpanded: true,
              dropdownColor: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              elevation: 4,
              menuMaxHeight: 240,
              icon: const PlannerSvgIcon(
                PlannerAssets.iconChevronDown,
                size: 16,
              ),
              items: [
                for (final value in priorities.entries)
                  DropdownMenuItem(value: value.key, child: Text(value.value)),
              ],
              onChanged: (v) => setState(() => _priority = v!),
            ),
          ),
        ),
        pair(
          field(
            AppStrings.tasksNgayBatDau,
            OutlinedButton(
              onPressed: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _startAt.toUtc().add(const Duration(hours: 7)),
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now().add(const Duration(days: 1095)),
                );
                if (date != null && mounted) {
                  setState(
                    () => _startAt = DateTime.utc(
                      date.year,
                      date.month,
                      date.day,
                    ).subtract(const Duration(hours: 7)),
                  );
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(DateTimeFormatter.dayMonthYear(_startAt)),
                ),
              ),
            ),
          ),
          field(
            AppStrings.fieldDeadline,
            OutlinedButton(
              onPressed: _pickDeadline,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(DateTimeFormatter.dayMonthYear(_dueAt)),
                ),
              ),
            ),
          ),
        ),
        field(
          AppStrings.fieldLabel,
          TextField(
            controller: _labelsCtrl,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: AppStrings.tasksChonHoacTaoLabelPhanCachBang,
            ),
          ),
        ),
        if (parseTaskLabels(_labelsCtrl.text).isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final parsed in parseTaskLabels(_labelsCtrl.text))
                  InputChip(
                    label: Text(formatTaskHashtags([parsed])),
                    visualDensity: VisualDensity.compact,
                    onDeleted: () {
                      final remaining = parseTaskLabels(_labelsCtrl.text)
                        ..remove(parsed);
                      final next = formatTaskHashtags(remaining);
                      setState(() {
                        _labelsCtrl.value = TextEditingValue(
                          text: next,
                          selection: TextSelection.collapsed(
                            offset: next.length,
                          ),
                        );
                      });
                    },
                  ),
              ],
            ),
          ),
        if (labels.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final label in labels)
                  ActionChip(
                    label: Text(formatTaskHashtags([label])),
                    onPressed: () {
                      final next = formatTaskHashtags([
                        ...parseTaskLabels(_labelsCtrl.text),
                        label,
                      ]);
                      setState(() {
                        _labelsCtrl.value = TextEditingValue(
                          text: next,
                          selection: TextSelection.collapsed(
                            offset: next.length,
                          ),
                        );
                      });
                    },
                  ),
              ],
            ),
          ),
        ExpansionTile(
          title: const Text(AppStrings.tasksNhacDenThanhVien),
          children: [
            Wrap(
              spacing: 8,
              children: [
                for (final member in members)
                  FilterChip(
                    label: Text(AppStrings.tasksFormatted(member.displayName)),
                    selected: _mentionedUserIds.contains(member.id),
                    onSelected: (value) => setState(() {
                      if (value) {
                        _mentionedUserIds.add(member.id);
                      } else {
                        _mentionedUserIds.remove(member.id);
                      }
                    }),
                  ),
              ],
            ),
          ],
        ),
        if (_failure != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              _failure!.message,
              style: const TextStyle(color: AppColors.danger),
            ),
          ),
      ],
    );
    final wide = MediaQuery.sizeOf(context).width >= 860;
    final editorPanel = DisNoteEditorPanel(controller: _editorCtrl);
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 440, child: leftFields),
              const SizedBox(width: 24),
              Expanded(child: editorPanel),
            ],
          )
        else ...[
          leftFields,
          const SizedBox(height: 16),
          editorPanel,
        ],
        const SizedBox(height: 20),
        if (!phone && !widget.isDialog)
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              AppButton(
                label: AppStrings.commonCancel,
                variant: AppButtonVariant.outline,
                onPressed: close,
              ),
              AppButton(
                label: AppStrings.tasksTaoTask,
                isLoading: _submitting,
                onPressed: () => _submit(members),
              ),
            ],
          ),
      ],
    );
    if (widget.isDialog) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          header,
          const Divider(height: 1, color: AppColors.warmDivider),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                phone ? 16 : 24,
                16,
                phone ? 16 : 24,
                16,
              ),
              child: body,
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
              phone ? 16 : 24,
              12,
              phone ? 16 : 24,
              phone ? 14 : 16,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.warmDivider)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                AppButton(
                  label: AppStrings.commonCancel,
                  variant: AppButtonVariant.outline,
                  onPressed: close,
                ),
                const SizedBox(width: 10),
                if (phone)
                  Expanded(
                    child: AppButton(
                      label: AppStrings.tasksTaoTask,
                      expand: true,
                      isLoading: _submitting,
                      onPressed: () => _submit(members),
                    ),
                  )
                else
                  AppButton(
                    label: AppStrings.tasksTaoTask,
                    isLoading: _submitting,
                    onPressed: () => _submit(members),
                  ),
              ],
            ),
          ),
        ],
      );
    }
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.all(phone ? 16 : 24),
            children: [
              Align(
                alignment: Alignment.topLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 880),
                  child: PlannerPanel(flatOnMobile: true, child: body),
                ),
              ),
            ],
          ),
        ),
        if (phone)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.warmBorder)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  AppButton(
                    label: AppStrings.commonCancel,
                    variant: AppButtonVariant.outline,
                    onPressed: close,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppButton(
                      label: AppStrings.tasksTaoTask,
                      expand: true,
                      isLoading: _submitting,
                      onPressed: () => _submit(members),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
