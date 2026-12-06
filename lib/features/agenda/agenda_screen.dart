import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/ui/ui.dart';
import '../../core/utils/app_dates.dart';
import '../../data/app_store.dart';
import '../../data/models/scheduled_reminder.dart';
import '../care/malattia_detail_screen.dart';
import 'widgets/simple_calendar.dart';

enum _AgendaTab { oggi, prossimi, calendario }

class AgendaScreen extends StatefulWidget {
  const AgendaScreen({super.key});

  @override
  State<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends State<AgendaScreen> {
  _AgendaTab _tab = _AgendaTab.oggi;
  int _refreshTick = 0;

  void _triggerReload() {
    setState(() => _refreshTick++);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<_AgendaTab>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: _AgendaTab.oggi, label: Text('Oggi'), icon: Icon(Icons.today, size: 17)),
                ButtonSegment(value: _AgendaTab.prossimi, label: Text('Prossimi'), icon: Icon(Icons.upcoming, size: 17)),
                ButtonSegment(value: _AgendaTab.calendario, label: Text('Calendario'), icon: Icon(Icons.calendar_month, size: 17)),
              ],
              selected: {_tab},
              onSelectionChanged: (sel) => setState(() => _tab = sel.first),
            ),
          ),
        ),
        Expanded(
          child: switch (_tab) {
            _AgendaTab.oggi => _RemindersListTab(
                key: ValueKey('oggi_$_refreshTick'),
                todayOnly: true,
                onChanged: _triggerReload,
              ),
            _AgendaTab.prossimi => _RemindersListTab(
                key: ValueKey('prossimi_$_refreshTick'),
                todayOnly: false,
                onChanged: _triggerReload,
              ),
            _AgendaTab.calendario => _CalendarTab(key: ValueKey('cal_$_refreshTick')),
          },
        ),
      ],
    );
  }
}

class _RemindersListTab extends StatefulWidget {
  final bool todayOnly;
  final VoidCallback onChanged;

  const _RemindersListTab({super.key, required this.todayOnly, required this.onChanged});

  @override
  State<_RemindersListTab> createState() => _RemindersListTabState();
}

class _RemindersListTabState extends State<_RemindersListTab> {
  late Future<List<ScheduledReminder>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final service = context.read<AppStore>().reminderService;
    _future = widget.todayOnly ? service.getTodayReminders() : service.getUpcomingReminders(limit: 50);
  }

  Future<void> _refresh() async {
    setState(_load);
    await context.read<AppStore>().reloadReminders();
  }

  String _dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(4, '0')}';

  String _headerFor(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final d = DateTime(date.year, date.month, date.day);
    if (d == today) return 'Oggi • ${AppDates.dayMonth(date)}';
    if (d == tomorrow) return 'Domani • ${AppDates.dayMonth(date)}';
    return AppDates.weekday(date);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ScheduledReminder>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final list = snapshot.data ?? [];
        if (list.isEmpty) {
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 96),
              children: [
                EmptyState(
                  icon: widget.todayOnly ? Icons.check_circle_outline : Icons.event_available_outlined,
                  title: widget.todayOnly ? 'Nessun reminder per oggi' : 'Nessun reminder programmato',
                  subtitle: 'I promemoria automatici vengono creati quando aggiungi una terapia.',
                ),
              ],
            ),
          );
        }

        if (widget.todayOnly) {
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
              itemCount: list.length,
              itemBuilder: (_, i) => _ReminderCard(
                reminder: list[i],
                onChanged: () async {
                  await _refresh();
                  widget.onChanged();
                },
              ),
            ),
          );
        }

        final grouped = <String, List<ScheduledReminder>>{};
        for (final r in list) {
          grouped.putIfAbsent(_dateKey(r.scheduledTime), () => []).add(r);
        }
        final keys = grouped.keys.toList()..sort();

        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
            itemCount: keys.length,
            itemBuilder: (_, i) {
              final k = keys[i];
              final items = grouped[k]!;
              final date = DateTime.parse(k);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 8),
                    child: SectionHeader(title: _headerFor(date), badge: '${items.length}'),
                  ),
                  ...items.map((r) => _ReminderCard(
                        reminder: r,
                        onChanged: () async {
                          await _refresh();
                          widget.onChanged();
                        },
                      )),
                  const SizedBox(height: 10),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _ReminderCard extends StatelessWidget {
  final ScheduledReminder reminder;
  final Future<void> Function() onChanged;

  const _ReminderCard({required this.reminder, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final c = context.appColors;
    final now = DateTime.now();
    final isOverdue = reminder.scheduledTime.isBefore(now) && !reminder.completed;
    final isUpcoming = !reminder.completed && reminder.scheduledTime.difference(now).inMinutes <= 30;

    final malattiaIdInt = int.tryParse(reminder.malattiaId);
    final malattia = malattiaIdInt != null ? store.malattiaById(malattiaIdInt) : null;
    final personaNome = malattia != null ? store.nomePersona(malattia.personaId) : null;

    final tone = reminder.completed
        ? c.textSecondary
        : isOverdue
            ? c.critical
            : isUpcoming
                ? c.warning
                : c.primary;

    final cardBg = reminder.completed
        ? c.surface
        : isOverdue
            ? c.criticalBg
            : isUpcoming
                ? c.warningBg
                : c.surface;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        color: cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: (isOverdue || isUpcoming) && !reminder.completed
                ? tone.withValues(alpha: 0.35)
                : c.border,
          ),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          leading: CircleAvatar(
            backgroundColor: tone.withValues(alpha: 0.16),
            child: Icon(
              reminder.completed ? Icons.check : Icons.medication_outlined,
              color: tone,
            ),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  reminder.medicineName,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                    decoration: reminder.completed ? TextDecoration.lineThrough : null,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                AppDates.time(reminder.scheduledTime),
                style: AppTheme.tabular(
                  TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: tone),
                ),
              ),
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (personaNome != null || malattia != null) ...[
                const SizedBox(height: 3),
                Text(
                  [if (personaNome != null) personaNome, if (malattia != null) malattia.nome].join(' • '),
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
              ],
              if (reminder.notes?.isNotEmpty ?? false) ...[
                const SizedBox(height: 2),
                Text(
                  reminder.notes!,
                  style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: c.textSecondary),
                ),
              ],
              if (isOverdue) ...[
                const SizedBox(height: 6),
                const StatusChip(label: 'In ritardo', severity: Severity.critical, compact: true),
              ],
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!reminder.completed)
                IconButton(
                  icon: Icon(Icons.check_circle_outline, color: c.ok),
                  tooltip: 'Completa',
                  onPressed: () async {
                    await store.reminderService.completeReminder(reminder.id);
                    await onChanged();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Reminder completato')),
                      );
                    }
                  },
                ),
              IconButton(
                icon: Icon(Icons.delete_outline, color: c.critical),
                tooltip: 'Elimina',
                onPressed: () async {
                  final ok = await showConfirmSheet(
                    context: context,
                    title: 'Eliminare reminder?',
                    message: 'Vuoi rimuovere "${reminder.medicineName}"?',
                    confirmLabel: 'Elimina',
                    destructive: true,
                  );
                  if (ok) {
                    await store.reminderService.deleteReminder(reminder.id);
                    await onChanged();
                  }
                },
              ),
            ],
          ),
          onTap: () {
            if (malattia?.id == null) return;
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => MalattiaDetailScreen(malattiaId: malattia!.id!)),
            );
          },
        ),
      ),
    );
  }
}

