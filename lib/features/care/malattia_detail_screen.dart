import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/ui/ui.dart';
import '../../core/utils/app_dates.dart';
import '../../core/utils/health.dart';
import '../../data/app_store.dart';
import '../../data/models/malattia.dart';
import '../../data/models/therapy_rule.dart';
import '../../data/services/therapy_parser.dart';
import '../family/persona_detail/persona_detail_screen.dart';
import 'sheets/malattia_sheets.dart';
import 'widgets/fever_chart_card.dart';

class MalattiaDetailScreen extends StatelessWidget {
  final int malattiaId;

  const MalattiaDetailScreen({super.key, required this.malattiaId});

  Future<void> _termina(BuildContext context, AppStore store, Malattia m) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().isBefore(m.dataInizio) ? m.dataInizio : DateTime.now(),
      firstDate: m.dataInizio,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null || !context.mounted) return;

    final ok = await showConfirmSheet(
      context: context,
      title: 'Terminare malattia?',
      message: 'Confermi la guarigione in data ${AppDates.date(picked)}?',
      confirmLabel: 'Termina',
    );
    if (ok) {
      await store.terminaMalattia(m, data: picked);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Malattia terminata')),
        );
      }
    }
  }

  Future<void> _riapri(BuildContext context, AppStore store, Malattia m) async {
    final ok = await showConfirmSheet(
      context: context,
      title: 'Riaprire malattia?',
      message: 'La malattia tornerà nello stato "In corso".',
      confirmLabel: 'Riapri',
    );
    if (ok) {
      await store.riapriMalattia(m);
    }
  }

  String _nextDoseText(SomministrazioneMedicina s) {
    final next = s.ora.add(Duration(hours: s.frequenzaOre));
    if (next.isBefore(DateTime.now())) return 'Scaduta (${AppDates.relative(next)})';
    return 'Prossima ${AppDates.relative(next)}';
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final malattia = store.malattiaById(malattiaId);
    final c = context.appColors;

    if (malattia == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Malattia')),
        body: const Center(child: Text('Malattia non trovata')),
      );
    }

    final persona = store.personaById(malattia.personaId);
    final misurazioni = malattia.misurazioniOrdinate.reversed.toList();
    final somministrazioni = ([...malattia.somministrazioni]..sort((a, b) => b.ora.compareTo(a.ora)));
    final terapie = [...malattia.terapie]..sort((a, b) => b.data.compareTo(a.data));
    final descrizioni = [...malattia.descrizioni]..sort((a, b) => b.data.compareTo(a.data));

    final ultimaTemp = malattia.ultimaTemperatura;
    final piccoTemp = malattia.temperaturaMassima;

    return Scaffold(
      appBar: AppBar(
        title: Text(malattia.nome),
        actions: [
          if (malattia.inCorso)
            TextButton.icon(
              onPressed: () => _termina(context, store, malattia),
              icon: Icon(Icons.check_circle_outline, color: c.ok, size: 18),
              label: Text('Termina', style: TextStyle(color: c.ok)),
            )
          else
            TextButton.icon(
              onPressed: () => _riapri(context, store, malattia),
              icon: const Icon(Icons.replay, size: 18),
              label: const Text('Riapri'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          // Header clinico
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (persona != null) ...[
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => PersonaDetailScreen(personaId: persona.id!)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              PersonAvatar(persona: persona, radius: 18),
                              const SizedBox(width: 8),
                              Text(
                                persona.nome,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: c.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const Spacer(),
                      StatusChip(
                        label: malattia.inCorso ? 'In corso • ${malattia.durataGiorni}g' : 'Conclusa • ${malattia.durataGiorni}g',
                        severity: malattia.inCorso ? Severity.warning : Severity.ok,
                        compact: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.calendar_today_outlined, size: 15, color: c.textSecondary),
                      const SizedBox(width: 6),
                      Text(
                        malattia.dataFine != null
                            ? 'Dal ${AppDates.date(malattia.dataInizio)} al ${AppDates.date(malattia.dataFine!)}'
                            : 'Iniziata il ${AppDates.date(malattia.dataInizio)}',
                        style: AppTheme.tabular(TextStyle(fontSize: 13, color: c.textSecondary)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Riga KPI
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 1.08,
            children: [
              MetricTile(
                label: 'Ultima',
                value: ultimaTemp != null ? ultimaTemp.toStringAsFixed(1) : '--',
                unit: ultimaTemp != null ? '°C' : null,
                severity: ultimaTemp != null ? Fever.severityOf(ultimaTemp) : null,
                trend: malattia.trend,
              ),
              MetricTile(
                label: 'Picco max',
                value: piccoTemp != null ? piccoTemp.toStringAsFixed(1) : '--',
                unit: piccoTemp != null ? '°C' : null,
                severity: piccoTemp != null ? Fever.severityOf(piccoTemp) : null,
              ),
              MetricTile(
                label: 'Dosi',
                value: '${somministrazioni.length}',
                accentColor: c.primary,
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Azioni rapide
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilledButton.icon(
                  onPressed: () => showAddFebbreSheet(context, malattiaId: malattiaId),
                  icon: const Icon(Icons.thermostat, size: 18),
                  label: const Text('+ Febbre'),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  onPressed: () => showAddSomministrazioneSheet(context, malattia: malattia),
                  icon: const Icon(Icons.medication_outlined, size: 18),
                  label: const Text('+ Dose'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => showAddTerapiaSheet(context, malattia: malattia),
                  icon: const Icon(Icons.medical_services_outlined, size: 18),
                  label: const Text('+ Terapia'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => showAddSintomoSheet(context, malattia: malattia),
                  icon: const Icon(Icons.sick_outlined, size: 18),
                  label: const Text('+ Sintomo'),
                ),
              ],
            ),
          ),

          if (malattia.misurazioni.isNotEmpty) ...[
            const SizedBox(height: 18),
            FeverChartCard(malattia: malattia, medicinali: store.medicinali),
          ],

          const SizedBox(height: 20),
          SectionHeader(
            title: 'Somministrazioni',
            badge: '${somministrazioni.length}',
            trailing: IconButton(
              icon: Icon(Icons.add_circle_outline, color: c.primary),
              onPressed: () => showAddSomministrazioneSheet(context, malattia: malattia),
            ),
          ),
          const SizedBox(height: 8),
          if (somministrazioni.isEmpty)
            const EmptyState(
              compact: true,
              icon: Icons.medication_outlined,
              title: 'Nessuna somministrazione',
            )
          else
            ...somministrazioni.map((s) {
              final med = store.medicinaleById(s.medicinaleId);
              final next = s.ora.add(Duration(hours: s.frequenzaOre));
              final scaduta = next.isBefore(DateTime.now());
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: c.primarySoft,
                      child: Icon(Icons.medication_outlined, color: c.primary),
                    ),
                    title: Text(med?.nome ?? 'Sconosciuto', style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${AppDates.dateTime(s.ora)} • Dose: ${s.dose} (ogni ${s.frequenzaOre}h)'),
                        const SizedBox(height: 3),
                        Text(
                          _nextDoseText(s),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: scaduta ? c.critical : c.ok,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),

          const SizedBox(height: 20),
          SectionHeader(
            title: 'Misurazioni febbre',
            badge: '${misurazioni.length}',
            trailing: IconButton(
              icon: Icon(Icons.add_circle_outline, color: c.accent),
              onPressed: () => showAddFebbreSheet(context, malattiaId: malattiaId),
            ),
          ),
          const SizedBox(height: 8),
          if (misurazioni.isEmpty)
            const EmptyState(
              compact: true,
              icon: Icons.thermostat,
              title: 'Nessuna misurazione febbre',
            )
          else
            ...misurazioni.map((m) {
              final sev = Fever.severityOf(m.valore);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: c.bgOfSeverity(sev),
                      child: Icon(Icons.thermostat, color: c.ofSeverity(sev)),
                    ),
                    title: Text(
                      Fever.format(m.valore),
                      style: AppTheme.tabular(const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                    ),
                    subtitle: Text(AppDates.dateTime(m.ora)),
                    trailing: StatusChip(label: Fever.label(m.valore), severity: sev, compact: true),
                  ),
                ),
              );
            }),

          const SizedBox(height: 20),
          SectionHeader(
            title: 'Terapie',
            badge: '${terapie.length}',
            trailing: IconButton(
              icon: Icon(Icons.add_circle_outline, color: c.primary),
              onPressed: () => showAddTerapiaSheet(context, malattia: malattia),
            ),
          ),
          const SizedBox(height: 8),
          if (terapie.isEmpty)
            const EmptyState(
              compact: true,
              icon: Icons.medical_services_outlined,
              title: 'Nessuna terapia annotata',
            )
          else
            ...terapie.map((t) => FutureBuilder<TherapyAnalysis>(
                  future: TherapyParser.parseTherapy(t.testo),
                  builder: (context, snapshot) {
                    final a = snapshot.data;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ListTile(
                              leading: CircleAvatar(
                                backgroundColor: c.primarySoft,
                                child: Icon(Icons.medical_services_outlined, color: c.primary),
                              ),
                              title: Text(t.testo, style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Text(AppDates.dateTime(t.data)),
                            ),
                            if (a != null &&
                                (a.parsedInfo.isNotEmpty || a.suggestions.isNotEmpty || a.warnings.isNotEmpty))
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Divider(height: 12),
                                    if (a.parsedInfo.isNotEmpty)
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: a.parsedInfo
                                            .map((info) => StatusChip(
                                                  label: '${info.key}: ${info.value}${info.unit ?? ''}',
                                                  severity: Severity.info,
                                                  compact: true,
                                                ))
                                            .toList(),
                                      ),
                                    if (a.suggestions.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      ...a.suggestions.map(
                                        (s) => Text(s, style: TextStyle(fontSize: 12, color: c.ok)),
                                      ),
                                    ],
                                    if (a.warnings.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      ...a.warnings.map(
                                        (w) => Text(
                                          w,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: c.warning,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                )),

          const SizedBox(height: 20),
          SectionHeader(
            title: 'Sintomi',
            badge: '${descrizioni.length}',
            trailing: IconButton(
              icon: Icon(Icons.add_circle_outline, color: c.accent),
              onPressed: () => showAddSintomoSheet(context, malattia: malattia),
            ),
          ),
          const SizedBox(height: 8),
          if (descrizioni.isEmpty)
            const EmptyState(
              compact: true,
              icon: Icons.sick_outlined,
              title: 'Nessun sintomo annotato',
            )
          else
            ...descrizioni.map((d) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: c.warningBg,
                        child: Icon(Icons.sick_outlined, color: c.warning),
                      ),
                      title: Text(d.testo),
                      subtitle: Text(AppDates.dateTime(d.data)),
                    ),
                  ),
                )),
        ],
      ),
    );
  }
}
