import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/ui/ui.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../core/utils/health.dart';
import '../../../../data/app_store.dart';
import '../../../../data/models/persona.dart';
import '../../../care/malattia_detail_screen.dart';
import '../../../care/sheets/malattia_sheets.dart';

class HealthTab extends StatelessWidget {
  final Persona persona;

  const HealthTab({super.key, required this.persona});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final c = context.appColors;
    final malattie = [...store.malattieDi(persona.id)]
      ..sort((a, b) {
        if (a.inCorso != b.inCorso) return a.inCorso ? -1 : 1;
        return b.dataInizio.compareTo(a.dataInizio);
      });

    final attiveCount = malattie.where((m) => m.inCorso).length;
    double? picco;
    for (final m in malattie) {
      final t = m.temperaturaMassima;
      if (t != null && (picco == null || t > picco)) picco = t;
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 1.05,
          children: [
            MetricTile(
              label: 'Episodi',
              value: '${malattie.length}',
              accentColor: c.primary,
            ),
            MetricTile(
              label: 'In corso',
              value: '$attiveCount',
              severity: attiveCount > 0 ? Severity.warning : Severity.ok,
            ),
            MetricTile(
              label: 'Picco max',
              value: picco != null ? picco.toStringAsFixed(1) : '--',
              unit: picco != null ? '°C' : null,
              severity: picco != null ? Fever.severityOf(picco) : null,
            ),
          ],
        ),
        const SizedBox(height: 18),
        SectionHeader(
          title: 'Storico malattie',
          badge: '${malattie.length}',
          trailing: FilledButton.icon(
            onPressed: () => showAddMalattiaSheet(context, initialPersonaId: persona.id),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Nuova'),
          ),
        ),
        const SizedBox(height: 10),
        if (malattie.isEmpty)
          EmptyState(
            compact: true,
            icon: Icons.health_and_safety_outlined,
            title: 'Nessuna malattia registrata',
            subtitle: 'Tieni traccia di febbre, sintomi e terapie per ${persona.nome}.',
            actionLabel: 'Registra malattia',
            onAction: () => showAddMalattiaSheet(context, initialPersonaId: persona.id),
          )
        else
          ...malattie.map((m) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    leading: CircleAvatar(
                      backgroundColor: m.inCorso ? c.warningBg : c.okBg,
                      child: Icon(
                        m.inCorso ? Icons.healing : Icons.check_circle_outline,
                        color: m.inCorso ? c.warning : c.ok,
                      ),
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            m.nome,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusChip(
                          label: m.inCorso ? 'In corso' : 'Conclusa',
                          severity: m.inCorso ? Severity.warning : Severity.ok,
                          compact: true,
                        ),
                      ],
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(
                          m.dataFine != null
                              ? 'Dal ${AppDates.date(m.dataInizio)} al ${AppDates.date(m.dataFine!)}'
                              : 'Inizio: ${AppDates.date(m.dataInizio)} (${m.durataGiorni}g)',
                          style: TextStyle(fontSize: 12, color: c.textSecondary),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _CountMeta(
                              icon: Icons.thermostat,
                              text: '${m.misurazioni.length}',
                              color: c.accent,
                            ),
                            _CountMeta(
                              icon: Icons.medication_outlined,
                              text: '${m.somministrazioni.length}',
                              color: c.primary,
                            ),
                            FeverBadge(malattia: m, compact: true),
                          ],
                        ),
                      ],
                    ),
                    trailing: Icon(Icons.chevron_right, color: c.textSecondary),
                    onTap: () {
                      if (m.id == null) return;
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => MalattiaDetailScreen(malattiaId: m.id!)),
                      );
                    },
                  ),
                ),
              )),
      ],
    );
  }
}

class _CountMeta extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  const _CountMeta({required this.icon, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 3),
        Text(
          text,
          style: AppTheme.tabular(TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.textSecondary)),
        ),
      ],
    );
  }
}
