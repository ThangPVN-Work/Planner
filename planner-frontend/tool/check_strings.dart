import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

import 'generate_strings.dart' as generator;
import 'string_policy.dart';

class StringAudit extends RecursiveAstVisitor<void> {
  StringAudit(this.path, this.failureCodes);
  final String path;
  final Set<String> failureCodes;
  final violations = <String>[];
  final references = <String>{};
  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) => check(node);
  @override
  void visitStringInterpolation(StringInterpolation node) {
    check(node);
    node.visitChildren(this);
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    if (node.prefix.name == 'AppStrings') references.add(node.identifier.name);
    super.visitPrefixedIdentifier(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.target?.toSource() == 'AppStrings') {
      references.add(node.methodName.name);
    }
    super.visitMethodInvocation(node);
  }

  void check(StringLiteral node) {
    if (node.parent is Directive) return;
    if (!path.contains("/core/constants/") && isDisplayString(node)) {
      violations.add('$path:${node.offset}: inline display string');
    }
    if (failureCodes.contains(node.stringValue)) {
      violations.add('$path:${node.offset}: inline failure code');
    }
    final literal = node is StringInterpolation
        ? node.elements
              .map((e) => e is InterpolationString ? e.value : '{id}')
              .join()
        : node.stringValue ?? '';
    if (path.contains('/data/') &&
        RegExp(
          r'^/(auth|users|admin|github|workspace-invitations|workspaces)(/|$)',
        ).hasMatch(literal)) {
      violations.add('$path:${node.offset}: inline API resource path');
    }
  }
}

List<String> auditStrings() {
  final catalog = Map<String, Object?>.from(
    jsonDecode(File(generator.catalogPath).readAsStringSync()) as Map,
  );
  final messages = catalog.keys.where((key) => !key.startsWith('@')).toSet();
  final codeUnit = parseString(
    content: File('lib/core/error/failure_codes.dart').readAsStringSync(),
  ).unit;
  final codeVisitor = _Codes();
  codeUnit.accept(codeVisitor);
  final errors = <String>[];
  final used = <String>{};
  for (final file in Directory(
    'lib',
  ).listSync(recursive: true).whereType<File>()) {
    final path = file.path.replaceAll(r'\', '/');
    if (!path.endsWith('.dart') ||
        path.contains('/l10n/') ||
        path.endsWith('/failure_codes.dart')) {
      continue;
    }
    final unit = parseString(content: file.readAsStringSync(), path: path).unit;
    final audit = StringAudit(path, codeVisitor.values);
    unit.accept(audit);
    errors.addAll(audit.violations);
    used.addAll(audit.references);
  }
  final metadata = generator.generateWebMetadata(
    catalog,
    File("web/index.html").readAsStringSync(),
    File("web/manifest.json").readAsStringSync(),
  );
  if (metadata.html != File("web/index.html").readAsStringSync() ||
      jsonEncode(jsonDecode(metadata.manifest)) !=
          jsonEncode(
            jsonDecode(File("web/manifest.json").readAsStringSync()),
          )) {
    errors.add("Web metadata is not synchronized with the string catalog.");
  }
  final missing = used.difference(messages);
  if (missing.isNotEmpty) {
    errors.add('Missing catalog keys: ${missing.join(', ')}');
  }
  for (final key in messages) {
    final value = catalog[key];
    if (value is! String) {
      errors.add('$key must be a string');
      continue;
    }
    final metadata = catalog['@$key'] as Map?;
    final parameters =
        (metadata?['placeholders'] as Map?)?.keys.cast<String>().toSet() ?? {};
    final declared = RegExp(r'\{(p\d+)\}')
        .allMatches(value)
        .map((m) => m.group(1)!)
        .toSet();
    if (declared.difference(parameters).isNotEmpty ||
        parameters.any((p) => !value.contains('{$p}'))) {
      errors.add('$key has inconsistent placeholders');
    }
  }
  if (parseString(content: generator.generateStrings(catalog)).unit
          .toSource() !=
      parseString(content: File(generator.stringsPath).readAsStringSync()).unit
          .toSource()) {
    errors.add(
      'Generated AppStrings is stale. Run dart run tool/generate_strings.dart.',
    );
  }
  return errors;
}

class _Codes extends RecursiveAstVisitor<void> {
  final values = <String>{};
  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    values.add(node.value);
  }
}

void main() {
  final errors = auditStrings();
  if (errors.isEmpty) {
    stdout.writeln(
      'String audit passed: catalog, placeholders, UI copy, failure codes and API paths.',
    );
  } else {
    for (final error in errors) {
      stderr.writeln(error);
    }
    exitCode = 1;
  }
}
