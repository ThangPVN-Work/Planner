part of 'workspace_board.dart';

// Use a UTC calendar date as a day number, independent of browser time zone.
DateTime _day(DateTime instant) {
  final local = instant.toUtc().add(const Duration(hours: 7));
  return DateTime.utc(local.year, local.month, local.day);
}

String _date(DateTime d) => '${d.day}/${d.month}/${d.year}';

class _Schedule extends StatefulWidget {
  const _Schedule({
    required this.tasks,
    required this.gantt,
    required this.now,
    required this.open,
    required this.tint,
    required this.card,
    this.weekStartsOn = 1,
  });
  final List<PlannerTask> tasks;
  final bool gantt;
  final int weekStartsOn;
  final DateTime now;
  final ValueChanged<PlannerTask> open;
  final Color Function(PlannerTask) tint;
  final Widget Function(PlannerTask) card;
  @override
  State<_Schedule> createState() => _ScheduleState();
}

class _ScheduleState extends State<_Schedule> {
  late DateTime anchor = _day(widget.now);
  bool week = false;
  DateTime start(PlannerTask t) => _day(t.startAt ?? t.createdAt ?? t.dueAt);
  bool spans(PlannerTask t, DateTime day) =>
      !start(t).isAfter(day) && !_day(t.dueAt).isBefore(day);
  void shift(int delta) => setState(
    () => anchor = week
        ? anchor.add(Duration(days: 7 * delta))
        : DateTime.utc(anchor.year, anchor.month + delta),
  );
  @override
  Widget build(BuildContext context) {
    final weekStart = widget.weekStartsOn == 0 ? 7 : 1;
    final first = week
        ? anchor.subtract(Duration(days: (anchor.weekday - weekStart + 7) % 7))
        : DateTime.utc(anchor.year, anchor.month);
    final count = week ? 7 : DateTime.utc(first.year, first.month + 1, 0).day;
    final padding = week || widget.gantt
        ? 0
        : (first.weekday - weekStart + 7) % 7;
    final days = List.generate(
      widget.gantt ? count : ((count + padding) / 7).ceil() * 7,
      (i) => first.add(Duration(days: i - padding)),
    );
    final phone = MediaQuery.sizeOf(context).width < 768;
    final content = Column(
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
                  week
                      ? AppStrings.tasksFormatted2(
                          _date(first),
                          _date(days.last),
                        )
                      : AppStrings.tasksThang(first.month, first.year),
                  textAlign: TextAlign.center,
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
                onSelected: (v) => setState(() {
                  if (v == 'today') {
                    anchor = _day(widget.now);
                  } else {
                    week = v == 'week';
                  }
                }),
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'today',
                    child: Text(AppStrings.tasksHomNay),
                  ),
                  const PopupMenuItem(
                    value: 'month',
                    child: Text(AppStrings.tasksThang2),
                  ),
                  const PopupMenuItem(
                    value: 'week',
                    child: Text(AppStrings.tasksTuan),
                  ),
                ],
              ),
            ],
          )
        else
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              Text(
                week
                    ? AppStrings.tasksFormatted2(_date(first), _date(days.last))
                    : AppStrings.tasksThangNam(first.month, first.year),
                style: AppTypography.h4,
              ),
              ChoiceChip(
                label: Text(
                  widget.gantt ? AppStrings.tasksNgay : AppStrings.tasksThang2,
                ),
                selected: !week,
                onSelected: (_) => setState(() => week = false),
              ),
              ChoiceChip(
                label: const Text(AppStrings.tasksTuan),
                selected: week,
                onSelected: (_) => setState(() => week = true),
              ),
              OutlinedButton(
                onPressed: () => setState(() => anchor = _day(widget.now)),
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
          SizedBox(
            height: week ? 84 : 250,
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
                                        onTap: () =>
                                            setState(() => anchor = day),
                                        child: Container(
                                          margin: const EdgeInsets.all(2),
                                          decoration: BoxDecoration(
                                            color: anchor == day
                                                ? AppColors.tealPrimary
                                                : null,
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: Center(
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  "${day.day}",
                                                  style: AppTypography.bodyS
                                                      .copyWith(
                                                        color:
                                                            day.month ==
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
                                                    AppStrings.tasksFormatted3,
                                                    style: TextStyle(
                                                      height: 0.5,
                                                      color: AppColors.tealDeep,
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
              builder: (context, box) => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: box.maxWidth.clamp(
                    week ? 1190.0 : 980.0,
                    double.infinity,
                  ),
                  child: ListView(
                    children: [
                      if (widget.gantt) ...[
                        Row(
                          children: [
                            const SizedBox(
                              width: 260,
                              child: Text(AppStrings.graphCongViec),
                            ),
                            for (final d in days)
                              Expanded(
                                child: ColoredBox(
                                  color: d == _day(widget.now)
                                      ? AppColors.tealPrimary
                                      : AppColors.canvasWarm,
                                  child: Center(child: Text('${d.day}')),
                                ),
                              ),
                          ],
                        ),
                        for (final t in widget.tasks.where(
                          (t) => days.any((d) => spans(t, d)),
                        ))
                          InkWell(
                            onTap: () => widget.open(t),
                            child: Container(
                              height: 44,
                              color: widget.tint(t),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 260,
                                    child: Text(
                                      AppStrings.tasksFormatted4(
                                        t.key,
                                        t.title,
                                      ),
                                      style: AppTypography.bodyS,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  for (final d in days)
                                    Expanded(
                                      child: Container(
                                        decoration: const BoxDecoration(
                                          border: Border(
                                            left: BorderSide(
                                              color: AppColors.warmDivider,
                                            ),
                                          ),
                                        ),
                                        alignment: Alignment.center,
                                        child: spans(t, d)
                                            ? Tooltip(
                                                message:
                                                    AppStrings.tasksFormatted5(
                                                      t.title,
                                                      _date(start(t)),
                                                      _date(_day(t.dueAt)),
                                                    ),
                                                child: Container(
                                                  height: 22,
                                                  color:
                                                      t.status ==
                                                          TaskStatus.done
                                                      ? AppColors.successDark
                                                      : t.isOverdueAt(
                                                          widget.now,
                                                        )
                                                      ? AppColors.coralSecondary
                                                      : AppColors.tealPrimary,
                                                ),
                                              )
                                            : null,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                      ] else ...[
                        Row(
                          children: [
                            for (final title in List.generate(
                              7,
                              (i) =>
                                  DateTimeFormatter.shortWeekdays[(i +
                                          (widget.weekStartsOn == 0 ? 6 : 0)) %
                                      7],
                            ))
                              Expanded(
                                child: Container(
                                  color: AppColors.canvasWarm,
                                  padding: const EdgeInsets.all(8),
                                  child: Text(title),
                                ),
                              ),
                          ],
                        ),
                        for (int i = 0; i < days.length; i += 7)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final day in days.skip(i).take(7))
                                Expanded(child: cell(day)),
                            ],
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        const Text(AppStrings.tasksTheoNgayBatDauVaDeadlineGio),
      ],
    );
    return phone && !widget.gantt
        ? SingleChildScrollView(child: content)
        : content;
  }

  Widget cell(DateTime d) {
    final tasks = widget.tasks.where((t) => spans(t, d)).toList();
    return Container(
      height: week ? null : 124,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: d == _day(widget.now)
            ? AppColors.tealBadgeBg
            : (!week && d.month != anchor.month)
            ? AppColors.canvasWarm
            : AppColors.surface,
        border: Border.all(color: AppColors.warmDivider, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(week ? _date(d) : '${d.day}', style: AppTypography.labelM),
          if (week) ...[
            Text(AppStrings.graphCongViec2(tasks.length)),
            for (final t in tasks) widget.card(t),
          ] else ...[
            for (final t in tasks.take(2))
              InkWell(
                onTap: () => widget.open(t),
                child: Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.all(4),
                  color: widget.tint(t),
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
                onTap: () => setState(() {
                  anchor = d;
                  week = true;
                }),
                child: Text(
                  AppStrings.tasksXemThemTask(tasks.length - 2),
                  style: AppTypography.bodyS,
                ),
              ),
          ],
        ],
      ),
    );
  }
}
