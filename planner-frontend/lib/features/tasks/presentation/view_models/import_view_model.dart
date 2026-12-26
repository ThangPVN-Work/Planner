import 'package:planner_frontend/core/constants/task_import_limits.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/core_providers.dart';
import '../../../../app/di/repository_providers.dart';
import '../../../../app/di/session_provider.dart';
import '../../../../shared/domain/models/disnote_document.dart';
import '../../../topics/domain/entities/topic.dart';
import '../../../topics/presentation/view_models/topic_view_model.dart';
import '../../../workspaces/domain/entities/workspace_member.dart';
import '../../data/task_import_parser.dart';
import '../../domain/entities/planner_task.dart';
import '../../domain/repositories/task_repository.dart';
import 'task_board_view_model.dart';
import 'task_tools_providers.dart';
import '../../domain/entities/task_import_job.dart';

const columns = {
  'title': AppStrings.tasksTenViec,
  'topic': AppStrings.fieldTopic,
  'assignee_email': AppStrings.tasksNguoiLam,
  'priority': AppStrings.tasksUuTien,
  'start_date': AppStrings.authBatDau,
  'due_date': AppStrings.fieldDeadline,
  'labels': AppStrings.fieldLabel,
  'status': AppStrings.graphTrangThai,
  'progress': AppStrings.graphTienDo,
  'external_id': AppStrings.tasksMaNgoai,
  'description': AppStrings.taskReviewsMoTa,
};
String _id() => List.generate(
  12,
  (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
).join();
DateTime? importDate(String raw, {required bool end, String format = "auto"}) {
  if (raw.isEmpty) return null;
  final serial = double.tryParse(raw);
  if (serial != null && serial >= 1 && serial <= 100000) {
    final d = DateTime.utc(1899, 12, 30).add(Duration(days: serial.floor()));
    raw = '${d.year}-${d.month}-${d.day}';
  }
  final vn = raw.contains('/');
  if (serial == null && format != 'auto' && ((format == 'DD/MM/YYYY') != vn)) {
    throw FormatException(AppStrings.tasksNgayCanDungDinhDang(format));
  }
  final parts = raw.split(vn ? '/' : '-').map(int.tryParse).toList();
  if (parts.length != 3 || parts.contains(null)) {
    throw const FormatException(AppStrings.tasksNgayCanDangDdMmYyyyHoac);
  }
  final y = parts[vn ? 2 : 0]!, m = parts[1]!, day = parts[vn ? 0 : 2]!;
  final d = DateTime.utc(y, m, day);
  if (d.year != y || d.month != m || d.day != day) {
    throw const FormatException(AppStrings.tasksNgayKhongHopLe);
  }
  return d.add(
    end
        ? const Duration(hours: 16, minutes: 59, seconds: 59)
        : const Duration(hours: -7),
  );
}

class ImportRow {
  ImportRow(this.values, {String? stableId}) : id = stableId ?? _id();
  final Map<String, String> values;
  final String id;
  String? issue, failure, person;
  String priority = 'low';
  DateTime? start, due;
  int? progress;
  bool saved = false;
  List<String> get labels => (values['labels'] ?? '')
      .split(',')
      .map((v) => v.trim())
      .where((v) => v.isNotEmpty)
      .toSet()
      .toList();
  void validate(
    List<WorkspaceMember> people,
    Set<String> ids,
    DateTime now, {
    String dateFormat = "auto",
  }) {
    final email = values['assignee_email']!.toLowerCase();
    person = people
        .where((m) => m.email.toLowerCase() == email)
        .firstOrNull
        ?.id;
    final external = values['external_id']!;
    final status = values['status']!.toLowerCase().replaceAll('_', ' ');
    final n = int.tryParse(
      values['progress']!.isEmpty ? '0' : values['progress']!,
    );
    final p = values['priority']!.toLowerCase();
    priority =
        priorities.keys
            .where((k) => k == p || priorities[k]!.toLowerCase() == p)
            .firstOrNull ??
        'low';
    try {
      start = importDate(values['start_date']!, end: false, format: dateFormat);
      due =
          importDate(values['due_date']!, end: true, format: dateFormat) ??
          (start ?? now).add(const Duration(days: 3));
    } on FormatException catch (e) {
      issue = e.message;
      return;
    }
    if (values['title']!.isEmpty || values['title']!.length > 200) {
      issue = AppStrings.tasksKiemTraTieuDe;
    } else if (labels.length > 20 || labels.any((label) => label.length > 48)) {
      issue = AppStrings.tasksToiDa20LabelMoiLabelToi;
    } else if (external.length > 128 || values['topic']!.length > 200) {
      issue = AppStrings.tasksMaNgoaiHoacTopicQuaDai;
    } else if (email.isNotEmpty && person == null) {
      issue = AppStrings.tasksEmailChuaThuocWorkspace;
    } else if (!due!.isAfter(now) || (start != null && start!.isAfter(due!))) {
      issue = AppStrings.tasksDeadlineKhongHopLe;
    } else if (!['', 'todo', 'to do', 'in progress'].contains(status) ||
        n == null ||
        n < 0 ||
        n > 99 ||
        (status != 'in progress' && n != 0)) {
      issue = AppStrings.tasksToDo0HoacInProgress0;
    } else if (external.isNotEmpty && !ids.add(external)) {
      issue = AppStrings.tasksTrungExternalId;
    } else if (status == 'in progress') {
      progress = n;
    }
  }
}

class ImportViewModel {
  ImportViewModel(this.ref, this.workspace);
  final WidgetRef ref;
  final String workspace;
  String batch = _id();
  int version = 0;
  DateTime created = DateTime.now().toUtc();
  String? reportFailure;
  Map<String, ImportRows> sheets = {};
  String sheet = '', fileName = '';
  Map<String, String> mapping = {};
  List<ImportRow> rows = [];
  String get dateFormat => mapping["_dateFormat"] ?? "auto";
  List<String> get fields =>
      sheets[sheet]!.expand((r) => r.keys).toSet().toList();
  Future<void> pick() async {
    final file = await ref.read(fileSelectionGatewayProvider).pickImport();
    if (file == null) return;
    sheets = parseTaskFile(file);
    fileName = file.name;
    selectSheet(
      sheets.containsKey(TaskImportSheetNames.excel)
          ? TaskImportSheetNames.excel
          : sheets.keys.first,
    );
  }

  void selectSheet(String name) {
    sheet = name;
    rows = [];
    mapping = {
      for (final c in columns.entries)
        c.key:
            fields
                .where(
                  (v) =>
                      [c.key, c.value.toLowerCase()].contains(v.toLowerCase()),
                )
                .firstOrNull ??
            '',
    };
  }

  void check(List<WorkspaceMember> members, List<PlannerTask> tasks) {
    final ids = tasks.map((t) => t.externalId).whereType<String>().toSet();
    final now = ref.read(clockProvider).serverNowUtc;
    rows = [
      for (final raw in sheets[sheet]!)
        ImportRow({
          for (final e in mapping.entries.where((e) => !e.key.startsWith('_')))
            e.key: raw[e.value]?.trim() ?? '',
        })..validate(members, ids, now, dateFormat: dateFormat),
    ];
  }

  void resume(TaskImportJob job, List<WorkspaceMember> members) {
    batch = job.id;
    version = job.version;
    fileName = job.fileName;
    sheet = job.sheet;
    mapping = job.mapping;
    created = job.createdAt;
    final ids = <String>{};
    rows = [];
    for (final r in job.rows) {
      final row = ImportRow(r.values, stableId: r.id)
        ..validate(
          members,
          ids,
          ref.read(clockProvider).serverNowUtc,
          dateFormat: dateFormat,
        )
        ..failure = r.failure
        ..saved = r.saved;
      row.issue ??= r.issue;
      rows.add(row);
    }
  }

  Future<void> persist() async {
    final result = await ref
        .read(taskToolsRepositoryProvider)
        .saveImportJob(
          TaskImportJob(
            id: batch,
            workspaceId: workspace,
            creator: ref.read(sessionProvider).session!.id,
            fileName: fileName,
            sheet: sheet,
            mapping: mapping,
            rows: [
              for (final row in rows)
                TaskImportRow(
                  id: row.id,
                  values: row.values,
                  issue: row.issue,
                  failure: row.failure,
                  saved: row.saved,
                ),
            ],
            version: version,
            createdAt: created,
            updatedAt: DateTime.now().toUtc(),
          ),
        );
    if (result.isFailed) {
      reportFailure = result.failureOrNull!.message;
      throw result.failureOrNull!;
    }
    version = result.valueOrNull!.version;
    reportFailure = null;
    ref.invalidate(importJobsProvider(workspace));
  }

  Future<void> save(List<Topic> topics, void Function() notify) async {
    await persist();
    int processed = 0;
    final repo = ref.read(taskRepositoryProvider);
    final topicRepo = ref.read(topicRepositoryProvider);
    final groups = {for (final t in topics) t.title.toLowerCase(): t.id};
    for (final row in rows.where((r) => !r.saved && r.issue == null)) {
      if (!ref.context.mounted) return;
      final name = row.values['topic']!;
      var topic = groups[name.toLowerCase()];
      if (row.values['external_id']!.isNotEmpty && row.saved) continue;
      if (name.isNotEmpty && topic == null) {
        final response = await topicRepo.createTopic(
          workspaceId: workspace,
          title: name,
        );
        topic = response.valueOrNull?.id;
        if (topic == null) {
          row.failure = response.failureOrNull?.message;
          notify();
          continue;
        }
        groups[name.toLowerCase()] = topic;
      }
      final external = row.values['external_id']!;
      final result = await repo.createTask(
        CreateTaskCommand(
          workspaceId: workspace,
          clientRequestId: row.id,
          importBatch: batch,
          externalId: external.isEmpty ? null : external,
          topicId: topic,
          title: row.values['title']!,
          description: DisNoteDocumentValue.fromPlainText(
            row.values['description']!,
          ),
          assigneeIds: [?row.person],
          dueAt: row.due!,
          startAt: row.start,
          priority: row.priority,
          labels: row.labels,
          initialProgress: row.progress,
        ),
      );
      row.saved = result.isSuccess;
      row.failure = result.failureOrNull?.message;
      if (!row.saved) {
        final existing = (await repo.getTask(
          workspaceId: workspace,
          taskId: row.id,
        )).valueOrNull;
        if (existing?.importBatch == batch) {
          row.saved = true;
          row.failure = null;
        }
      }
      processed++;
      if (processed % 10 == 0 || !row.saved) await persist();
      notify();
    }
    await persist();
    if (ref.context.mounted) {
      ref.invalidate(workspaceTopicsProvider(workspace));
      ref.invalidate(activeWorkspaceProvider(workspace));
      await ref
          .read(taskBoardViewModelProvider(workspace).notifier)
          .loadInitial();
    }
  }
}
