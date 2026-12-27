part of 'workspace_board.dart';

// Use a UTC calendar date as a day number, independent of browser time zone.
DateTime _day(DateTime instant) {
  final local = instant.toUtc().add(const Duration(hours: 7));
  return DateTime.utc(local.year, local.month, local.day);
}

String _date(DateTime d) => '${d.day}/${d.month}/${d.year}';

String _hourLabel(int hour) => '${hour.toString().padLeft(2, '0')}:00';

enum ScheduleScale { day, week, month }

DateTime _scheduleFirst(
  DateTime anchor,
  ScheduleScale scale,
  int weekStartsOn,
) {
  final weekStart = weekStartsOn == 0 ? 7 : 1;
  return switch (scale) {
    ScheduleScale.day => anchor,
    ScheduleScale.week => anchor.subtract(
      Duration(days: (anchor.weekday - weekStart + 7) % 7),
    ),
    ScheduleScale.month => DateTime.utc(anchor.year, anchor.month),
  };
}

List<DateTime> _rangeDays(DateTimeRange range) {
  final start = _day(range.start);
  final end = _day(range.end);
  final count = (end.difference(start).inDays + 1).clamp(1, 31);
  return List.generate(count, (i) => start.add(Duration(days: i)));
}

List<DateTime> _scheduleDays(
  DateTime first,
  ScheduleScale scale,
  bool gantt,
  int weekStartsOn,
) {
  final effectiveScale = gantt && scale == ScheduleScale.day
      ? ScheduleScale.month
      : scale;
  final weekStart = weekStartsOn == 0 ? 7 : 1;
  final count = switch (effectiveScale) {
    ScheduleScale.day => 1,
    ScheduleScale.week => 7,
    ScheduleScale.month => DateTime.utc(first.year, first.month + 1, 0).day,
  };
  final padding = (effectiveScale != ScheduleScale.month || gantt)
      ? 0
      : (first.weekday - weekStart + 7) % 7;
  return List.generate(
    gantt || effectiveScale != ScheduleScale.month
        ? count
        : ((count + padding) / 7).ceil() * 7,
    (i) => first.add(Duration(days: i - padding)),
  );
}

String _scheduleTitle(
  DateTime first,
  List<DateTime> days,
  ScheduleScale scale,
) {
  return switch (scale) {
    ScheduleScale.day => AppStrings.tasksFormatted2(
      DateTimeFormatter.shortWeekdays[(first.weekday - 1) % 7],
      _date(first),
    ),
    ScheduleScale.week => AppStrings.tasksFormatted2(
      _date(first),
      _date(days.last),
    ),
    ScheduleScale.month => AppStrings.tasksThangNam(first.month, first.year),
  };
}

class _Schedule extends StatefulWidget {
  const _Schedule({
    required this.tasks,
    required this.gantt,
    required this.now,
    required this.open,
    required this.tint,
    required this.card,
    required this.anchor,
    required this.scale,
    required this.onAnchorChanged,
    required this.onScaleChanged,
    this.customDays,
    this.hideDesktopToolbar = false,
    this.weekStartsOn = 1,
  });
  final List<PlannerTask> tasks;
  final bool gantt;
  final bool hideDesktopToolbar;
  final int weekStartsOn;
  final DateTime now;
  final DateTime anchor;
  final ScheduleScale scale;
  final List<DateTime>? customDays;
  final ValueChanged<DateTime> onAnchorChanged;
  final ValueChanged<ScheduleScale> onScaleChanged;
  final ValueChanged<PlannerTask> open;
  final Color Function(PlannerTask) tint;
  final Widget Function(PlannerTask) card;
  @override
  State<_Schedule> createState() => _ScheduleState();
}

class _ScheduleState extends State<_Schedule> {
  DateTime get anchor => widget.anchor;
  ScheduleScale get scale => widget.scale;

  void _setAnchor(DateTime d) => widget.onAnchorChanged(d);
  void _setScale(ScheduleScale s) => widget.onScaleChanged(s);

  DateTime start(PlannerTask t) => _day(t.startAt ?? t.createdAt ?? t.dueAt);
  bool spans(PlannerTask t, DateTime day) =>
      !start(t).isAfter(day) && !_day(t.dueAt).isBefore(day);

  void shift(int delta) {
    _setAnchor(switch (scale) {
      ScheduleScale.day => anchor.add(Duration(days: delta)),
      ScheduleScale.week => anchor.add(Duration(days: 7 * delta)),
      ScheduleScale.month => DateTime.utc(anchor.year, anchor.month + delta),
    });
  }

