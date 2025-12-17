import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';

class SimpleCalendar extends StatefulWidget {
  final DateTime initialDate;
  final Map<DateTime, List<Widget>> events;
  final Function(DateTime) onDaySelected;

  const SimpleCalendar({
    super.key,
    required this.initialDate,
    required this.events,
    required this.onDaySelected,
  });

  @override
  State<SimpleCalendar> createState() => _SimpleCalendarState();
}

class _SimpleCalendarState extends State<SimpleCalendar> {
  late DateTime _focusedDay;
  late DateTime _selectedDay;

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('it', null);
    _focusedDay = widget.initialDate;
    _selectedDay = widget.initialDate;
  }

  void _previousMonth() {
    setState(() {
      _focusedDay = DateTime(_focusedDay.year, _focusedDay.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _focusedDay = DateTime(_focusedDay.year, _focusedDay.month + 1);
    });
  }

  List<DateTime> _getDaysInMonth(DateTime month) {
    final firstDay = DateTime(month.year, month.month, 1);
    final lastDay = DateTime(month.year, month.month + 1, 0);
    
    List<DateTime> days = [];
    
    // Aggiungi giorni vuoti all'inizio (per allineamento settimana)
    int weekday = firstDay.weekday == 7 ? 0 : firstDay.weekday;
    for (int i = 0; i < weekday; i++) {
      days.add(DateTime(0)); // placeholder
    }
    
    // Aggiungi tutti i giorni del mese
    for (int i = 1; i <= lastDay.day; i++) {
      days.add(DateTime(month.year, month.month, i));
    }
    
    return days;
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _hasEvents(DateTime day) {
    return widget.events.keys.any((date) => _isSameDay(date, day));
  }

  @override
  Widget build(BuildContext context) {
    List<DateTime> daysInMonth = _getDaysInMonth(_focusedDay);
    
    return Column(
      children: [
        // Header con navigazione mese
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          decoration: const BoxDecoration(
            color: Color(0xFF6B3410),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(12),
              topRight: Radius.circular(12),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left, color: Colors.white),
                onPressed: _previousMonth,
              ),
              Text(
                DateFormat('MMMM yyyy', 'it').format(_focusedDay),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right, color: Colors.white),
                onPressed: _nextMonth,
              ),
            ],
          ),
        ),
        
        // Giorni della settimana
        Container(
          color: Color(0xFFFFF8F0),
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: ['L', 'M', 'M', 'G', 'V', 'S', 'D'].map((day) {
              return Expanded(
                child: Center(
                  child: Text(
                    day,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF6B3410),
                      fontSize: 12,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        
        // Griglia giorni
        Container(
          color: Colors.white,
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 1.0,
            ),
            itemCount: daysInMonth.length,
            itemBuilder: (context, index) {
              DateTime day = daysInMonth[index];
              
              // Placeholder per giorni vuoti
              if (day.year == 0) {
                return const SizedBox.shrink();
              }
              
              bool isToday = _isSameDay(day, DateTime.now());
              bool isSelected = _isSameDay(day, _selectedDay);
              bool hasEvents = _hasEvents(day);
              
              return InkWell(
                onTap: () {
                  setState(() {
                    _selectedDay = day;
                  });
                  widget.onDaySelected(day);
                },
                child: Container(
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Color(0xFFFF8C42)
                        : isToday
                            ? Color(0xFFFF8C42).withOpacity(0.2)
                            : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: hasEvents
                        ? Border.all(color: Color(0xFFFF8C42), width: 2)
                        : null,
                  ),
                  child: Stack(
                    children: [
                      Center(
                        child: Text(
                          '${day.day}',
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : Color(0xFF6B3410),
                            fontWeight: isToday || isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                      if (hasEvents && !isSelected)
                        Positioned(
                          bottom: 4,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: Color(0xFFFF8C42),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
