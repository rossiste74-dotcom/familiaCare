import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../core/ui/ui.dart';
import '../../../core/utils/app_dates.dart';
import '../../../core/utils/health.dart';
import '../../../data/models/malattia.dart';
import '../../../data/models/medicinale.dart';

/// Card con grafico febbre e marker per somministrazioni di antipiretici/antibiotici.
class FeverChartCard extends StatelessWidget {
  final Malattia malattia;
  final List<Medicinale> medicinali;

  const FeverChartCard({
    super.key,
    required this.malattia,
    required this.medicinali,
  });

  @override
  Widget build(BuildContext context) {
    final misurazioni = malattia.misurazioniOrdinate;
    if (misurazioni.isEmpty) return const SizedBox.shrink();

    final c = context.appColors;
    final somministrazioni = malattia.somministrazioni;

    // Estrae id medicinali unici usati
    final idMedicineUniche = <int>[];
    for (final s in somministrazioni) {
      if (!idMedicineUniche.contains(s.medicinaleId)) {
        idMedicineUniche.add(s.medicinaleId);
      }
    }

    Color colorForMed(int id) {
      final idx = idMedicineUniche.indexOf(id);
      return AppColors.chartSeries[(idx < 0 ? 0 : idx) % AppColors.chartSeries.length];
    }

    String nomeMed(int id) {
      for (final m in medicinali) {
        if (m.id == id) return m.nome;
      }
      return 'Medicinale';
    }

    // Mappa indici delle misurazioni con somministrazioni entro 3 ore
    final sommPerMed = <int, List<int>>{};
    for (final s in somministrazioni) {
      Medicinale? med;
      for (final m in medicinali) {
        if (m.id == s.medicinaleId) {
          med = m;
          break;
        }
      }
      if (med == null) continue;
      if (med.categoria != 'Antipiretico' && med.categoria != 'Antibiotico') continue;

      var bestIdx = 0;
      var bestDiff = const Duration(hours: 24);
      for (var i = 0; i < misurazioni.length; i++) {
        final diff = s.ora.difference(misurazioni[i].ora).abs();
        if (diff < bestDiff) {
          bestDiff = diff;
          bestIdx = i;
        }
      }
      if (bestDiff.inHours <= 3) {
        sommPerMed.putIfAbsent(s.medicinaleId, () => []).add(bestIdx);
      }
    }

    final vals = misurazioni.map((m) => m.valore);
    var minY = vals.reduce((a, b) => a < b ? a : b) - 0.5;
    var maxY = vals.reduce((a, b) => a > b ? a : b) + 0.5;
    if (maxY < Fever.alta + 0.3 && minY < Fever.alta) {
      // mantiene scala leggibile se c'è febbre vicina a 38
    }

    final spots = List.generate(
      misurazioni.length,
      (i) => FlSpot(i.toDouble(), misurazioni[i].valore),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Andamento febbre',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.textPrimary),
                ),
                StatusChip(
                  label: 'Soglia ${Fever.alta.toStringAsFixed(0)}°C',
                  severity: Severity.critical,
                  compact: true,
                ),
              ],
            ),
            if (idMedicineUniche.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: idMedicineUniche.map((id) {
                  final col = colorForMed(id);
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(color: col, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        nomeMed(id),
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.textSecondary),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 14),
            if (misurazioni.length == 1)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    FeverBadge(malattia: malattia),
                    const SizedBox(width: 10),
                    Text(
                      'Rilevata il ${AppDates.dateTime(misurazioni.first.ora)}',
                      style: TextStyle(fontSize: 12, color: c.textSecondary),
                    ),
                  ],
                ),
              )
            else
              SizedBox(
                height: 200,
                child: LineChart(
                  LineChartData(
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (_) => FlLine(color: c.border, strokeWidth: 1),
                    ),
                    extraLinesData: ExtraLinesData(
                      horizontalLines: [
                        HorizontalLine(
                          y: Fever.alta,
                          color: c.critical.withValues(alpha: 0.45),
                          strokeWidth: 1.5,
                          dashArray: const [6, 4],
                        ),
                      ],
                    ),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 40,
                          getTitlesWidget: (value, _) => Text(
                            '${value.toStringAsFixed(1)}°',
                            style: AppTheme.tabular(TextStyle(fontSize: 10, color: c.textSecondary)),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 26,
                          interval: (misurazioni.length / 5).ceilToDouble().clamp(1, 99),
                          getTitlesWidget: (value, _) {
                            final i = value.toInt();
                            if (i < 0 || i >= misurazioni.length) return const SizedBox.shrink();
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                AppDates.time(misurazioni[i].ora),
                                style: AppTheme.tabular(TextStyle(fontSize: 9, color: c.textSecondary)),
                              ),
                            );
                          },
                        ),
                      ),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    borderData: FlBorderData(show: false),
                    minY: minY,
                    maxY: maxY,
                    lineBarsData: [
                      LineChartBarData(
                        spots: spots,
                        isCurved: true,
                        color: c.accent,
                        barWidth: 3,
                        dotData: FlDotData(
                          show: true,
                          getDotPainter: (spot, percent, barData, index) {
                            for (final entry in sommPerMed.entries) {
                              if (entry.value.contains(index)) {
                                return FlDotCirclePainter(
                                  radius: 5.5,
                                  color: c.surface,
                                  strokeColor: colorForMed(entry.key),
                                  strokeWidth: 3,
                                );
                              }
                            }
                            return FlDotCirclePainter(
                              radius: 3.5,
                              color: c.accent,
                              strokeColor: c.surface,
                              strokeWidth: 1.5,
                            );
                          },
                        ),
                        belowBarData: BarAreaData(
                          show: true,
                          color: c.accent.withValues(alpha: 0.14),
                        ),
                      ),
                    ],
                    lineTouchData: LineTouchData(
                      touchTooltipData: LineTouchTooltipData(
                        getTooltipColor: (_) => c.textPrimary,
                        getTooltipItems: (touched) => touched.map((spot) {
                          final idx = spot.x.toInt();
                          final when = (idx >= 0 && idx < misurazioni.length)
                              ? '${AppDates.short(misurazioni[idx].ora)} ${AppDates.time(misurazioni[idx].ora)}\n'
                              : '';
                          return LineTooltipItem(
                            '$when${Fever.format(spot.y)}',
                            TextStyle(color: c.surface, fontWeight: FontWeight.w700, fontSize: 12),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
