import 'package:planner_frontend/core/constants/task_import_limits.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import '../../../core/platform/file_selection_gateway.dart';

typedef ImportRows = List<Map<String, String>>;

Map<String, ImportRows> parseTaskFile(ImportFile file) {
  final name = file.name.toLowerCase();
  if (name.endsWith('.json')) {
    final source = utf8.decode(file.bytes);
    Object? data;
    try {
      data = jsonDecode(source);
    } on FormatException catch (e) {
      final lines = source.substring(0, e.offset ?? 0).split('\n');
      throw FormatException(
        AppStrings.tasksJsonSaiODongCot(lines.length, lines.last.length + 1),
      );
    }
    final tasks = data is Map ? data['tasks'] : data;
    if (tasks is! List ||
        tasks.isEmpty ||
        tasks.length > TaskImportLimits.maxRows) {
      throw const FormatException(AppStrings.tasksCanDanhSachTasksCoTu1);
    }
    return {
      TaskImportSheetNames.json: [
        for (final task in tasks)
          if (task is Map)
            {
              for (final e in task.entries)
                e.key.toString(): e.value is List
                    ? (e.value as List).join(', ')
                    : e.value?.toString() ?? '',
            }
          else
            throw const FormatException(
              AppStrings.tasksMoiTaskPhaiLaMotDoiTuong,
            ),
      ],
    };
  }
  if (!name.endsWith('.xlsx')) {
    throw const FormatException(AppStrings.tasksChiHoTroXlsxHoacJson);
  }
  final zip = ZipDecoder().decodeBytes(file.bytes);
  if (zip.files.fold<int>(0, (sum, f) => sum + f.size) >
      TaskImportLimits.maxExpandedWorkbookBytes) {
    throw const FormatException(AppStrings.tasksDuLieuExcelQuaLon);
  }
  XmlDocument xml(String path) =>
      XmlDocument.parse(utf8.decode(zip.findFile(path)!.content));
  final strings = zip.findFile('xl/sharedStrings.xml') == null
      ? <String>[]
      : xml('xl/sharedStrings.xml')
            .findAllElements('si')
            .map((e) => e.innerText)
            .toList();
  final links = {
    for (final rel in xml(
      'xl/_rels/workbook.xml.rels',
    ).findAllElements('Relationship'))
      rel.getAttribute('Id'): rel.getAttribute('Target')!,
  };
  final result = <String, ImportRows>{};
  for (final sheet in xml('xl/workbook.xml').findAllElements('sheet')) {
    final path = links[sheet.getAttribute('r:id')];
    if (path == null || !path.contains('worksheets/')) continue;
    final headers = <String, String>{};
    final records = <Map<String, String>>[];
    for (final row in xml(
      path.startsWith('/') ? path.substring(1) : 'xl/$path',
    ).findAllElements('row')) {
      final cells = <String, String>{};
      for (final cell in row.findElements('c')) {
        final col = cell.getAttribute('r')!.replaceAll(RegExp('[0-9]'), '');
        final raw =
            cell.getElement('v')?.innerText ??
            cell.getElement('is')?.innerText ??
            '';
        cells[col] = cell.getAttribute('t') == 's'
            ? strings[int.parse(raw)]
            : raw.trim();
      }
      if (cells.values.every((v) => v.isEmpty)) continue;
      if (headers.isEmpty) {
        headers.addAll(cells);
        continue;
      }
      records.add({
        for (final entry in headers.entries)
          if (entry.value.isNotEmpty) entry.value: cells[entry.key] ?? '',
      });
    }
    if (records.isNotEmpty) result[sheet.getAttribute('name')!] = records;
  }
  if (result.isEmpty) {
    throw const FormatException(AppStrings.tasksKhongCoDongDuLieuTrongFile);
  }
  return result;
}
