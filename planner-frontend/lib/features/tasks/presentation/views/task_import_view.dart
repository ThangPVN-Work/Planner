import 'package:planner_frontend/core/constants/task_import_limits.dart';
import 'package:planner_frontend/core/constants/task_view_modes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/core_providers.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/platform/file_download.dart';
import '../../../../shared/presentation/widgets/app_button.dart';
import '../../../../shared/presentation/widgets/app_confirm_dialog.dart';
import '../../../../shared/presentation/widgets/planner_page.dart';
import '../../../../shared/presentation/widgets/planner_svg_icon.dart';
import '../../../topics/domain/entities/topic.dart';
import '../../../workspaces/domain/entities/workspace_member.dart';
import '../../domain/services/task_import_template.dart';
import '../../domain/entities/planner_task.dart';
import '../../domain/entities/task_import_job.dart';
import '../view_models/import_view_model.dart';
import '../view_models/task_tools_providers.dart';

class TaskImportView extends ConsumerStatefulWidget {
  const TaskImportView({
    super.key,
    required this.workspaceId,
    required this.tasks,
    required this.members,
    required this.topics,
  });
  final String workspaceId;
  final List<PlannerTask> tasks;
  final List<WorkspaceMember> members;
  final List<Topic> topics;
  @override
  ConsumerState<TaskImportView> createState() => _ImportState();
}

