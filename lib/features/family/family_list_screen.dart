import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/ui/ui.dart';
import '../../core/utils/app_dates.dart';
import '../../core/utils/health.dart';
import '../../data/app_store.dart';
import '../../data/models/persona.dart';
import 'persona_detail/persona_detail_screen.dart';
import 'sheets/persona_form_sheet.dart';

class FamilyListScreen extends StatefulWidget {
  const FamilyListScreen({super.key});

  @override
  State<FamilyListScreen> createState() => _FamilyListScreenState();
}

class _FamilyListScreenState extends State<FamilyListScreen> {
  String _query = '';

  Future<void> _addPersona(AppStore store) async {
    final created = await showPersonaFormSheet(context);
    if (created != null) {
      await store.addPersona(created);
    }
  }

  Future<void> _deletePersona(AppStore store, Persona persona) async {
    final countMalattie = store.malattieDi(persona.id).length;
    final warning = countMalattie > 0
        ? 'Verranno eliminate anche $countMalattie malattia/e associate. L\'operazione è irreversibile.'
        : 'Questa azione è irreversibile.';

    final ok = await showConfirmSheet(
      context: context,
      title: 'Eliminare ${persona.nome}?',
      message: warning,
      confirmLabel: 'Elimina',
      destructive: true,
    );

    if (ok && persona.id != null) {
      await store.deletePersona(persona);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${persona.nome} eliminato/a')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final c = context.appColors;
    final all = store.persone;
    final filtered = _query.trim().isEmpty
        ? all
        : all.where((p) => p.nome.toLowerCase().contains(_query.trim().toLowerCase())).toList();

    if (store.loading && !store.loadedOnce) {
      return const DashboardSkeleton();
    }

    if (all.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 96),
        children: [
          EmptyState(
            icon: Icons.people_outline,
            title: 'Nessun familiare registrato',
            subtitle: 'Aggiungi i membri della famiglia per monitorare salute, crescita e fitness.',
            actionLabel: 'Aggiungi familiare',
            onAction: () => _addPersona(store),
          ),
        ],
      );
    }

    return RefreshIndicator(
      onRefresh: store.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          if (all.length > 3) ...[
            TextField(
              decoration: const InputDecoration(
                hintText: 'Cerca familiare...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: 14),
          ],
          SectionHeader(
            title: 'Membri della famiglia',
            badge: '${filtered.length}',
            trailing: TextButton.icon(
              onPressed: () => _addPersona(store),
              icon: const Icon(Icons.person_add_outlined, size: 18),
              label: const Text('Aggiungi'),
            ),
          ),
          const SizedBox(height: 10),
          if (filtered.isEmpty)
            const EmptyState(
              compact: true,
              icon: Icons.search_off,
              title: 'Nessun risultato',
              subtitle: 'Prova con un altro nome.',
            )
          else
            ...filtered.map((p) {
              final severity = store.severityPersona(p.id);
              final attive = store.malattieInCorsoDi(p.id);
              final temp = store.ultimaTemperaturaDi(p.id);
              final ultimaMis = p.ultimaMisurazione;

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      if (p.id == null) return;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PersonaDetailScreen(
                            personaId: p.id!,
                            heroTag: 'family_persona_${p.id}',
                          ),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          PersonAvatar(
                            persona: p,
                            radius: 26,
                            heroTag: 'family_persona_${p.id}',
                            showStatusDot: true,
                            severity: severity,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        p.nome,
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: c.textPrimary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (attive.isNotEmpty)
                                      StatusChip(
                                        label: temp != null ? Fever.format(temp) : '${attive.length} attiva',
                                        severity: severity,
                                        compact: true,
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${p.etaLabel} • ${AppDates.date(p.dataNascita)}',
                                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                                ),
                                if (ultimaMis?.peso != null ||
                                    (p.allergie?.isNotEmpty ?? false) ||
                                    (p.intolleranze?.isNotEmpty ?? false)) ...[
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      if (ultimaMis?.peso != null)
                                        _MiniPill(
                                          label: '${ultimaMis!.peso!.toStringAsFixed(1)} kg',
                                          color: c.info,
                                          bg: c.infoBg,
                                        ),
                                      if (ultimaMis?.bmi != null)
                                        _MiniPill(
                                          label: 'BMI ${ultimaMis!.bmi!.toStringAsFixed(1)}',
                                          color: c.primary,
                                          bg: c.primarySoft,
                                        ),
                                      if (p.allergie?.isNotEmpty ?? false)
                                        _MiniPill(
                                          label: 'Allergie',
                                          color: c.critical,
                                          bg: c.criticalBg,
                                        ),
                                      if (p.intolleranze?.isNotEmpty ?? false)
                                        _MiniPill(
                                          label: 'Intolleranze',
                                          color: c.warning,
                                          bg: c.warningBg,
                                        ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.delete_outline, color: c.critical, size: 20),
                            tooltip: 'Elimina',
                            onPressed: () => _deletePersona(store, p),
                          ),
                          Icon(Icons.chevron_right, color: c.textSecondary, size: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _MiniPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color bg;
  const _MiniPill({required this.label, required this.color, required this.bg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(
        label,
        style: AppTheme.tabular(
          TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
        ),
      ),
    );
  }
}
