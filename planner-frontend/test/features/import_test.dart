import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planner_frontend/features/tasks/data/task_import_parser.dart';
import 'package:planner_frontend/features/tasks/presentation/view_models/import_view_model.dart';

void main() {
  test(
    'maps Excel shared strings, inline strings, blank columns and serial dates',
    () {
      final book = Archive();
      void put(String path, String text) =>
          book.addFile(ArchiveFile.string(path, text));
      put(
        'xl/workbook.xml',
        '<workbook xmlns:r="urn:r"><sheets><sheet r:id="rId1" name="Tasks"/></sheets></workbook>',
      );
      put(
        'xl/_rels/workbook.xml.rels',
        '<Relationships><Relationship Id="rId1" Target="worksheets/sheet1.xml"/></Relationships>',
      );
      put(
        'xl/sharedStrings.xml',
        '<sst><si><t>title</t></si><si><t>Hồ sơ</t></si></sst>',
      );
      put(
        'xl/worksheets/sheet1.xml',
        '<worksheet><sheetData><row><c r="A1" t="s"><v>0</v></c><c r="C1" t="inlineStr"><is><t>due_date</t></is></c></row><row><c r="A2" t="s"><v>1</v></c><c r="C2"><v>45658</v></c></row></sheetData></worksheet>',
      );
      final rows = parseTaskFile((
        name: 'Tasks.xlsx',
        bytes: Uint8List.fromList(ZipEncoder().encode(book)),
      ));
      expect(rows['Tasks']!.single, {'title': 'Hồ sơ', 'due_date': '45658'});
      expect(
        importDate('45658', end: true),
        DateTime.utc(2025, 1, 1, 16, 59, 59),
      );
      expect(() => importDate('31/02/2030', end: true), throwsFormatException);
    },
  );
  test('validates JSON, duplicate IDs, unknown members and forbidden starting states', () {
    final rows = parseTaskFile((
      name: 'tasks.json',
      bytes: Uint8List.fromList(
        utf8.encode(
          '{"tasks":[{"title":"Test","labels":["ui","api"],"external_id":"ABC"}]}',
        ),
      ),
    ));
    final ids = <String>{};
    ImportRow check(Map<String, String> overrides) => ImportRow({
      for (final key in columns.keys) key: '',
      ...rows['JSON']!.single,
      ...overrides,
    })..validate([], ids, DateTime.utc(2026));
    expect(check({}).labels, ['ui', 'api']);
    expect(check({}).issue, 'Trùng external_id');
    expect(check({'status': 'Done'}).issue, contains('To Do'));
    expect(
      check({'assignee_email': 'test@example.com'}).issue,
      contains('Email'),
    );
    expect(
      check({'external_id': 'DEF', 'status': 'In Progress', 'progress': '65'})
          .progress,
      65,
    );
  });
}
