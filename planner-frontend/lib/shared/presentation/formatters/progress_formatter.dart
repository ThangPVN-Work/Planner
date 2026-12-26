abstract final class ProgressFormatter {
  static String percent(int value) => '${value.clamp(0, 100)}%';

  static double ratio(int value) => value.clamp(0, 100) / 100.0;

  static String byteSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    final kb = bytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    final mb = kb / 1024;
    return '${mb.toStringAsFixed(2)} MB';
  }
}
