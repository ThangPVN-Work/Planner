import 'package:planner_frontend/core/constants/task_import_limits.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

const templateHeaders = [
  'title',
  'topic',
  'assignee_email',
  'priority',
  'start_date',
  'due_date',
  'labels',
  'status',
  'progress',
  'external_id',
  'description',
];
Map<String, Object> taskImportTemplate(DateTime now) {
  String date(DateTime day) =>
      '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
  return {
    'tasks': [
      {
        'title': AppStrings.tasksVietTaiLieuOnboarding,
        'topic': AppStrings.navigationDashboard,
        'assignee_email': '',
        'priority': 'high',
        'start_date': date(now.add(const Duration(days: 1))),
        'due_date': date(now.add(const Duration(days: 4))),
        'labels': ['docs'],
        'status': TaskImportStatusValues.todo,
        'progress': 0,
        'external_id': 'DOC-001',
        'description': AppStrings.tasksHuongDanBatDauLamViecCung,
      },
    ],
  };
}

Uint8List xlsxTemplate(DateTime now) {
  final task = (taskImportTemplate(now)['tasks'] as List).single as Map;
  final rows = [
    templateHeaders,
    [
      for (final h in templateHeaders)
        task[h] is List ? (task[h] as List).join(',') : task[h].toString(),
    ],
  ];
  final archive = Archive();
  void put(String path, String text) =>
      archive.addFile(ArchiveFile.string(path, text));
  String escape(String text) => text
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
  put(
    '[Content_Types].xml',
    '<?xml version="1.0"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/></Types>',
  );
  put(
    '_rels/.rels',
    '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/></Relationships>',
  );
  put(
    'xl/workbook.xml',
    '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets><sheet name="Tasks" sheetId="1" r:id="rId1"/></sheets></workbook>',
  );
  put(
    'xl/_rels/workbook.xml.rels',
    '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/></Relationships>',
  );
  put(
    'xl/worksheets/sheet1.xml',
    '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>${[
      for (final (r, row) in rows.indexed) '<row r="${r + 1}">${[for (final (c, value) in row.indexed) '<c r="${String.fromCharCode(65 + c)}${r + 1}" t="inlineStr"><is><t>${escape(value)}</t></is></c>'].join()}</row>',
    ].join()}</sheetData></worksheet>',
  );
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

Uint8List jsonTemplate(DateTime now) => Uint8List.fromList(
  utf8.encode(
    const JsonEncoder.withIndent('  ').convert(taskImportTemplate(now)),
  ),
);
Uint8List csvReport(List<List<String>> rows) => Uint8List.fromList(
  utf8.encode(
    '\uFEFF${rows.map((row) => row.map((cell) => '"${cell.replaceAll('"', '""')}"').join(',')).join('\r\n')}',
  ),
);
