class TaskImportRow {
  const TaskImportRow({
    required this.id,
    required this.values,
    this.issue,
    this.failure,
    this.saved = false,
  });
  final String id;
  final Map<String, String> values;
  final String? issue, failure;
  final bool saved;
}

class TaskImportJob {
  const TaskImportJob({
    required this.id,
    required this.workspaceId,
    required this.creator,
    required this.fileName,
    required this.sheet,
    required this.mapping,
    required this.rows,
    required this.version,
    required this.createdAt,
    required this.updatedAt,
  });
  final String id, workspaceId, creator, fileName, sheet;
  final Map<String, String> mapping;
  final List<TaskImportRow> rows;
  final int version;
  final DateTime createdAt, updatedAt;
  int get saved => rows.where((r) => r.saved).length;
  int get skipped => rows.where((r) => r.issue != null).length;
  int get failed => rows.where((r) => r.issue == null && !r.saved).length;
}
