import 'package:planner_frontend/core/l10n/app_strings.dart';

abstract final class DateTimeFormatter {
  static const List<String> _shortMonths = [
    AppStrings.month1Short,
    AppStrings.month2Short,
    AppStrings.month3Short,
    AppStrings.month4Short,
    AppStrings.month5Short,
    AppStrings.month6Short,
    AppStrings.month7Short,
    AppStrings.month8Short,
    AppStrings.month9Short,
    AppStrings.month10Short,
    AppStrings.month11Short,
    AppStrings.month12Short,
  ];

  static const shortWeekdays = [
    AppStrings.weekday1Short,
    AppStrings.weekday2Short,
    AppStrings.weekday3Short,
    AppStrings.weekday4Short,
    AppStrings.weekday5Short,
    AppStrings.weekday6Short,
    AppStrings.weekday7Short,
  ];

  /// e.g. `24 Nov` (used on Kanban cards in Figma)
  static String shortDayMonth(DateTime dateTime) {
    final local = dateTime.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    return '$day ${_shortMonths[local.month - 1]}';
  }

  /// e.g. `24 Nov 2026` (used in Hierarchical List & Task Detail in Figma)
  static String dayMonthYear(DateTime dateTime) {
    final local = dateTime.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    return '$day ${_shortMonths[local.month - 1]} ${local.year}';
  }

  /// e.g. `21 Nov 09:30` (used in Stage Logs in Figma)
  static String stageLogTimestamp(DateTime dateTime) {
    final local = dateTime.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$day ${_shortMonths[local.month - 1]} $hh:$mm';
  }

  /// e.g. `01/10/2026` (used in Member rows in Figma)
  static String slashDate(DateTime dateTime) {
    final local = dateTime.toLocal();
    final dd = local.day.toString().padLeft(2, '0');
    final mm = local.month.toString().padLeft(2, '0');
    return '$dd/$mm/${local.year}';
  }
}