class _CalendarTab extends StatefulWidget {
  const _CalendarTab({super.key});

  @override
  State<_CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends State<_CalendarTab> {
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _selectedDay = DateTime.now();
  List<CalendarEvent> _events = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadMonth(_focusedMonth);
  }

  Future<void> _loadMonth(DateTime month) async {
    setState(() => _loading = true);
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 0, 23, 59, 59);
    final events = await context.read<AppStore>().reminderService.getCalendarEvents(
          startDate: start,
          endDate: end,
        );
    if (mounted) {
      setState(() {
        _events = events;
        _loading = false;
      });
    }
  }

  bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final c = context.appColors;

    final eventMap = <DateTime, List<Widget>>{};
    for (final e in _events) {
      eventMap.putIfAbsent(DateTime(e.startTime.year, e.startTime.month, e.startTime.day), () => []);
    }

    final dayEvents = _events.where((e) => _sameDay(e.startTime, _selectedDay)).toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      children: [
        SimpleCalendar(
          initialDate: _selectedDay,
          events: eventMap,
          onDaySelected: (d) => setState(() => _selectedDay = d),
          onMonthChanged: (m) {
            _focusedMonth = m;
            _loadMonth(m);
          },
        ),
        const SizedBox(height: 18),
        SectionHeader(
          title: 'Eventi del ${AppDates.dayMonth(_selectedDay)}',
          badge: '${dayEvents.length}',
        ),
        const SizedBox(height: 10),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (dayEvents.isEmpty)
          const EmptyState(
            compact: true,
            icon: Icons.event_busy_outlined,
            title: 'Nessun evento in questo giorno',
          )
        else
          ...dayEvents.map((e) {
            final malId = e.relatedId != null ? int.tryParse(e.relatedId!) : null;
            final malattia = malId != null ? store.malattiaById(malId) : null;
            final personaNome = malattia != null ? store.nomePersona(malattia.personaId) : null;

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: c.primarySoft,
                    child: Icon(Icons.medication_outlined, color: c.primary),
                  ),
                  title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        [
                          AppDates.time(e.startTime),
                          if (personaNome != null) personaNome,
                        ].join(' • '),
                        style: AppTheme.tabular(TextStyle(fontSize: 12, color: c.textSecondary)),
                      ),
                      if (e.description.isNotEmpty)
                        Text(
                          e.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: c.textSecondary),
                        ),
                    ],
                  ),
                  trailing: Icon(Icons.chevron_right, color: c.textSecondary),
                  onTap: () {
                    if (malattia?.id == null) return;
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => MalattiaDetailScreen(malattiaId: malattia!.id!)),
                    );
                  },
                ),
              ),
            );
          }),
      ],
    );
  }
}
