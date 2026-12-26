import 'dart:math';

final class RequestContext {
  RequestContext._();

  static final Random _random = Random();

  static String nextCorrelationId() {
    final timestamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final suffix = _random.nextInt(0xFFFFFF).toRadixString(36).padLeft(4, '0');
    return 'pln-$timestamp-$suffix';
  }
}
