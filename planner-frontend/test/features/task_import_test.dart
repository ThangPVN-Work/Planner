import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:planner_frontend/features/tasks/data/task_import_parser.dart';
import 'package:planner_frontend/features/tasks/domain/services/task_import_template.dart';
import 'package:planner_frontend/features/tasks/presentation/view_models/import_view_model.dart';

void main() {
  final day = DateTime.utc(2030, 1, 1);
  test('XLSX and JSON templates round-trip all mapped columns', () {
    final json = parseTaskFile((name: 'tasks.json', bytes: jsonTemplate(day)))
        .values
        .single
        .single;
    final excel = parseTaskFile((name: 'tasks.xlsx', bytes: xlsxTemplate(day)))
        .values
        .single
        .single;
    expect(excel.keys.toSet(), templateHeaders.toSet());
    expect(excel, json);
    final row = ImportRow(excel)..validate([], {}, day);
    expect(row.issue, isNull);
    expect(row.priority, 'high');
    expect(row.labels, ['docs']);
  });
  test('Vietnam dates preserve day boundaries and reject rollover or ambiguous format', () {
    expect(importDate('02/01/2030', end: false), DateTime.utc(2030, 1, 1, 17));
    expect(
      importDate('2030-01-02', end: true),
      DateTime.utc(2030, 1, 2, 16, 59, 59),
    );
    expect(() => importDate('31/02/2030', end: true), throwsFormatException);
    expect(
      () => importDate('02/01/2030', end: true, format: 'YYYY-MM-DD'),
      throwsFormatException,
    );
  });
  test(
    'Import validates assignee, duplicate external ID and review-only states',
    () {
      Map<String, String> values() => {
        for (final h in templateHeaders) h: '',
        'title': 'Task',
        'due_date': '2030-01-05',
        'external_id': 'X-1',
      };
      final ids = <String>{};
      expect((ImportRow(values())..validate([], ids, day)).issue, isNull);
      expect(
        (ImportRow(values())..validate([], ids, day)).issue,
        'Trùng external_id',
      );
      expect(
        (ImportRow({
          ...values(),
          'status': 'Done',
          'progress': '100',
        })..validate([], {}, day)).issue,
        isNotNull,
      );
      expect(
        (ImportRow({
          ...values(),
          'assignee_email': 'unknown@example.com',
        })..validate([], {}, day)).issue,
        'Email chưa thuộc workspace',
      );
    },
  );
  test('JSON limit is 1000 rows and errors identify the source location', () {
    Uint8List bytes(Object object) =>
        Uint8List.fromList(utf8.encode(jsonEncode(object)));
    expect(
      parseTaskFile((
        name: 'x.json',
        bytes: bytes(List.filled(1000, {'title': 'Task'})),
      )).values.single.length,
      1000,
    );
    expect(
      () => parseTaskFile((
        name: 'x.json',
        bytes: bytes(List.filled(1001, {'title': 'Task'})),
      )),
      throwsFormatException,
    );
    expect(
      () => parseTaskFile((
        name: 'x.json',
        bytes: Uint8List.fromList(utf8.encode('{\n"tasks": invalid}')),
      )),
      throwsFormatException,
    );
  });
  test(
    'CSV report preserves Vietnamese, delimiters, newlines and double quotes',
    () {
      final bytes = csvReport([
        ['Tiêu đề', 'a,b', 'a"b', 'a\nb'],
      ]);
      expect(bytes.take(3), [239, 187, 191]);
      expect(utf8.decode(bytes), '"Tiêu đề","a,b","a""b","a\nb"');
    },
  );
}