class _ImportState extends ConsumerState<TaskImportView> {
  late ImportViewModel vm = ImportViewModel(ref, widget.workspaceId);
  int step = 0;
  bool busy = false, history = false;
  String? error;
  String get w => widget.workspaceId;
  Future<void> pick(String extension) async {
    setState(() {
      busy = true;
      error = null;
      history = false;
    });
    try {
      final next = ImportViewModel(ref, w);
      await next.pick();
      if (next.sheets.isNotEmpty) {
        if (!next.fileName.toLowerCase().endsWith(extension)) {
          throw FormatException(AppStrings.tasksHayChonTep(extension));
        }
        vm = next;
        step = 1;
      }
    } catch (e) {
      error = e is FormatException
          ? e.message
          : AppStrings.tasksKhongDocDuocTepKiemTraDinh;
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> save() async {
    if (step == 4 && vm.rows.any((r) => !r.saved && r.issue == null)) {
      final ok = await showAppConfirmDialog(
        context,
        title: AppStrings.tasksThuLaiCacDongThatBai,
        message: AppStrings.tasksChiCacDongChuaTaoThanhCong,
        confirmLabel: AppStrings.commonRetry,
      );
      if (!ok) return;
    }
    setState(() {
      busy = true;
      step = 4;
      error = null;
    });
    try {
      await vm.save(widget.topics, () {
        if (mounted) setState(() {});
      });
    } catch (_) {
      error = vm.reportFailure ?? AppStrings.tasksKhongLuuDuocKetQuaImportHay;
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> preview(int skipped) async {
    if (skipped > 0) {
      final ok = await showAppConfirmDialog(
        context,
        title: AppStrings.tasksBoQuaDong(skipped),
        message: AppStrings.tasksCacDongLoiHoacTrungSeDuoc,
        confirmLabel: AppStrings.tasksBoQuaVaTiepTuc,
      );
      if (!ok) return;
    }
    if (mounted) setState(() => step = 3);
  }

  void template(bool excel) {
    final now = ref.read(clockProvider).serverNowUtc;
    downloadFile(
      excel ? 'planner-tasks.xlsx' : 'planner-tasks.json',
      excel ? xlsxTemplate(now) : jsonTemplate(now),
      excel
          ? 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
          : 'application/json',
    );
  }

  void report(List<TaskImportRow> rows, String batch) => downloadFile(
    'planner-$batch-report.csv',
    csvReport([
      ['row', 'title', 'external_id', 'result', 'message'],
      for (final (i, r) in rows.indexed)
        [
          '${i + 1}',
          r.values['title'] ?? '',
          r.values['external_id'] ?? '',
          r.saved
              ? 'created'
              : r.issue != null
              ? 'skipped'
              : 'failed',
          r.issue ?? r.failure ?? '',
        ],
    ]),
    'text/csv;charset=utf-8',
  );
  void detail(TaskImportJob job) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800, maxHeight: 650),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  AppStrings.tasksLoImp(job.id.substring(16), job.fileName),
                  style: AppTypography.h3,
                ),
                const SizedBox(height: 16),
                Text(
                  AppStrings.tasksDaTaoBoQuaChuaTao(
                    job.saved,
                    job.skipped,
                    job.failed,
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView(
                    children: [
                      for (final (i, row) in job.rows.indexed)
                        ListTile(
                          title: Text('${i + 1}. ${row.values["title"]}'),
                          subtitle: Text(
                            row.issue ??
                                row.failure ??
                                (row.saved
                                    ? AppStrings.tasksDaTao
                                    : AppStrings.tasksChuaTao),
                          ),
                          onTap: row.saved
                              ? () {
                                  Navigator.pop(ctx);
                                  context.go(AppRoutes.taskDetail(w, row.id));
                                }
                              : null,
                        ),
                    ],
                  ),
                ),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    TextButton(
                      onPressed: () => report(job.rows, job.id),
                      child: const Text(AppStrings.tasksTaiBaoCaoCsv),
                    ),
                    if (job.failed > 0)
                      AppButton(
                        label: AppStrings.tasksThuLaiDongLoi,
                        onPressed: () {
                          Navigator.pop(ctx);
                          setState(() {
                            vm = ImportViewModel(ref, w)
                              ..resume(job, widget.members);
                            step = 4;
                            history = false;
                          });
                        },
                      ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text(AppStrings.commonClose),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final valid = vm.rows.where((r) => r.issue == null).toList(),
        saved = vm.rows.where((r) => r.saved).length,
        skipped = vm.rows.length - valid.length;
    final jobs = ref.watch(importJobsProvider(w));
    final labels = [
      AppStrings.tasksChonTep,
      AppStrings.tasksGhepDuLieu,
      AppStrings.tasksKiemTra,
      AppStrings.tasksXemTruoc,
      AppStrings.tasksTaoTask,
    ];
    return ListView(
      key: const ValueKey("task-import-scroll"),
      padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 600 ? 16 : 24),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 8,
          children: [
            Text(
              history
                  ? AppStrings.tasksLichSuImport
                  : [
                      AppStrings.appImportTask,
                      AppStrings.tasksGhepDuLieu,
                      AppStrings.tasksKiemTraDuLieu,
                      AppStrings.tasksXemTruoc,
                      AppStrings.tasksKetQuaImport,
                    ][step],
              style: AppTypography.h2,
            ),
            if (!busy)
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: () => setState(() => history = !history),
                    child: Text(
                      history
                          ? AppStrings.tasksImportFileMoi
                          : AppStrings.tasksLichSuImport,
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go(
                      AppRoutes.workspaceTasks(w, view: TaskViewModes.list),
                    ),
                    child: const Text(AppStrings.tasksVeDanhSach),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          history
              ? AppStrings.tasksXemLaiKetQuaCauHinhVa
              : AppStrings.tasksOwnerTaoMoiHangLoatTaskVao,
          style: AppTypography.bodyS,
        ),
        const SizedBox(height: 24),
        if (!history)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (i, label) in labels.indexed)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Chip(
                      backgroundColor: step == i
                          ? AppColors.tealBadgeBg
                          : AppColors.canvasWarm,
                      label: Text('${i + 1}. $label'),
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 24),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              error!,
              style: const TextStyle(color: AppColors.danger),
            ),
          ),
        if (history) ...[
          jobs.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => TextButton(
              onPressed: () => ref.invalidate(importJobsProvider(w)),
              child: const Text(AppStrings.tasksTaiLaiLichSuImport),
            ),
            data: (items) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (items.isEmpty)
                  const PlannerPanel(
                    child: Text(AppStrings.tasksChuaCoLoImport),
                  ),
                for (final job in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Material(
                      color: AppColors.tealBadgeBg,
                      borderRadius: BorderRadius.circular(8),
                      child: ListTile(
                        title: Text(
                          AppStrings.tasksImp(
                            job.id.substring(16),
                            job.fileName,
                          ),
                        ),
                        subtitle: Text(
                          AppStrings.tasksDaTaoBoQuaChuaTao2(
                            widget.members
                                    .where((m) => m.id == job.creator)
                                    .firstOrNull
                                    ?.displayName ??
                                AppStrings.commonOwner,
                            job.saved,
                            job.skipped,
                            job.failed,
                            job.createdAt.toLocal(),
                          ),
                        ),
                        trailing: const PlannerSvgIcon(
                          PlannerAssets.iconChevronRight,
                        ),
                        onTap: () => detail(job),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ] else if (step == 0) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.tealPrimary, width: 2),
              borderRadius: BorderRadius.circular(8),
              color: AppColors.surface,
            ),
            child: Column(
              children: [
                const PlannerSvgIcon(
                  PlannerAssets.iconPaperclip,
                  size: 36,
                  color: AppColors.tealDeep,
                ),
                const SizedBox(height: 24),
                Text(
                  AppStrings.tasksChonFileExcelHoacJson,
                  style: AppTypography.h3,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Text(
                  AppStrings.tasksXlsxJsonToiDa10MbVa,
                  style: AppTypography.bodyS,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    AppButton(
                      label: AppStrings.tasksChonExcelXlsx,
                      isLoading: busy,
                      onPressed: () => pick('.xlsx'),
                    ),
                    AppButton(
                      label: AppStrings.tasksChonJsonJson,
                      variant: AppButtonVariant.outline,
                      isLoading: busy,
                      onPressed: () => pick('.json'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              AppButton(
                label: AppStrings.tasksXemMauExcel,
                variant: AppButtonVariant.outline,
                onPressed: () => showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text(AppStrings.tasksMauBangExcel),
                    content: const SingleChildScrollView(
                      child: SelectableText(
                        AppStrings.tasksSheetTasksTenViecTopicNguoiLam,
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text(AppStrings.commonClose),
                      ),
                      AppButton(
                        label: AppStrings.tasksTaiMauExcel,
                        onPressed: () => template(true),
                      ),
                    ],
                  ),
                ),
              ),
              AppButton(
                label: AppStrings.tasksXemMauJson,
                variant: AppButtonVariant.outline,
                onPressed: () => showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text(AppStrings.tasksMauTasksJson),
                    content: SingleChildScrollView(
                      child: SelectableText(
                        const JsonEncoder.withIndent('  ').convert(
                          taskImportTemplate(
                            ref.read(clockProvider).serverNowUtc,
                          ),
                        ),
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text(AppStrings.commonClose),
                      ),
                      AppButton(
                        label: AppStrings.tasksTaiMauJson,
                        onPressed: () => template(false),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          PlannerPanel(
            muted: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.tasksTruocKhiBatDau,
                  style: AppTypography.labelM,
                ),
                const SizedBox(height: 12),
                const Text(AppStrings.tasksTieuDeLaTruongBatBuocEmail),
              ],
            ),
          ),
        ] else if (step == 1) ...[
          PlannerPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(vm.fileName, style: AppTypography.h4),
                const SizedBox(height: 20),
                DropdownButtonFormField<String>(
                  initialValue: vm.sheet,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: AppStrings.tasksSheetDuLieu,
                  ),
                  items: [
                    for (final name in vm.sheets.keys)
                      DropdownMenuItem(
                        value: name,
                        child: Text(
                          AppStrings.tasksDong(name, vm.sheets[name]!.length),
                        ),
                      ),
                  ],
                  onChanged: (v) => setState(() => vm.selectSheet(v!)),
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<String>(
                  initialValue: vm.dateFormat,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: AppStrings.tasksDinhDangNgay,
                  ),
                  items: [
                    for (final option in {
                      "auto": AppStrings.tasksTuNhanDien,
                      "DD/MM/YYYY": "DD/MM/YYYY",
                      "YYYY-MM-DD": "YYYY-MM-DD",
                    }.entries)
                      DropdownMenuItem(
                        value: option.key,
                        child: Text(option.value),
                      ),
                  ],
                  onChanged: (v) =>
                      setState(() => vm.mapping["_dateFormat"] = v!),
                ),
                const SizedBox(height: 24),
                for (final item in columns.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: LayoutBuilder(
                      builder: (_, box) {
                        final select = DropdownButtonFormField<String>(
                          initialValue: vm.mapping[item.key],
                          isExpanded: true,
                          items: [
                            const DropdownMenuItem(
                              value: '',
                              child: Text(AppStrings.tasksBoQua),
                            ),
                            for (final field in vm.fields.where(
                              (f) => f.isNotEmpty,
                            ))
                              DropdownMenuItem(
                                value: field,
                                child: Text(
                                  field,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (v) =>
                              setState(() => vm.mapping[item.key] = v!),
                        );
                        return box.maxWidth < 500
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(item.value),
                                  const SizedBox(height: 8),
                                  select,
                                ],
                              )
                            : Row(
                                children: [
                                  SizedBox(width: 220, child: Text(item.value)),
                                  Expanded(child: select),
                                ],
                              );
                      },
                    ),
                  ),
                const Text(AppStrings.tasksNgayTheoDdMmYyyyHoacYyyy),
                const SizedBox(height: 24),
                Align(
                  alignment: Alignment.centerRight,
                  child: AppButton(
                    label: AppStrings.tasksKiemTraDuLieu,
                    onPressed:
                        vm.mapping['title'] == '' ||
                            vm.sheets[vm.sheet]!.length >
                                TaskImportLimits.maxRows
                        ? null
                        : () {
                            vm.check(widget.members, widget.tasks);
                            setState(() => step = 2);
                          },
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              Chip(label: Text(AppStrings.tasksTongSo(vm.rows.length))),
              Chip(label: Text(AppStrings.tasksHopLe(valid.length))),
              Chip(label: Text(AppStrings.tasksBoQua2(skipped))),
              if (step == 4) Chip(label: Text(AppStrings.tasksDaTao2(saved))),
            ],
          ),
          const SizedBox(height: 16),
          if (busy) ...[
            LinearProgressIndicator(
              value: valid.isEmpty ? null : saved / valid.length,
            ),
            const SizedBox(height: 12),
            const Text(AppStrings.tasksDangTaoTaskGiuTrangNayMo),
            const SizedBox(height: 16),
          ],
          for (final (i, row) in vm.rows.indexed)
            if (step != 3 || row.issue == null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: row.issue != null || row.failure != null
                      ? AppColors.coralSoft
                      : AppColors.tealBadgeBg,
                  borderRadius: BorderRadius.circular(8),
                  child: ListTile(
                    title: Text('${i + 1}. ${row.values["title"]}'),
                    subtitle: Text(
                      row.issue ??
                          row.failure ??
                          AppStrings.tasksFormatted6(
                            row.values["topic"],
                            row.values["assignee_email"],
                            row.values["due_date"],
                          ),
                    ),
                    trailing: Text(
                      row.saved
                          ? AppStrings.tasksDaTao
                          : row.issue != null
                          ? AppStrings.tasksBoQua
                          : row.failure != null
                          ? AppStrings.tasksLoi
                          : AppStrings.tasksHopLe2,
                    ),
                  ),
                ),
              ),
          const SizedBox(height: 20),
          if (!busy)
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.end,
              children: [
                if (step == 2)
                  AppButton(
                    label: AppStrings.tasksGhepLaiCot,
                    variant: AppButtonVariant.outline,
                    onPressed: () => setState(() => step = 1),
                  ),
                if (step == 2 && valid.isNotEmpty)
                  AppButton(
                    label: AppStrings.tasksBoQuaDongVaXemTruoc(skipped),
                    onPressed: () => preview(skipped),
                  ),
                if (step == 3)
                  AppButton(
                    label: AppStrings.tasksTaoTask2(valid.length),
                    onPressed: save,
                  ),
                if (step == 4 && saved < valid.length)
                  AppButton(
                    label: AppStrings.tasksThuLaiDongLoi2(valid.length - saved),
                    onPressed: save,
                  ),
                if (step == 4)
                  AppButton(
                    label: AppStrings.tasksTaiBaoCaoCsv,
                    variant: AppButtonVariant.outline,
                    onPressed: () => report([
                      for (final r in vm.rows)
                        TaskImportRow(
                          id: r.id,
                          values: r.values,
                          issue: r.issue,
                          failure: r.failure,
                          saved: r.saved,
                        ),
                    ], vm.batch),
                  ),
                if (step == 4)
                  AppButton(
                    label: AppStrings.tasksXemTaskDaTao,
                    onPressed: () => context.go(
                      '${AppRoutes.workspaceTasks(w, view: TaskViewModes.list)}&batch=${vm.batch}',
                    ),
                  ),
              ],
            ),
        ],
      ],
    );
  }
}
