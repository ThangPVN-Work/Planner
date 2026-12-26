import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Domain layer has zero imports of Flutter, Dio, Firebase, or Material UI',
    () {
      final libDir = Directory('lib');
      expect(libDir.existsSync(), isTrue);

      final domainFiles = libDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .where((f) => f.path.replaceAll('\\', '/').contains('/domain/'))
          .toList();

      expect(domainFiles, isNotEmpty);

      const forbiddenImports = <String>[
        'package:flutter/',
        'package:material_ui/',
        'package:flutter_riverpod/',
        'package:dio/',
        'package:firebase_core/',
        'package:firebase_auth/',
        'package:google_sign_in/',
      ];

      for (final file in domainFiles) {
        final content = file.readAsStringSync();
        for (final forbidden in forbiddenImports) {
          expect(
            content.contains(forbidden),
            isFalse,
            reason: 'Domain file ${file.path} must not import $forbidden',
          );
        }
      }
    },
  );

  test('Presentation Views never import Dio or Data repository implementations', () {
    final viewFiles = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where(
          (f) => f.path.replaceAll('\\', '/').contains('/presentation/views/'),
        )
        .toList();

    expect(viewFiles, isNotEmpty);

    for (final file in viewFiles) {
      final content = file.readAsStringSync();
      expect(
        content.contains('package:dio/'),
        isFalse,
        reason: 'View ${file.path} must not import Dio directly.',
      );
      expect(
        RegExp(r'\.(read|watch)\s*\(\s*\w*RepositoryProvider')
            .hasMatch(content),
        isFalse,
        reason:
            'View ${file.path} must call a ViewModel instead of a repository provider.',
      );
      expect(
        content.contains('/data/'),
        isFalse,
        reason: 'View ${file.path} must not import data layer directly.',
      );
    }
  });
}
