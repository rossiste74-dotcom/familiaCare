import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/ui/ui.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../data/app_store.dart';
import '../../../../data/models/misurazione_crescita.dart';
import '../../../../data/models/persona.dart';
import '../../../../data/services/health_range_service.dart';
import '../../../../data/services/percentile_service.dart';
import '../../../fitness/fitness_summary_widget.dart';
import '../../widgets/aggiungi_misurazione_dialog.dart';
import '../../widgets/grafico_crescita_widget.dart';
import '../../widgets/grafico_salute_widget.dart';

class GrowthBodyTab extends StatelessWidget {
  final Persona persona;

  const GrowthBodyTab({super.key, required this.persona});

  Future<void> _addMisurazione(BuildContext context, AppStore store) async {
    if (persona.id == null) return;
    final res = await showAddMisurazioneSheet(context, personaId: persona.id!);
    if (res != null) {
      await store.addMisurazioneCrescita(res);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Misurazione aggiunta')),
        );
      }
    }
  }

  Future<void> _deleteMisurazione(BuildContext context, AppStore store, MisurazioneCrescita m) async {
    if (persona.id == null || m.id == null) return;
    final ok = await showConfirmSheet(
      context: context,
      title: 'Eliminare misurazione?',
      message: 'Rimuovere la rilevazione del ${AppDates.date(m.data)}?',
      confirmLabel: 'Elimina',
      destructive: true,
    );
    if (ok) {
      await store.deleteMisurazioneCrescita(persona.id!, m.id!);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Misurazione eliminata')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final c = context.appColors;
    final misurazioni = persona.misurazioniOrdinate;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        SectionHeader(
          title: 'Misurazioni corporee',
          badge: misurazioni.isNotEmpty ? '${misurazioni.length}' : null,
          trailing: FilledButton.icon(
            onPressed: () => _addMisurazione(context, store),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Misura'),
          ),
        ),
        const SizedBox(height: 12),
        if (misurazioni.isEmpty)
          EmptyState(
            icon: Icons.monitor_weight_outlined,
            title: 'Nessuna misurazione registrata',
            subtitle: 'Aggiungi peso, altezza e composizione corporea per visualizzare grafici e analisi.',
            actionLabel: 'Nuova misurazione',
            onAction: () => _addMisurazione(context, store),
          )
        else ...[
          FitnessSummaryWidget(persona: persona, embedded: true),
          const SizedBox(height: 16),

          if (persona.isMinore) ...[
            const SectionHeader(title: 'Curve di crescita OMS'),
            const SizedBox(height: 10),
            GraficoCrescitaWidget(
              misurazioni: misurazioni,
              dataNascita: persona.dataNascita,
              isMinore: true,
              sesso: persona.sesso == 'F' ? Sesso.femmina : Sesso.maschio,
            ),
            const SizedBox(height: 16),
          ],

          ..._buildBodyChartsSection(c, misurazioni),

          const SizedBox(height: 16),
          const SectionHeader(title: 'Storico rilevazioni'),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: c.surfaceAlt,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text('Data', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: c.textSecondary)),
                      ),
                      Expanded(
                        child: Text(
                          'Peso',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: c.textSecondary),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Alt.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: c.textSecondary),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'BMI',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: c.textSecondary),
                        ),
                      ),
                      const SizedBox(width: 36),
                    ],
                  ),
                ),
                ...misurazioni.reversed.take(12).map((m) => Column(
                      children: [
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: Text(
                                  AppDates.date(m.data),
                                  style: AppTheme.tabular(TextStyle(fontSize: 13, color: c.textPrimary)),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  m.peso != null ? '${m.peso!.toStringAsFixed(1)} kg' : '-',
                                  textAlign: TextAlign.center,
                                  style: AppTheme.tabular(TextStyle(fontSize: 12, color: c.textPrimary)),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  m.altezza != null ? '${m.altezza!.toStringAsFixed(0)} cm' : '-',
                                  textAlign: TextAlign.center,
                                  style: AppTheme.tabular(TextStyle(fontSize: 12, color: c.textPrimary)),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  m.bmi != null ? m.bmi!.toStringAsFixed(1) : '-',
                                  textAlign: TextAlign.center,
                                  style: AppTheme.tabular(TextStyle(fontSize: 12, color: c.textSecondary)),
                                ),
                              ),
                              SizedBox(
                                width: 36,
                                child: IconButton(
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  icon: Icon(Icons.delete_outline, size: 18, color: c.critical),
                                  onPressed: () => _deleteMisurazione(context, store, m),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )),
              ],
            ),
          ),
        ],
      ],
    );
  }

  List<Widget> _buildBodyChartsSection(AppColors c, List<MisurazioneCrescita> misurazioni) {
    final age = persona.etaAnni;
    final sex = persona.sesso ?? 'M';
    final ultima = misurazioni.last;
    final height = ultima.altezza ?? 0.0;
    final weight = ultima.peso ?? 0.0;

    final cards = <Widget>[];

    void addMetric({
      required String titolo,
      required double? Function(MisurazioneCrescita) pick,
      required Color colore,
      String? unit,
      HealthRange? range,
    }) {
      final filtered = misurazioni.where((m) => (pick(m) ?? 0) > 0).toList();
      if (filtered.isEmpty) return;
      cards.add(
        GraficoSaluteWidget(
          titolo: titolo,
          valori: filtered.map((m) => pick(m)!).toList(),
          date: filtered.map((m) => m.data).toList(),
          rangeOttimale: range,
          isCompact: true,
          colore: colore,
          unit: unit,
        ),
      );
    }

    addMetric(titolo: 'Peso', pick: (m) => m.peso, colore: c.info, unit: 'kg');
    addMetric(
      titolo: 'Grasso (BF)',
      pick: (m) => m.grassoCorporeo,
      colore: c.accent,
      range: HealthRangeService.getBodyFatRange(age, sex),
    );
    addMetric(
      titolo: 'Acqua (TBW)',
      pick: (m) => m.acquaCorporea,
      colore: AppColors.chartSeries[4],
      range: HealthRangeService.getBodyWaterRange(sex),
    );
    addMetric(
      titolo: 'Muscolo (MM)',
      pick: (m) => m.massaMuscolare,
      colore: c.primary,
      range: HealthRangeService.getMuscleMassRange(sex, height),
    );
    addMetric(
      titolo: 'Ossa (BM)',
      pick: (m) => m.massaOssea,
      colore: AppColors.chartSeries[5],
      range: HealthRangeService.getBoneMassRange(sex, weight),
    );
    addMetric(
      titolo: 'BMI',
      pick: (m) => m.bmi,
      colore: c.ok,
      range: HealthRangeService.getBmiRange(),
    );

    if (cards.isEmpty) return [];

    return [
      const SectionHeader(title: 'Metriche nel tempo'),
      const SizedBox(height: 10),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.35,
        children: cards,
      ),
    ];
  }
}
