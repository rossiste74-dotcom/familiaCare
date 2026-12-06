import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/ui/ui.dart';
import '../../core/utils/app_dates.dart';
import '../../core/utils/health.dart';
import '../../data/app_store.dart';
import '../care/malattia_detail_screen.dart';
import 'models/member_dashboard_stats.dart';
import 'widgets/family_kpi_strip.dart';
import 'widgets/family_member_card.dart';

class TodayScreen extends StatelessWidget {
  final ValueChanged<int> onNavigateTab;

  const TodayScreen({super.key, required this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final c = context.appColors;

    if (store.loading && !store.loadedOnce) {
      return const DashboardSkeleton();
    }

    final persone = store.persone;
    final malattieAttive = store.malattieInCorso;
    final febbreAlta = store.malattieConFebbreAlta;
    final prossimeDosi = store.prossimeDosi(window: const Duration(hours: 6));
    final reminders = store.upcomingReminders;
    final familyStats = FamilyOverviewStats.fromStore(store);

    return RefreshIndicator(
      onRefresh: store.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          // Header giorno + stato globale
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppDates.weekday(DateTime.now()),
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.textSecondary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Panoramica di oggi',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: c.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ],
                ),
              ),
              StatusChip(
                label: malattieAttive.isEmpty ? 'Tutto OK' : '${malattieAttive.length} in cura',
                severity: febbreAlta.isNotEmpty
                    ? Severity.critical
                    : malattieAttive.isNotEmpty
                        ? Severity.warning
                        : Severity.ok,
                icon: febbreAlta.isNotEmpty
                    ? Icons.local_fire_department
                    : malattieAttive.isNotEmpty
                        ? Icons.healing
                        : Icons.check_circle_outline,
              ),
            ],
          ),

          if (persone.isNotEmpty) ...[
            const SizedBox(height: 14),
            FamilyKpiStrip(
              stats: familyStats,
              onNavigateTab: onNavigateTab,
            ),
          ],

          // Alert e Priorità
          if (febbreAlta.isNotEmpty || prossimeDosi.isNotEmpty || reminders.isNotEmpty) ...[
            const SizedBox(height: 18),
            const SectionHeader(title: 'Priorità e prossimi orari'),
            const SizedBox(height: 10),
            if (febbreAlta.isNotEmpty) ...[
              Card(
                color: c.criticalBg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(color: c.critical.withValues(alpha: 0.35)),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: c.critical.withValues(alpha: 0.16),
                    child: Icon(Icons.local_fire_department, color: c.critical),
                  ),
                  title: Text(
                    'Febbre alta rilevata',
                    style: TextStyle(fontWeight: FontWeight.w700, color: c.critical),
                  ),
                  subtitle: Text(
                    '${febbreAlta.length} ${febbreAlta.length == 1 ? 'episodio' : 'episodi'} ≥ ${Fever.alta.toStringAsFixed(0)}°C',
                    style: TextStyle(color: c.textPrimary, fontSize: 13),
                  ),
                  trailing: Icon(Icons.chevron_right, color: c.critical),
                  onTap: () {
                    if (febbreAlta.length == 1 && febbreAlta.first.id != null) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => MalattiaDetailScreen(malattiaId: febbreAlta.first.id!),
                        ),
                      );
                    } else {
                      onNavigateTab(2);
                    }
                  },
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (prossimeDosi.isNotEmpty) ...[
              Card(
                color: c.warningBg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(color: c.warning.withValues(alpha: 0.35)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.access_time_filled, size: 18, color: c.warning),
                          const SizedBox(width: 8),
                          Text(
                            'Prossime somministrazioni',
                            style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary, fontSize: 14),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ...prossimeDosi.take(3).map((d) {
                        final scaduta = d.inRitardo;
                        return InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () {
                            if (d.malattia.id == null) return;
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => MalattiaDetailScreen(malattiaId: d.malattia.id!),
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(
                              children: [
                                Icon(Icons.medication_outlined, size: 16, color: c.warning),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${store.nomePersona(d.personaId)} • ${d.medicinale.nome}',
                                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.textPrimary),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text(
                                  AppDates.relative(d.ora),
                                  style: AppTheme.tabular(
                                    TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: scaduta ? c.critical : c.warning,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (reminders.isNotEmpty)
              Card(
                color: c.primarySoft,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(color: c.primary.withValues(alpha: 0.25)),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: c.primary.withValues(alpha: 0.16),
                    child: Icon(Icons.notifications_active_outlined, color: c.primary),
                  ),
                  title: Text(
                    '${reminders.length} reminder programmati',
                    style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary),
                  ),
                  subtitle: Text(
                    'Prossimo: ${reminders.first.medicineName} alle ${AppDates.time(reminders.first.scheduledTime)}',
                    style: AppTheme.tabular(TextStyle(fontSize: 12, color: c.textSecondary)),
                  ),
                  trailing: Icon(Icons.chevron_right, color: c.primary),
                  onTap: () => onNavigateTab(3),
                ),
              ),
          ],

          // Stato Famiglia
          const SizedBox(height: 22),
          SectionHeader(
            title: 'Famiglia',
            subtitle: persone.isNotEmpty ? 'Tocca Grafici per andamenti, referti e salute' : null,
            badge: persone.isNotEmpty ? '${persone.length}' : null,
            trailing: TextButton(
              onPressed: () => onNavigateTab(1),
              child: const Text('Vedi tutti'),
            ),
          ),
          const SizedBox(height: 10),
          if (persone.isEmpty)
            EmptyState(
              icon: Icons.people_outline,
              title: 'Nessun familiare inserito',
              subtitle: 'Aggiungi il primo profilo dalla scheda Famiglia o dal pulsante +.',
              actionLabel: 'Vai a Famiglia',
              onAction: () => onNavigateTab(1),
            )
          else
            ...List.generate(persone.length, (index) {
              final persona = persone[index];
              final stats = MemberDashboardStats.fromStore(store, persona);
              return Padding(
                padding: EdgeInsets.only(bottom: index == persone.length - 1 ? 0 : 12),
                child: FamilyMemberCard(
                  key: ValueKey(persona.id ?? persona.nome),
                  persona: persona,
                  stats: stats,
                ),
              );
            }),

          // Malattie in corso
          if (malattieAttive.isNotEmpty) ...[
            const SizedBox(height: 22),
            SectionHeader(
              title: 'Malattie in corso',
              badge: '${malattieAttive.length}',
              trailing: TextButton(
                onPressed: () => onNavigateTab(2),
                child: const Text('Cure'),
              ),
            ),
            const SizedBox(height: 10),
            ...malattieAttive.take(5).map((m) {
              final persona = store.personaById(m.personaId);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: persona != null
                        ? PersonAvatar(persona: persona, radius: 19, severity: m.severity)
                        : CircleAvatar(
                            backgroundColor: c.warningBg,
                            child: Icon(Icons.healing, color: c.warning),
                          ),
                    title: Text(m.nome, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${persona?.nome ?? 'Sconosciuto'} • Dal ${AppDates.date(m.dataInizio)}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FeverBadge(malattia: m, compact: true),
                        const SizedBox(width: 4),
                        Icon(Icons.chevron_right, color: c.textSecondary),
                      ],
                    ),
                    onTap: () {
                      if (m.id == null) return;
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => MalattiaDetailScreen(malattiaId: m.id!)),
                      );
                    },
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
