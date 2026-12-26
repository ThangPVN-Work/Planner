import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';

const catalogPath = 'lib/core/l10n/app_vi.arb';
const stringsPath = 'lib/core/l10n/app_strings.dart';
const stringsImport =
    "import 'package:planner_frontend/core/l10n/app_strings.dart';";

String quoteDart(String value) => jsonEncode(value).replaceAll(r'$', r'\$');

String generateStrings(Map<String, Object?> catalog) {
  final buffer =
      StringBuffer(
          '// GENERATED CODE - DO NOT EDIT.\n// ignore_for_file: unnecessary_brace_in_string_interps\n',
        )
        ..writeln(
          '// Source: $catalogPath. Run dart run tool/generate_strings.dart.',
        )
        ..writeln(
          '// Vietnamese display strings; wire values belong to domain contracts.',
        )
        ..writeln('abstract final class AppStrings {');
  final keys = catalog.keys.where((key) => !key.startsWith('@')).toList()
    ..sort();
  for (final key in keys) {
    final message = catalog[key] as String;
    final metadata = catalog['@$key'] as Map?;
    final placeholders =
        (metadata?['placeholders'] as Map?)?.keys.cast<String>().toList() ??
        <String>[];
    if (placeholders.isEmpty) {
      buffer.writeln('  static const $key = ${quoteDart(message)};');
    } else {
      var literal = quoteDart(message);
      for (final parameter in placeholders) {
        literal = literal.replaceAll(
          '{$parameter}',
          r'$'
              '{$parameter}',
        );
      }
      final parameters = placeholders.map((p) => 'Object? $p').join(', ');
      buffer.writeln('  static String $key($parameters) => $literal;');
    }
  }
  buffer.writeln('}');
  return buffer.toString();
}

({String html, String manifest}) generateWebMetadata(
  Map<String, Object?> catalog,
  String html,
  String manifestSource,
) {
  final escape = const HtmlEscape(HtmlEscapeMode.attribute);
  final name = catalog['appName'] as String;
  final title = catalog['appPlannerSprintDevPlatform'] as String;
  final description = catalog['webDescription'] as String;
  final manifestDescription = catalog['pwaDescription'] as String;
  final output = html
      .replaceFirst(
        RegExp(r'<html lang="[^"]*">'),
        '<html lang="${escape.convert(catalog['@@locale'] as String)}">',
      )
      .replaceFirst(
        RegExp(r'<title>[^<]*</title>'),
        '<title>${escape.convert(title)}</title>',
      )
      .replaceFirstMapped(
        RegExp(r'(<meta name="description" content=")[^"]*(">)'),
        (m) => m[1]! + escape.convert(description) + m[2]!,
      )
      .replaceFirstMapped(
        RegExp(r'(<meta name="apple-mobile-web-app-title" content=")[^"]*(">)'),
        (m) => m[1]! + escape.convert(name) + m[2]!,
      );
  final manifest = Map<String, Object?>.from(jsonDecode(manifestSource) as Map);
  manifest['name'] = title;
  manifest['short_name'] = name;
  manifest['description'] = manifestDescription;
  return (
    html: output,
    manifest: '${const JsonEncoder.withIndent('  ').convert(manifest)}\n',
  );
}

void main(List<String> args) {
  final catalog = Map<String, Object?>.from(
    jsonDecode(File(catalogPath).readAsStringSync()) as Map,
  );
  final generated = generateStrings(catalog);
  final html = File("web/index.html"), manifest = File("web/manifest.json");
  final metadata = generateWebMetadata(
    catalog,
    html.readAsStringSync(),
    manifest.readAsStringSync(),
  );
  if (args.contains('--check')) {
    if (metadata.html != html.readAsStringSync() ||
        jsonEncode(jsonDecode(metadata.manifest)) !=
            jsonEncode(jsonDecode(manifest.readAsStringSync()))) {
      stderr.writeln(
        'Web metadata does not match app_vi.arb. Regenerate strings.',
      );
      exitCode = 1;
    }
    final existing = File(stringsPath);
    if (!existing.existsSync() ||
        parseString(content: existing.readAsStringSync()).unit.toSource() !=
            parseString(content: generated).unit.toSource()) {
      stderr.writeln(
        'AppStrings does not match app_vi.arb. Run dart run tool/generate_strings.dart, then dart format lib.',
      );
      exitCode = 1;
    }
    return;
  }
  html.writeAsStringSync(metadata.html);
  manifest.writeAsStringSync(metadata.manifest);
  File(stringsPath)
    ..createSync(recursive: true)
    ..writeAsStringSync(generated);
}
