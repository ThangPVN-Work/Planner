/// Backend-aligned task label constraints.
const int kMaxTaskLabels = 20;
const int kMaxTaskLabelLength = 48;

/// Strips leading `#` characters and outer whitespace from a single label.
String normalizeSingleTaskLabel(String raw) =>
    raw.trim().replaceFirst(RegExp(r'^#+'), '').trim();

/// Parses task labels typed in hashtag format (e.g. `#auth #dev`)
/// while remaining backwards-compatible with legacy comma-separated values.
List<String> parseTaskLabels(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return const <String>[];

  final seen = <String>{};
  final result = <String>[];

  void addToken(String token) {
    final cleaned = normalizeSingleTaskLabel(token);
    if (cleaned.isEmpty || !seen.add(cleaned)) return;
    result.add(cleaned);
  }

  final parts = trimmed.contains('#')
      ? trimmed.split(RegExp(r'(?=#)|[\s,]+'))
      : trimmed.split(',');
  for (final part in parts) {
    addToken(part);
  }
  return result;
}

/// Formats stored label names into hashtag format (e.g. `#auth #dev`).
String formatTaskHashtags(Iterable<String> labels) => labels
    .map(normalizeSingleTaskLabel)
    .where((label) => label.isNotEmpty)
    .toSet()
    .map((label) => '#$label')
    .join(' ');