  String _weekdayLabel(DateTime d) =>
      DateTimeFormatter.shortWeekdays[(d.weekday - 1) % 7];

  bool _isWeekend(DateTime d) =>
      d.weekday == DateTime.saturday || d.weekday == DateTime.sunday;

  Widget _googleDayHeader(
    DateTime d, {
    required bool isToday,
    bool compact = false,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _weekdayLabel(d),
          style: AppTypography.labelS.copyWith(
            fontSize: 10,
            color: isToday ? AppColors.tealDeep : AppColors.slateSecondary,
          ),
        ),
        const SizedBox(height: 3),
        Container(
          width: compact ? 24 : 28,
          height: compact ? 24 : 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isToday ? AppColors.tealPrimary : Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: Text(
            '${d.day}',
            style: AppTypography.labelM.copyWith(
              fontSize: compact ? 11 : 12,
              color: isToday ? Colors.white : AppColors.slateCharcoal,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = _day(widget.now);
    final first = _scheduleFirst(anchor, scale, widget.weekStartsOn);
    final days =
        widget.customDays ??
        _scheduleDays(first, scale, widget.gantt, widget.weekStartsOn);
    final phone = MediaQuery.sizeOf(context).width < 768;
    final headerTitle = _scheduleTitle(first, days, scale);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (phone)
          Row(
            children: [
              IconButton(
                tooltip: AppStrings.tasksTruoc,
                onPressed: () => shift(-1),
                icon: const PlannerSvgIcon(
                  PlannerAssets.iconChevronLeft,
                  size: 20,
                ),
              ),
              Expanded(
                child: Text(
                  headerTitle,
                  textAlign: TextAlign.center,
                  style: AppTypography.labelM,
                ),
              ),
              IconButton(
                tooltip: AppStrings.tasksSau,
                onPressed: () => shift(1),
                icon: const PlannerSvgIcon(
                  PlannerAssets.iconChevronRight,
                  size: 20,
                ),
              ),
              PopupMenuButton<String>(
                tooltip: AppStrings.tasksTuyChonLich,
                onSelected: (v) {
                  if (v == 'today') {
                    _setAnchor(today);
                  } else if (v == 'day') {
                    _setScale(ScheduleScale.day);
                  } else if (v == 'week') {
                    _setScale(ScheduleScale.week);
                  } else {
                    _setScale(ScheduleScale.month);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'today',
                    child: Text(AppStrings.tasksHomNay),
                  ),
                  PopupMenuItem(
                    value: 'day',
                    child: Text(AppStrings.tasksNgay),
                  ),
                  PopupMenuItem(
                    value: 'week',
                    child: Text(AppStrings.tasksTuan),
                  ),
                  PopupMenuItem(
                    value: 'month',
                    child: Text(AppStrings.tasksThang2),
                  ),
                ],
              ),
            ],
          )
        else if (!widget.hideDesktopToolbar)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              Text(headerTitle, style: AppTypography.h4),
              ChoiceChip(
                label: const Text(AppStrings.tasksNgay),
                selected: scale == ScheduleScale.day,
                onSelected: (_) => _setScale(ScheduleScale.day),
              ),
              ChoiceChip(
                label: const Text(AppStrings.tasksTuan),
                selected: scale == ScheduleScale.week,
                onSelected: (_) => _setScale(ScheduleScale.week),
              ),
              ChoiceChip(
                label: const Text(AppStrings.tasksThang2),
                selected: scale == ScheduleScale.month,
                onSelected: (_) => _setScale(ScheduleScale.month),
              ),
              OutlinedButton(
                onPressed: () => _setAnchor(today),
                child: const Text(AppStrings.tasksHomNay),
              ),
              IconButton(
                onPressed: () => shift(-1),
                icon: const PlannerSvgIcon(
                  PlannerAssets.iconChevronLeft,
                  size: 20,
                ),
              ),
              IconButton(
                onPressed: () => shift(1),
                icon: const PlannerSvgIcon(
                  PlannerAssets.iconChevronRight,
                  size: 20,
                ),
              ),
            ],
          ),
        if (phone && widget.gantt)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(AppStrings.tasksVuotNgangDeXemMocThoiGian),
          ),
        const SizedBox(height: 12),
        if (phone && !widget.gantt) ...[
          if (scale != ScheduleScale.day) ...[
            SizedBox(
              height: scale == ScheduleScale.week ? 84 : 250,
              child: Column(
                children: [
                  Row(
                    children: [
                      for (final index in List.generate(
                        7,
                        (i) => (i + (widget.weekStartsOn == 0 ? 6 : 0)) % 7,
                      ))
                        Expanded(
                          child: Center(
                            child: Text(
                              DateTimeFormatter.shortWeekdays[index],
                              style: AppTypography.labelS,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Column(
                      children: [
                        for (int row = 0; row < days.length ~/ 7; row++)
                          Expanded(
                            child: Row(
                              children: [
                                for (int column = 0; column < 7; column++)
                                  Expanded(
                                    child: LayoutBuilder(
                                      builder: (_, box) {
                                        final day = days[row * 7 + column];
                                        return InkWell(
                                          onTap: () => _setAnchor(day),
                                          child: Container(
                                            margin: const EdgeInsets.all(2),
                                            decoration: BoxDecoration(
                                              color: anchor == day
                                                  ? AppColors.tealPrimary
                                                  : day == today
                                                  ? AppColors.tealBadgeBg
                                                  : null,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Center(
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    '${day.day}',
                                                    style: AppTypography.bodyS
                                                        .copyWith(
                                                          color: anchor == day
                                                              ? Colors.white
                                                              : day.month ==
                                                                    first.month
                                                              ? AppColors
                                                                    .slateCharcoal
                                                              : AppColors
                                                                    .slateMuted,
                                                        ),
                                                  ),
                                                  if (box.maxHeight > 24 &&
                                                      widget.tasks.any(
                                                        (task) =>
                                                            spans(task, day),
                                                      ))
                                                    const Text(
                                                      AppStrings
                                                          .tasksFormatted3,
                                                      style: TextStyle(
                                                        height: 0.5,
                                                        color:
                                                            AppColors.tealDeep,
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          Text(
            AppStrings.tasksCongViecNgay(_date(anchor)),
            style: AppTypography.labelM,
          ),
          ListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              if (!widget.tasks.any((t) => spans(t, anchor)))
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(AppStrings.tasksKhongCoCongViecTrongNgayNay),
                ),
              for (final task in widget.tasks.where((t) => spans(t, anchor)))
                widget.card(task),
            ],
          ),
        ] else
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                final minWidth = widget.gantt
                    ? switch (scale) {
                        ScheduleScale.day => 980.0,
                        ScheduleScale.week => 980.0,
                        ScheduleScale.month => 1280.0,
                      }
                    : (scale == ScheduleScale.month ? 980.0 : 860.0);
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: box.maxWidth.clamp(minWidth, double.infinity),
                    child: widget.gantt
                        ? _buildGanttGrid(days, today)
                        : _buildCalendarGrid(days, first, today),
                  ),
                );
              },
            ),
          ),
        const SizedBox(height: 6),
        const Text(
          AppStrings.tasksTheoNgayBatDauVaDeadlineGio,
          style: TextStyle(fontSize: 12, color: AppColors.slateSecondary),
        ),
      ],
    );
    return phone && !widget.gantt
        ? SingleChildScrollView(child: content)
        : content;
  }

  Widget _buildGanttGrid(List<DateTime> days, DateTime today) {
    final visibleTasks = widget.tasks
        .where((t) => days.any((d) => spans(t, d)))
        .toList();
    final emptyRows = visibleTasks.isEmpty ? 6 : 0;
    final todayIdx = days.indexOf(today);

    return LayoutBuilder(
      builder: (context, constraints) {
        const labelWidth = 240.0;
        final gridWidth = (constraints.maxWidth - labelWidth - 2.0).clamp(
          420.0,
          double.infinity,
        );
        final colWidth = gridWidth / days.length;

        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.warmDivider),
            borderRadius: BorderRadius.circular(10),
          ),
          clipBehavior: Clip.antiAlias,
          child: ListView(
            children: [
              Container(
                decoration: const BoxDecoration(
                  color: AppColors.canvasWarm,
                  border: Border(
                    bottom: BorderSide(color: AppColors.warmDivider),
                  ),
                ),
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    const SizedBox(
                      width: labelWidth,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          AppStrings.graphCongViec,
                          style: AppTypography.labelM,
                        ),
                      ),
                    ),
                    for (final d in days)
                      SizedBox(
                        width: colWidth,
                        child: Container(
                          decoration: BoxDecoration(
                            color: d == today
                                ? AppColors.tealBadgeBg.withValues(alpha: 0.45)
                                : null,
                            border: const Border(
                              left: BorderSide(color: AppColors.warmDivider),
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          alignment: Alignment.center,
                          child: _googleDayHeader(
                            d,
                            isToday: d == today,
                            compact: days.length > 10,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              for (final t in visibleTasks)
                _buildGanttTaskRow(
                  t,
                  days: days,
                  today: today,
                  todayIdx: todayIdx,
                  labelWidth: labelWidth,
                  colWidth: colWidth,
                  gridWidth: gridWidth,
                ),
              for (int r = 0; r < emptyRows; r++)
                Container(
                  height: 44,
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: AppColors.warmDivider),
                    ),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: labelWidth,
                        child: r == 0
                            ? Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Text(
                                  AppStrings.tasksChuaCoCongViec,
                                  style: AppTypography.bodyS.copyWith(
                                    color: AppColors.slateMuted,
                                  ),
                                ),
                              )
                            : null,
                      ),
                      SizedBox(
                        width: gridWidth,
                        child: Stack(
                          children: [
                            Row(
                              children: [
                                for (final d in days)
                                  SizedBox(
                                    width: colWidth,
                                    height: 44,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: d == today
                                            ? AppColors.tealBadgeBg.withValues(
                                                alpha: 0.25,
                                              )
                                            : _isWeekend(d)
                                            ? AppColors.canvasWarm.withValues(
                                                alpha: 0.5,
                                              )
                                            : null,
                                        border: const Border(
                                          left: BorderSide(
                                            color: AppColors.warmDivider,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            if (todayIdx >= 0)
                              Positioned(
                                left: (todayIdx + 0.5) * colWidth,
                                top: 0,
                                bottom: 0,
                                child: Container(
                                  width: 1.5,
                                  color: AppColors.coralDark.withValues(
                                    alpha: 0.5,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildGanttTaskRow(
    PlannerTask t, {
    required List<DateTime> days,
    required DateTime today,
    required int todayIdx,
    required double labelWidth,
    required double colWidth,
    required double gridWidth,
  }) {
    final s = start(t);
    final e = _day(t.dueAt);
    final firstDay = days.first;
    final lastDay = days.last;
    final clampedStart = s.isBefore(firstDay) ? firstDay : s;
    final clampedEnd = e.isAfter(lastDay) ? lastDay : e;
    final startIdx = clampedStart
        .difference(firstDay)
        .inDays
        .clamp(0, days.length - 1);
    final endIdx = clampedEnd
        .difference(firstDay)
        .inDays
        .clamp(startIdx, days.length - 1);
    final spanCount = (endIdx - startIdx) + 1;
    final barColor = t.status == TaskStatus.done
        ? AppColors.successDark
        : t.isOverdueAt(widget.now)
        ? AppColors.coralSecondary
        : AppColors.tealPrimary;
    final textColor = t.status == TaskStatus.done || t.isOverdueAt(widget.now)
        ? Colors.white
        : AppColors.slateCharcoal;

    return InkWell(
      onTap: () => widget.open(t),
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: widget.tint(t).withValues(alpha: 0.28),
          border: const Border(
            bottom: BorderSide(color: AppColors.warmDivider),
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: labelWidth,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  AppStrings.tasksFormatted4(t.key, t.title),
                  style: AppTypography.bodyS,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            SizedBox(
              width: gridWidth,
              child: Stack(
                children: [
                  Row(
                    children: [
                      for (final d in days)
                        SizedBox(
                          width: colWidth,
                          height: 44,
                          child: Container(
                            decoration: BoxDecoration(
                              color: d == today
                                  ? AppColors.tealBadgeBg.withValues(
                                      alpha: 0.25,
                                    )
                                  : _isWeekend(d)
                                  ? AppColors.canvasWarm.withValues(alpha: 0.45)
                                  : null,
                              border: const Border(
                                left: BorderSide(color: AppColors.warmDivider),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (todayIdx >= 0)
                    Positioned(
                      left: (todayIdx + 0.5) * colWidth,
                      top: 0,
                      bottom: 0,
                      child: Container(
                        width: 1.5,
                        color: AppColors.coralDark.withValues(alpha: 0.5),
                      ),
                    ),
                  Positioned(
                    left: startIdx * colWidth + 3,
                    width: (spanCount * colWidth - 6).clamp(18.0, gridWidth),
                    top: 9,
                    height: 26,
                    child: Tooltip(
                      message: AppStrings.tasksFormatted5(
                        t.title,
                        _date(s),
                        _date(e),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        alignment: Alignment.centerLeft,
                        decoration: BoxDecoration(
                          color: barColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          t.title,
                          style: AppTypography.labelS.copyWith(
                            color: textColor,
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendarGrid(
    List<DateTime> days,
    DateTime first,
    DateTime today,
  ) {
    if (scale == ScheduleScale.day) {
      final d = days.first;
      final dayTasks = widget.tasks.where((t) => spans(t, d)).toList();
      final hours = List.generate(12, (i) => i * 2);
      return Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.warmDivider),
          borderRadius: BorderRadius.circular(10),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListView(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                color: AppColors.canvasWarm,
                border: Border(
                  bottom: BorderSide(color: AppColors.warmDivider),
                ),
              ),
              child: Row(
                children: [
                  _googleDayHeader(d, isToday: d == today),
                  const SizedBox(width: 12),
                  Text(
                    AppStrings.tasksCongViecNgay(_date(d)),
                    style: AppTypography.labelM,
                  ),
                ],
              ),
            ),
            if (dayTasks.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in dayTasks)
                      SizedBox(width: 280, child: widget.card(t)),
                  ],
                ),
              ),
            for (final h in hours)
              Container(
                height: 44,
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: AppColors.warmDivider),
                  ),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 72,
                      child: Center(
                        child: Text(_hourLabel(h), style: AppTypography.labelS),
                      ),
                    ),
                    Expanded(
                      child: Container(
                        decoration: const BoxDecoration(
                          border: Border(
                            left: BorderSide(color: AppColors.warmDivider),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.warmDivider),
        borderRadius: BorderRadius.circular(10),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListView(
        children: [
          Container(
            color: AppColors.canvasWarm,
            child: Row(
              children: [
                if (scale == ScheduleScale.week)
                  for (final d in days)
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: d == today
                              ? AppColors.tealBadgeBg.withValues(alpha: 0.45)
                              : null,
                          border: const Border(
                            left: BorderSide(color: AppColors.warmDivider),
                            bottom: BorderSide(color: AppColors.warmDivider),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: _googleDayHeader(d, isToday: d == today),
                      ),
                    )
                else
                  for (final title in List.generate(
                    7,
                    (i) =>
                        DateTimeFormatter.shortWeekdays[(i +
                                (widget.weekStartsOn == 0 ? 6 : 0)) %
                            7],
                  ))
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: AppColors.warmDivider),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(title, style: AppTypography.labelM),
                      ),
                    ),
              ],
            ),
          ),
          for (int i = 0; i < days.length; i += 7)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final day in days.skip(i).take(7))
                  Expanded(child: cell(day, today)),
              ],
            ),
        ],
      ),
    );
  }

  Widget cell(DateTime d, DateTime today) {
    final tasks = widget.tasks.where((t) => spans(t, d)).toList();
    final isWeek = scale == ScheduleScale.week;
    final isToday = d == today;
    return Container(
      constraints: BoxConstraints(minHeight: isWeek ? 320 : 132),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: isToday
            ? AppColors.tealBadgeBg.withValues(alpha: 0.35)
            : (!isWeek && d.month != anchor.month)
            ? AppColors.canvasWarm
            : AppColors.surface,
        border: Border.all(color: AppColors.warmDivider, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!isWeek)
            Align(
              alignment: Alignment.topLeft,
              child: Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isToday ? AppColors.tealPrimary : Colors.transparent,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${d.day}',
                  style: AppTypography.labelM.copyWith(
                    color: isToday
                        ? Colors.white
                        : d.month == anchor.month
                        ? AppColors.slateCharcoal
                        : AppColors.slateMuted,
                  ),
                ),
              ),
            ),
          if (isWeek) ...[
            Text(
              AppStrings.graphCongViec2(tasks.length),
              style: AppTypography.labelS,
            ),
            const SizedBox(height: 6),
            for (final t in tasks) widget.card(t),
          ] else ...[
            for (final t in tasks.take(2))
              InkWell(
                onTap: () => widget.open(t),
                child: Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: widget.tint(t),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    AppStrings.formatSeparatedPair(t.key, t.title),
                    style: AppTypography.labelS,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            if (tasks.length > 2)
              InkWell(
                onTap: () {
                  _setAnchor(d);
                  _setScale(ScheduleScale.week);
                },
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    AppStrings.tasksXemThemTask(tasks.length - 2),
                    style: AppTypography.bodyS,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
