import 'package:flutter_test/flutter_test.dart';
import 'package:planner_frontend/features/tasks/domain/task_label_parser.dart';

void main() {
  group('parseTaskLabels', () {
    test('parses space-separated hashtags like #auth #dev', () {
      expect(parseTaskLabels('#auth #dev'), equals(['auth', 'dev']));
      expect(
        parseTaskLabels('  #auth   #dev   #ui-ux  '),
        equals(['auth', 'dev', 'ui-ux']),
      );
    });

    test('parses adjacent hashtags and deduplicates', () {
      expect(parseTaskLabels('#auth#dev #auth'), equals(['auth', 'dev']));
    });

    test('supports hashtags with commas and legacy comma-separated input', () {
      expect(parseTaskLabels('#auth, #dev'), equals(['auth', 'dev']));
      expect(parseTaskLabels('auth, dev, auth'), equals(['auth', 'dev']));
    });

    test('returns empty list for empty or bare # input', () {
      expect(parseTaskLabels(''), isEmpty);
      expect(parseTaskLabels('   #   ##  '), isEmpty);
    });
  });

  group('formatTaskHashtags', () {
    test('formats labels as space-separated hashtags', () {
      expect(formatTaskHashtags(['auth', 'dev']), '#auth #dev');
      expect(formatTaskHashtags(['#auth', 'dev', 'auth']), '#auth #dev');
      expect(formatTaskHashtags(const []), '');
    });
  });

  group('normalizeSingleTaskLabel', () {
    test('strips leading hashes and trims whitespace', () {
      expect(normalizeSingleTaskLabel('  ##auth  '), 'auth');
      expect(kMaxTaskLabels, 20);
      expect(kMaxTaskLabelLength, 48);
    });
  });
}
