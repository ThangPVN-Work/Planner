import 'package:flutter/foundation.dart';

final class AppLogger {
  const AppLogger();

  static final RegExp _sensitivePattern = RegExp(
    r'(Bearer\s+[A-Za-z0-9._\-]+|token=[^&\s#]+|X-Amz-Signature=[^&\s]+)',
    caseSensitive: false,
  );

  String scrub(String raw) => raw.replaceAll(_sensitivePattern, '[REDACTED]');

  void info(String message) {
    if (kDebugMode) {
      debugPrint('[Planner] ${scrub(message)}');
    }
  }

  void warn(String message) {
    if (kDebugMode) {
      debugPrint('[Planner:WARN] ${scrub(message)}');
    }
  }

  void error(String message, [Object? error]) {
    if (kDebugMode) {
      final suffix = error == null ? '' : ' (${scrub(error.toString())})';
      debugPrint('[Planner:ERROR] ${scrub(message)}$suffix');
    }
  }
}
