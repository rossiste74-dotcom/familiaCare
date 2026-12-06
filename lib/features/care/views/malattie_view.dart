import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/ui/ui.dart';
import '../../../core/utils/app_dates.dart';
import '../../../core/utils/health.dart';
import '../../../data/app_store.dart';
import '../../../data/models/malattia.dart';
import '../malattia_detail_screen.dart';
import '../sheets/malattia_sheets.dart';

enum _MalattieFilter { tutte, inCorso, concluse }

class MalattieView extends StatefulWidget {
  const MalattieView({super.key});

  @override
  State<MalattieView> createState() => _MalattieViewState();
}

class _MalattieViewState extends State<MalattieView> {
  _MalattieFilter _filter = _MalattieFilter.tutte;

  Future<void> _deleteMalattia(AppStore store, Malattia m) async {
    final nomePersona = store.nomePersona(m.personaId);
    final extra = <String>[];
    if (m.misurazioni.isNotEmpty) extra.add('${m.misurazioni.length} misurazioni febbre');
    if (m.somministrazioni.isNotEmpty) extra.add('${m.somministrazioni.length} somministrazioni');

    final msg = extra.isEmpty
        ? 'Eliminare "${m.nome}" di $nomePersona? Questa azione è irreversibile.'
        : 'Eliminare "${m.nome}" di $nomePersona? Verranno rimosse anche ${extra.join(' e ')}.';

    final ok = await showConfirmSheet(
      context: context,
      title: 'Eliminare malattia?',
      message: msg,
      confirmLabel: 'Elimina',
      destructive: true,
    );
    if (ok && m.id != null) {
      await store.deleteMalattia(m);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${m.nome} eliminata')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final c = context.appColors;

    final all = [...store.malattie]
      ..sort((a, b) {
        if (a.inCorso != b.inCorso) return a.inCorso ? -1 : 1;
        return b.dataInizio.compareTo(a.dataInizio);
      });

    final filtered = switch (_filter) {
      _MalattieFilter.tutte => all,
      _MalattieFilter.inCorso => all.where((m) => m.inCorso).toList(),
      _MalattieFilter.concluse => all.where((m) => !m.inCorso).toList(),
    };

    return RefreshIndicator(
      onRefresh: store.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text('Tutte (${all.length})'),
                      selected: _filter == _MalattieFilter.tutte,
                      onSelected: (_) => setState(() => _filter = _MalattieFilter.tutte),
                    ),
                    ChoiceChip(
                      label: Text('In corso (${store.malattieInCorso.length})'),
                      selected: _filter == _MalattieFilter.inCorso,
                      onSelected: (_) => setState(() => _filter = _MalattieFilter.inCorso),
                    ),
                    ChoiceChip(
                      label: Text('Concluse (${store.malattieConcluse.length})'),
                      selected: _filter == _MalattieFilter.concluse,
                      onSelected: (_) => setState(() => _filter = _MalattieFilter.concluse),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.add_circle, color: c.primary),
                tooltip: 'Nuova malattia',
                onPressed: () => showAddMalattiaSheet(context),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            EmptyState(
              icon: Icons.healing_outlined,
              title: all.isEmpty ? 'Nessuna malattia registrata' : 'Nessun risultato per questo filtro',
              subtitle: all.isEmpty ? 'Registra un episodio per monitorare febbre, terapie e dosi.' : null,
              actionLabel: all.isEmpty ? 'Nuova malattia' : null,
              onAction: all.isEmpty ? () => showAddMalattiaSheet(context) : null,
            )
          else
            ...filtered.map((m) {
              final persona = store.personaById(m.personaId);
              final ultimaSomm = m.ultimaSomministrazione;
              final medNome = ultimaSomm != null
                  ? (store.medicinaleById(ultimaSomm.medicinaleId)?.nome ?? 'Medicinale')
                  : null;
              final nextDose = ultimaSomm?.ora.add(Duration(hours: ultimaSomm.frequenzaOre));

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      if (m.id == null) return;
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => MalattiaDetailScreen(malattiaId: m.id!)),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (persona != null)
                                PersonAvatar(persona: persona, radius: 19, severity: m.inCorso ? m.severity : Severity.ok)
                              else
                                CircleAvatar(
                                  radius: 19,
                                  backgroundColor: c.primarySoft,
                                  child: Icon(Icons.person, color: c.primary, size: 18),
                                ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      m.nome,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: c.textPrimary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      '${persona?.nome ?? 'Sconosciuto'} • Dal ${AppDates.date(m.dataInizio)}',
                                      style: TextStyle(fontSize: 12, color: c.textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                              StatusChip(
                                label: m.inCorso ? 'In corso' : 'Conclusa',
                                severity: m.inCorso ? Severity.warning : Severity.ok,
                                compact: true,
                              ),
                              IconButton(
                                icon: Icon(Icons.delete_outline, color: c.critical, size: 20),
                                onPressed: () => _deleteMalattia(store, m),
                              ),
                            ],
                          ),
                          if (m.misurazioni.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                FeverBadge(malattia: m),
                                const SizedBox(width: 12),
                                if (m.misurazioni.length > 1)
                                  Expanded(child: _MiniSparkline(malattia: m, color: c.accent))
                                else
                                  const Spacer(),
                              ],
                            ),
                          ],
                          if (ultimaSomm != null && medNome != null && nextDose != null) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(Icons.medication_outlined, size: 15, color: c.primary),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '$medNome • ${nextDose.isBefore(DateTime.now()) ? 'Scaduta (${AppDates.relative(nextDose)})' : 'Prossima ${AppDates.relative(nextDose)}'}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: nextDose.isBefore(DateTime.now()) ? c.critical : c.textSecondary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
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

class _MiniSparkline extends StatelessWidget {
  final Malattia malattia;
  final Color color;
  const _MiniSparkline({required this.malattia, required this.color});

  @override
  Widget build(BuildContext context) {
    final list = malattia.misurazioniOrdinate;
    final slice = list.length > 10 ? list.sublist(list.length - 10) : list;
    final spots = List.generate(slice.length, (i) => FlSpot(i.toDouble(), slice[i].valore));
    final vals = slice.map((m) => m.valore);
    final minY = vals.reduce((a, b) => a < b ? a : b) - 0.3;
    final maxY = vals.reduce((a, b) => a > b ? a : b) + 0.3;

    return SizedBox(
      height: 32,
      child: LineChart(
        LineChartData(
          gridData: const FlGridData(show: false),
          titlesData: const FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          lineTouchData: const LineTouchData(enabled: false),
          minY: minY,
          maxY: maxY,
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: color,
              barWidth: 2,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: color.withValues(alpha: 0.14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
