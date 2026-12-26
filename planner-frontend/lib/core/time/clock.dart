abstract interface class Clock {
  DateTime nowUtc();
  DateTime get serverNowUtc;
  void updateServerTime(DateTime serverUtc);
}
