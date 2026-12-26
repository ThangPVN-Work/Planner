import 'clock.dart';

final class SystemClock implements Clock {
  Duration _serverOffset = Duration.zero;

  @override
  DateTime nowUtc() => DateTime.now().toUtc();

  @override
  DateTime get serverNowUtc => nowUtc().add(_serverOffset);

  @override
  void updateServerTime(DateTime serverUtc) {
    _serverOffset = serverUtc.toUtc().difference(nowUtc());
  }
}
