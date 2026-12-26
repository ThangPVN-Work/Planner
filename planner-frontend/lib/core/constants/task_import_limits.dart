abstract final class TaskImportLimits {
  static const maxRows = 1000;
  static const maxFileBytes = 10 * 1024 * 1024;
  static const maxExpandedWorkbookBytes = 20 * 1000 * 1000;
}

/// Spreadsheet status values are a file contract, independent of UI language.
abstract final class TaskImportStatusValues {
  static const todo = 'To Do';
}

abstract final class TaskImportSheetNames {
  static const json = 'JSON';
  static const excel = 'Tasks';
}
