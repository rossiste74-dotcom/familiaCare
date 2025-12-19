import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import '../models/scheduled_reminder.dart';
import '../models/malattia.dart';
import '../models/persona.dart';
import '../services/reminder_service.dart';
import '../services/database_service.dart';
import '../widgets/simple_calendar.dart';
import 'malattia_detail_screen.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> with SingleTickerProviderStateMixin {
  final ReminderService _reminderService = ReminderService();
  final DatabaseService _dbService = DatabaseService();
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('it', null);
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reminder e Calendario'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: const Color(0xFFFF8C42),
          indicatorWeight: 3,
          tabs: const [
            Tab(text: 'Oggi'),
            Tab(text: 'Prossimi'),
            Tab(text: 'Calendario'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTodayTab(),
          _buildUpcomingTab(),
          _buildCalendarTab(),
        ],
      ),
    );
  }

  Widget _buildTodayTab() {
    return FutureBuilder<List<ScheduledReminder>>(
      future: _reminderService.getTodayReminders(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle_outline, size: 64, color: Colors.grey),
                const SizedBox(height: 16),
                Text(
                  'Nessun reminder per oggi',
                  style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                ),
              ],
            ),
          );
        }

        List<ScheduledReminder> reminders = snapshot.data!;
        return RefreshIndicator(
          onRefresh: () async {
            setState(() {});
          },
          child: ListView.builder(
            padding: EdgeInsets.all(16),
            itemCount: reminders.length,
            itemBuilder: (context, index) {
              return _buildReminderCard(reminders[index]);
            },
          ),
        );
      },
    );
  }

  Widget _buildUpcomingTab() {
    return FutureBuilder<List<ScheduledReminder>>(
      future: _reminderService.getUpcomingReminders(limit: 50),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.event_available, size: 64, color: Colors.grey),
                const SizedBox(height: 16),
                Text(
                  'Nessun reminder programmato',
                  style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                ),
              ],
            ),
          );
        }

        List<ScheduledReminder> reminders = snapshot.data!;
        
        // Raggruppa per giorno
        Map<String, List<ScheduledReminder>> grouped = {};
        for (var reminder in reminders) {
          String dateKey = DateFormat('yyyy-MM-dd').format(reminder.scheduledTime);
          grouped.putIfAbsent(dateKey, () => []).add(reminder);
        }

        List<String> sortedDates = grouped.keys.toList()..sort();

        return RefreshIndicator(
          onRefresh: () async {
            setState(() {});
          },
          child: ListView.builder(
            padding: EdgeInsets.all(16),
            itemCount: sortedDates.length,
            itemBuilder: (context, index) {
              String dateKey = sortedDates[index];
              List<ScheduledReminder> dayReminders = grouped[dateKey]!;
              DateTime date = DateTime.parse(dateKey);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      _formatDateHeader(date),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF6B3410),
                      ),
                    ),
                  ),
                  ...dayReminders.map((r) => _buildReminderCard(r)),
                  const SizedBox(height: 16),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildCalendarTab() {
    DateTime now = DateTime.now();
    DateTime startOfMonth = DateTime(now.year, now.month, 1);
    DateTime endOfMonth = DateTime(now.year, now.month + 1, 0);

    return FutureBuilder<List<CalendarEvent>>(
      future: _reminderService.getCalendarEvents(
        startDate: startOfMonth,
        endDate: endOfMonth,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        List<CalendarEvent> events = snapshot.data ?? [];
        
        // Crea mappa eventi per il calendario
        Map<DateTime, List<Widget>> eventMap = {};
        for (var event in events) {
          DateTime dateOnly = DateTime(
            event.startTime.year,
            event.startTime.month,
            event.startTime.day,
          );
          
          eventMap.putIfAbsent(dateOnly, () => []);
        }

        DateTime selectedDay = now;

        return StatefulBuilder(
          builder: (context, setState) {
            // Eventi del giorno selezionato
            DateTime selectedDateOnly = DateTime(
              selectedDay.year,
              selectedDay.month,
              selectedDay.day,
            );
            
            List<CalendarEvent> dayEvents = events.where((e) {
              DateTime eventDate = DateTime(
                e.startTime.year,
                e.startTime.month,
                e.startTime.day,
              );
              return eventDate == selectedDateOnly;
            }).toList();

            return SingleChildScrollView(
              child: Column(
                children: [
                  // Calendario
                  Card(
                    margin: EdgeInsets.all(16),
                    child: SimpleCalendar(
                      initialDate: now,
                      events: eventMap,
                      onDaySelected: (day) {
                        setState(() {
                          selectedDay = day;
                        });
                      },
                    ),
                  ),
                  
                  // Eventi del giorno selezionato
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Eventi del ${DateFormat('d MMMM', 'it').format(selectedDay)}',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF6B3410),
                          ),
                        ),
                        SizedBox(height: 12),
                        dayEvents.isEmpty
                            ? Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Center(
                                    child: Text(
                                      'Nessun evento in questo giorno',
                                      style: TextStyle(color: Colors.grey[600]),
                                    ),
                                  ),
                                ),
                              )
                            : Column(
                                children: dayEvents.map((e) => Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: Color(0xFFFF8C42),
                                      child: Icon(
                                        Icons.medication,
                                        color: Colors.white,
                                      ),
                                    ),
                                    title: Text(e.title),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(DateFormat('HH:mm').format(e.startTime)),
                                        if (e.description.isNotEmpty)
                                          Text(
                                            e.description,
                                            style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                                          ),
                                      ],
                                    ),
                                    trailing: Icon(Icons.chevron_right),
                                    onTap: () async {
                                      if (e.relatedId?.isNotEmpty ?? false) {
                                        Malattia? malattia = await _dbService.getMalattiaById(e.relatedId!);
                                        if (malattia != null) {
                                          if (!mounted) return;
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) => MalattiaDetailScreen(malattia: malattia),
                                            ),
                                          );
                                        }
                                      }
                                    },
                                  ),
                                )).toList(),
                              ),
                      ],
                    ),
                  ),
                  SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildReminderCard(ScheduledReminder reminder) {
    DateTime now = DateTime.now();
    bool isOverdue = reminder.scheduledTime.isBefore(now) && !reminder.completed;
    bool isUpcoming = reminder.scheduledTime.difference(now).inMinutes <= 30 && !reminder.completed;

    Color cardColor = reminder.completed
        ? Colors.white
        : isOverdue
            ? Colors.red[50]!
            : isUpcoming
                ? Colors.orange[50]!
                : Colors.white;

    return FutureBuilder<Map<String, String?>>(
      future: _getPersonaAndMalattiaNames(reminder.malattiaId),
      builder: (context, snapshot) {
        String? personaName = snapshot.data?['persona'];
        String? malattiaNome = snapshot.data?['malattia'];

        return Card(
          color: cardColor,
          elevation: reminder.completed ? 1 : 2,
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: reminder.completed
                  ? Colors.grey
                  : isOverdue
                      ? Colors.red
                      : const Color(0xFFFF8C42),
              child: Icon(
                reminder.completed
                    ? Icons.check
                    : Icons.medication,
                color: Colors.white,
              ),
            ),
            title: Text(
              reminder.medicineName,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                decoration: reminder.completed ? TextDecoration.lineThrough : null,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.access_time, size: 14, color: isOverdue ? Colors.red : Color(0xFF6B3410)),
                    const SizedBox(width: 4),
                    Text(
                      DateFormat('HH:mm').format(reminder.scheduledTime),
                      style: TextStyle(
                        fontSize: 16,
                        color: isOverdue ? Colors.red : Color(0xFF6B3410),
                      ),
                    ),
                  ],
                ),
                if (personaName != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.person, size: 14, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Text(
                        personaName,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[700],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (malattiaNome != null) ...[
                        Text(' - ', style: TextStyle(color: Colors.grey[600])),
                        Flexible(
                          child: Text(
                            malattiaNome,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                              fontStyle: FontStyle.italic,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
                if (reminder.notes?.isNotEmpty ?? false)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      reminder.notes!,
                      style: TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: Colors.grey[600],
                      ),
                    ),
                  ),
                if (isOverdue)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'In ritardo',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                  ),
              ],
            ),
            trailing: reminder.completed
                ? IconButton(
                    icon: const Icon(Icons.delete_outline),
                    color: Colors.red,
                    tooltip: 'Elimina',
                    onPressed: () async {
                      bool? confirm = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Elimina reminder'),
                          content: const Text('Sei sicuro di voler eliminare questo reminder?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Annulla'),
                            ),
                            ElevatedButton(
                              onPressed: () => Navigator.pop(context, true),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                              ),
                              child: const Text('Elimina'),
                            ),
                          ],
                        ),
                      );

                      if (confirm == true) {
                        await _reminderService.deleteReminder(reminder.id);
                        setState(() {});
                        if (!mounted) return;
                        
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Reminder eliminato'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    },
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.check_circle_outline),
                        color: const Color(0xFF6B3410),
                        tooltip: 'Completa',
                        onPressed: () async {
                          await _reminderService.completeReminder(reminder.id);
                          setState(() {});
                          if (!mounted) return;
                          
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Reminder completato'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        color: Colors.red,
                        tooltip: 'Elimina',
                        onPressed: () async {
                          bool? confirm = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Elimina reminder'),
                              content: const Text('Sei sicuro di voler eliminare questo reminder?'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context, false),
                                  child: const Text('Annulla'),
                                ),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red,
                                  ),
                                  child: const Text('Elimina'),
                                ),
                              ],
                            ),
                          );

                          if (confirm == true) {
                            await _reminderService.deleteReminder(reminder.id);
                            setState(() {});
                            if (!mounted) return;
                            
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Reminder eliminato'),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  ),
            onTap: () async {
              Malattia? malattia = await _dbService.getMalattiaById(reminder.malattiaId);
              if (malattia != null) {
                if (!mounted) return;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MalattiaDetailScreen(malattia: malattia),
                  ),
                );
              }
            },
          ),
        );
      },
    );
  }

  Future<Map<String, String?>> _getPersonaAndMalattiaNames(String malattiaId) async {
    try {
      Malattia? malattia = await _dbService.getMalattiaById(malattiaId);
      if (malattia != null) {
        Persona? persona = await _dbService.getPersonaById(malattia.personaId);
        return {
          'persona': persona?.nome,
          'malattia': malattia.nome,
        };
      }
    } catch (e) {
      print('Errore recupero persona/malattia: $e');
    }
    return {'persona': null, 'malattia': null};
  }

  String _formatDateHeader(DateTime date) {
    DateTime now = DateTime.now();
    DateTime today = DateTime(now.year, now.month, now.day);
    DateTime tomorrow = today.add(Duration(days: 1));
    DateTime dateOnly = DateTime(date.year, date.month, date.day);

    if (dateOnly == today) {
      return 'Oggi - ${DateFormat('d MMMM', 'it').format(date)}';
    } else if (dateOnly == tomorrow) {
      return 'Domani - ${DateFormat('d MMMM', 'it').format(date)}';
    } else {
      return DateFormat('EEEE d MMMM', 'it').format(date);
    }
  }
}
