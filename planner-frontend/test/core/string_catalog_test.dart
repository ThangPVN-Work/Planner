import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:planner_frontend/core/network/api_paths.dart';

import '../../tool/check_strings.dart';
import '../../tool/generate_strings.dart' as generator;
import '../../tool/string_policy.dart';

class _Literals extends RecursiveAstVisitor<void> {
  final nodes = <StringLiteral>[];
  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    nodes.add(node);
  }
}

void main() {
  test('UI copy and wire constants stay centralized, catalog generation stays in sync', () {
    expect(auditStrings(), isEmpty);
  });
  test('Audit distinguishes visible copy from URI, map and style tokens', () {
    final unit = parseString(
      content: '''
const route='/workspaces/123/tasks';
final map={'wire_key':'value'};
final label=Text('Save task',style:TextStyle(fontFamily:'Lexend'));
final indexed=Text(map['wire_key'] ?? '');
final failure=Failure('FORBIDDEN','Access denied');
final menu={'create': 'Create item'};
final pages=Text(['First page'][0]);
final email=plannerField('Email account',field);

''',
    ).unit;
    final literals = _Literals();
    unit.accept(literals);
    final copy = literals.nodes
        .where(isDisplayString)
        .map((n) => n.stringValue)
        .toList();
    expect(
      copy,
      containsAll([
        'Save task',
        'Access denied',
        'Create item',
        'First page',
        'Email account',
      ]),
    );
    expect(copy, isNot(contains('FORBIDDEN')));
    expect(copy, isNot(contains('wire_key')));
    expect(copy, isNot(contains('Lexend')));
    expect(copy, isNot(contains('/workspaces/123/tasks')));
  });
  test('Generated text preserves quotes, dollar signs, line breaks, and placeholders', () {
    final code = generator.generateStrings({
      '@@locale': 'vi',
      'example': 'Tên: {name}\n"giá" \$5',
      '@example': {
        'placeholders': {'name': {}},
      },
    });
    final parsed = parseString(content: code, throwIfDiagnostics: false);
    expect(parsed.errors, isEmpty);
    expect(code, contains(r'\$5'));
    expect(RegExp(r'\$\{name\}').hasMatch(code), isTrue);
    expect(AppStrings.commonCancel, 'Hủy');
  });
  test(
    'Catalog locale and keys are valid; machine failure codes are stable',
    () {
      final catalog =
          jsonDecode(File(generator.catalogPath).readAsStringSync()) as Map;
      expect(catalog['@@locale'], 'vi');
      for (final key in catalog.keys.cast<String>().where(
        (key) => !key.startsWith('@'),
      )) {
        expect(
          RegExp(r'^[a-z][a-zA-Z0-9]*$').hasMatch(key),
          isTrue,
          reason: key,
        );
        expect((catalog[key] as String).trim(), isNotEmpty, reason: key);
      }
      expect(FailureCodes.taskVersionConflict, 'TASK_VERSION_CONFLICT');
      expect(FailureCodes.userSuspended, 'USER_SUSPENDED');
    },
  );
  test('API paths preserve import, review and nested asset contracts', () {
    expect(
      ApiPaths.importJobTasks('w', 'job'),
      '/workspaces/w/imports/job/tasks',
    );
    expect(ApiPaths.taskReviews('w', 't'), '/workspaces/w/tasks/t/reviews');
    expect(
      ApiPaths.taskAssetDownloadUrl('w', 't', 'a'),
      '/workspaces/w/tasks/t/assets/a/download-url',
    );
    expect(ApiPaths.currentUser, '/users/me');
  });
}
