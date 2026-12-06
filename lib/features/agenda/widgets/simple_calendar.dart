import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/ui/ui.dart';

class SimpleCalendar extends StatefulWidget {
  final DateTime initialDate;
  final Map<DateTime, List<Widget>> events;
  final ValueChanged<DateTime> onDaySelected;
  final ValueChanged<DateTime>? onMonthChanged;

  const SimpleCalendar({
    super.key,
    required this.initialDate,
    required this.events,
    required this.onDaySelected,
    this.onMonthChanged,
  });

  @override
  State<SimpleCalendar> createState() => _SimpleCalendarState();
}

class _SimpleCalendarState extends State<SimpleCalendar> {
  late DateTime _focusedDay = DateTime(widget.initialDate.year, widget.initialDate.month, 1);
  late DateTime _selectedDay = widget.initialDate;

  void _previousMonth() {
    setState(() {
      _focusedDay = DateTime(_focusedDay.year, _focusedDay.month - 1, 1);
    });
    widget.onMonthChanged?.call(_focusedDay);
  }

  void _nextMonth() {
    setState(() {
      _focusedDay = DateTime(_focusedDay.year, _focusedDay.month + 1, 1);
    });
    widget.onMonthChanged?.call(_focusedDay);
  }

  List<DateTime?> _getDaysInMonth(DateTime month) {
    final firstDay = DateTime(month.year, month.month, 1);
    final lastDay = DateTime(month.year, month.month + 1, 0);

    // Lunedì = 1 -> 0 celle vuote, Domenica = 7 -> 6 celle vuote
    final leadingEmpty = firstDay.weekday - 1;
    final days = <DateTime?>[
      for (int i = 0; i < leadingEmpty; i++) null,
      for (int i = 1; i <= lastDay.day; i++) DateTime(month.year, month.month, i),
    ];
    return days;
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _hasEvents(DateTime day) => widget.events.keys.any((date) => _isSameDay(date, day));

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final days = _getDaysInMonth(_focusedDay);
    final monthLabel = DateFormat('MMMM yyyy', 'it').format(_focusedDay);
    final formattedMonth =
        monthLabel.isEmpty ? monthLabel : monthLabel[0].toUpperCase() + monthLabel.substring(1);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: Icon(Icons.chevron_left, color: c.textPrimary),
                  onPressed: _previousMonth,
                ),
                Text(
                  formattedMonth,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: c.textPrimary,
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.chevron_right, color: c.textPrimary),
                  onPressed: _nextMonth,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: ['L', 'M', 'M', 'G', 'V', 'S', 'D']
                  .map(
                    (day) => Expanded(
                      child: Center(
                        child: Text(
                          day,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: c.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                childAspectRatio: 1.05,
              ),
              itemCount: days.length,
              itemBuilder: (context, index) {
                final day = days[index];
                if (day == null) return const SizedBox.shrink();

                final isToday = _isSameDay(day, DateTime.now());
                final isSelected = _isSameDay(day, _selectedDay);
                final hasEvents = _hasEvents(day);

                return InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    setState(() => _selectedDay = day);
                    widget.onDaySelected(day);
                  },
                  child: Container(
                    margin: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? c.primary
                          : isToday
                              ? c.primarySoft
                              : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: hasEvents && !isSelected
                          ? Border.all(color: c.accent, width: 1.5)
                          : isToday && !isSelected
                              ? Border.all(color: c.primary.withValues(alpha: 0.4), width: 1)
                              : null,
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Text(
                          '${day.day}',
                          style: AppTheme.tabular(
                            TextStyle(
                              fontSize: 13,
                              color: isSelected
                                  ? Colors.white
                                  : isToday
                                      ? c.primary
                                      : c.textPrimary,
                              fontWeight: (isToday || isSelected) ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ),
                        if (hasEvents)
                          Positioned(
                            bottom: 4,
                            child: Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: isSelected ? Colors.white : c.accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
