import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/ui/ui.dart';
import '../../core/utils/app_dates.dart';
import '../../core/utils/health.dart';
import '../../data/app_store.dart';
import '../../data/models/referto_medico.dart';
import '../../data/services/health_range_service.dart';
import '../family/widgets/grafico_salute_widget.dart';
import 'referto_detail_screen.dart';

/// Mostra l'andamento storico e tutte le rilevazioni di un singolo parametro di referto.
class ParametroHistoryScreen extends StatelessWidget {
  final int personaId;
  final String chiaveParametro;

  const ParametroHistoryScreen({
    super.key,
    required this.personaId,
    required this.chiaveParametro,
  });

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final c = context.appColors;
    final params = store.parametriStoriciDi(personaId);
    ParametroStorico? param;
    for (final p in params) {
      if (p.chiave == chiaveParametro) {
        param = p;
        break;
      }
    }

    if (param == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Storico parametro')),
        body: const Center(child: Text('Parametro non trovato')),
      );
    }

    final ultimo = param.ultimo;
    final nums = param.puntiNumerici;

    HealthRange? range;
    for (final p in nums.reversed) {
      if (p.valore.rangeMin != null && p.valore.rangeMax != null) {
        range = HealthRange(
          min: p.valore.rangeMin!,
          max: p.valore.rangeMax!,
          unit: p.valore.unita.isNotEmpty ? ' ${p.valore.unita}' : '',
        );
        break;
      }
    }

    double? minVal;
    double? maxVal;
    if (nums.isNotEmpty) {
      final values = nums.map((e) => e.valore.valoreNumerico!).toList();
      minVal = values.reduce((a, b) => a < b ? a : b);
      maxVal = values.reduce((a, b) => a > b ? a : b);
    }

    return Scaffold(
      appBar: AppBar(title: Text(param.nome)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          param.categoria,
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.primary),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          ultimo.valore.displayValore,
                          style: AppTheme.tabular(
                            TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: c.textPrimary),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Ultimo esame: ${AppDates.date(ultimo.data)}',
                          style: TextStyle(fontSize: 12, color: c.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      StatusChip(
                        label: ultimo.valore.stato.label,
                        severity: ultimo.valore.stato.severity,
                      ),
                      if (param.trend != Trend.none) ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              switch (param.trend) {
                                Trend.up => Icons.trending_up,
                                Trend.down => Icons.trending_down,
                                Trend.stable => Icons.trending_flat,
                                Trend.none => Icons.remove,
                              },
                              size: 16,
                              color: c.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              switch (param.trend) {
                                Trend.up => 'In aumento',
                                Trend.down => 'In calo',
                                Trend.stable => 'Stabile',
                                Trend.none => '',
                              },
                              style: TextStyle(fontSize: 11, color: c.textSecondary, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),

          if (nums.isNotEmpty) ...[
            const SizedBox(height: 14),
            GraficoSaluteWidget(
              titolo: param.nome,
              valori: nums.map((e) => e.valore.valoreNumerico!).toList(),
              date: nums.map((e) => e.data).toList(),
              rangeOttimale: range,
              isCompact: false,
              colore: c.primary,
              unit: ultimo.valore.unita,
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 1.15,
              children: [
                MetricTile(
                  label: 'Ultimo',
                  value: ultimo.valore.valoreNumerico != null
                      ? ultimo.valore.valoreNumerico!.toStringAsFixed(1)
                      : ultimo.valore.valoreTesto,
                  unit: ultimo.valore.unita,
                  severity: ultimo.valore.stato.severity,
                ),
                MetricTile(
                  label: 'Minimo',
                  value: minVal != null ? minVal.toStringAsFixed(1) : '--',
                  unit: ultimo.valore.unita,
                  accentColor: c.info,
                ),
                MetricTile(
                  label: 'Massimo',
                  value: maxVal != null ? maxVal.toStringAsFixed(1) : '--',
                  unit: ultimo.valore.unita,
                  accentColor: c.accent,
                ),
              ],
            ),
          ],

          const SizedBox(height: 20),
          SectionHeader(title: 'Storico rilevazioni', badge: '${param.punti.length}'),
          const SizedBox(height: 10),
          ...param.punti.reversed.map((pt) {
            final rng = pt.valore.displayRange;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  onTap: pt.refertoId == null
                      ? null
                      : () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => RefertoDetailScreen(refertoId: pt.refertoId!)),
                          ),
                  title: Row(
                    children: [
                      Text(
                        pt.valore.displayValore,
                        style: AppTheme.tabular(
                          TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: c.textPrimary),
                        ),
                      ),
                      const Spacer(),
                      StatusChip(
                        label: pt.valore.stato.label,
                        severity: pt.valore.stato.severity,
                        compact: true,
                      ),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      [
                        AppDates.date(pt.data),
                        pt.refertoTitolo,
                        if (rng.isNotEmpty) 'Rif: $rng',
                      ].join(' • '),
                      style: TextStyle(fontSize: 12, color: c.textSecondary),
                    ),
                  ),
                  trailing: pt.refertoId != null ? Icon(Icons.chevron_right, color: c.textSecondary) : null,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
