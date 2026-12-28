import 'package:albert/features/profile/presentation/getx/profile_controller.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Shows a single-month calendar range picker with left/right month navigation.
Future<DateTimeRange?> showMonthRangePicker({
  required BuildContext context,
  required DateTime firstDate,
  required DateTime lastDate,
  DateTimeRange? initialDateRange,
}) {
  return showDialog<DateTimeRange>(
    context: context,
    builder: (_) => _MonthRangePickerDialog(
      firstDate: firstDate,
      lastDate: lastDate,
      initialDateRange: initialDateRange,
    ),
  );
}

class _MonthRangePickerDialog extends StatefulWidget {
  const _MonthRangePickerDialog({
    required this.firstDate,
    required this.lastDate,
    this.initialDateRange,
  });

  final DateTime firstDate;
  final DateTime lastDate;
  final DateTimeRange? initialDateRange;

  @override
  State<_MonthRangePickerDialog> createState() =>
      _MonthRangePickerDialogState();
}

class _MonthRangePickerDialogState extends State<_MonthRangePickerDialog> {
  static const _monthsEn = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const _monthsPt = [
    'Janeiro',
    'Fevereiro',
    'Março',
    'Abril',
    'Maio',
    'Junho',
    'Julho',
    'Agosto',
    'Setembro',
    'Outubro',
    'Novembro',
    'Dezembro',
  ];
  static const _weekdaysEn = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
  static const _weekdaysPt = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];

  late DateTime _visibleMonth;
  DateTime? _start;
  DateTime? _end;

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  void initState() {
    super.initState();
    _start = widget.initialDateRange != null
        ? _dateOnly(widget.initialDateRange!.start)
        : null;
    _end = widget.initialDateRange != null
        ? _dateOnly(widget.initialDateRange!.end)
        : null;
    final anchor = _end ?? widget.lastDate;
    _visibleMonth = DateTime(anchor.year, anchor.month);
  }

  bool get _canGoPrev => _visibleMonth
      .isAfter(DateTime(widget.firstDate.year, widget.firstDate.month));
  bool get _canGoNext => _visibleMonth
      .isBefore(DateTime(widget.lastDate.year, widget.lastDate.month));

  void _changeMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    });
  }

  void _onDayTap(DateTime day) {
    setState(() {
      if (_start == null || _end != null) {
        _start = day;
        _end = null;
      } else if (day.isBefore(_start!)) {
        _start = day;
      } else {
        _end = day;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isPt = Get.isRegistered<ProfileController>()
        ? ProfileController.to.language.value != 'en'
        : (Get.locale?.languageCode ?? 'pt') != 'en';
    final months = isPt ? _monthsPt : _monthsEn;
    final weekdays = isPt ? _weekdaysPt : _weekdaysEn;
    final textColor = AppColors.textPrimary(context);
    final mutedColor = AppColors.textMuted(context);
    final accentColor = AppColors.accentText(context);
    final daysInMonth =
        DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;
    final leading = DateTime(_visibleMonth.year, _visibleMonth.month, 1)
            .weekday %
        7; // Sunday-first
    final first = _dateOnly(widget.firstDate);
    final last = _dateOnly(widget.lastDate);

    final cells = <Widget>[
      for (int i = 0; i < leading; i++) const SizedBox.shrink(),
      for (int d = 1; d <= daysInMonth; d++)
        _buildDay(
          context,
          DateTime(_visibleMonth.year, _visibleMonth.month, d),
          first,
          last,
          textColor,
          mutedColor,
        ),
    ];

    return Dialog(
      backgroundColor: Theme.of(context).cardColor,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: AppColors.hairline(context)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header: arrows + centered year/month
              Row(
                children: [
                  IconButton(
                    onPressed: _canGoPrev ? () => _changeMonth(-1) : null,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: const Icon(Icons.chevron_left_rounded),
                    color: accentColor,
                    disabledColor: mutedColor.withValues(alpha: 0.35),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text('${_visibleMonth.year}').captionBold(
                          color: mutedColor,
                          tabular: true,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          months[_visibleMonth.month - 1],
                          textAlign: TextAlign.center,
                        ).subtitle1(color: textColor),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _canGoNext ? () => _changeMonth(1) : null,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: const Icon(Icons.chevron_right_rounded),
                    color: accentColor,
                    disabledColor: mutedColor.withValues(alpha: 0.35),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: weekdays
                    .map(
                      (w) => Expanded(
                        child: Center(
                          child: Text(w).captionBold(color: mutedColor),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 8),
              GridView.builder(
                itemCount: cells.length,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisExtent: 44,
                  mainAxisSpacing: 4,
                ),
                itemBuilder: (_, index) => cells[index],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      foregroundColor: mutedColor,
                    ),
                    child: Text('workouts_cancel'.tr).body2Bold(
                      color: mutedColor,
                    ),
                  ),
                  const SizedBox(width: 4),
                  TextButton(
                    onPressed: _start == null
                        ? null
                        : () => Navigator.of(context).pop(
                              DateTimeRange(
                                start: _start!,
                                end: _end ?? _start!,
                              ),
                            ),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      foregroundColor: accentColor,
                    ),
                    child: Text('progress_apply_range'.tr).body2Bold(
                      color: _start == null
                          ? mutedColor.withValues(alpha: 0.4)
                          : accentColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDay(
    BuildContext context,
    DateTime day,
    DateTime first,
    DateTime last,
    Color textColor,
    Color mutedColor,
  ) {
    final enabled = !day.isBefore(first) && !day.isAfter(last);
    final isStart = _start != null && day == _start;
    final isEnd = _end != null && day == _end;
    final isEdge = isStart || isEnd;
    final inRange = _start != null &&
        _end != null &&
        day.isAfter(_start!) &&
        day.isBefore(_end!);
    final hasRange = _start != null && _end != null && _start != _end;
    final rangeColor = AppColors.primary100.withValues(alpha: 0.16);

    BoxDecoration? band;
    if (inRange) {
      band = BoxDecoration(color: rangeColor);
    } else if (hasRange && isStart) {
      band = BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.transparent, rangeColor],
          stops: const [0.5, 0.5],
        ),
      );
    } else if (hasRange && isEnd) {
      band = BoxDecoration(
        gradient: LinearGradient(
          colors: [rangeColor, Colors.transparent],
          stops: const [0.5, 0.5],
        ),
      );
    }

    final dayColor = isEdge
        ? Colors.white
        : enabled
            ? textColor
            : mutedColor.withValues(alpha: 0.4);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? () => _onDayTap(day) : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        child: Container(
          decoration: band,
          alignment: Alignment.center,
          child: Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: isEdge
                ? const BoxDecoration(
                    color: AppColors.primary100,
                    shape: BoxShape.circle,
                  )
                : null,
            child: (isEdge || inRange)
                ? Text('${day.day}').body2Bold(
                    color: dayColor,
                    tabular: true,
                  )
                : Text('${day.day}').body2(
                    color: dayColor,
                    tabular: true,
                  ),
          ),
        ),
      ),
    );
  }
}
