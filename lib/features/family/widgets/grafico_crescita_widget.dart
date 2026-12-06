import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../core/ui/ui.dart';
import '../../../core/utils/app_dates.dart';
import '../../../data/models/misurazione_crescita.dart';
import '../../../data/services/percentile_service.dart';

class GraficoCrescitaWidget extends StatelessWidget {
  final List<MisurazioneCrescita> misurazioni;
  final DateTime dataNascita;
  final bool isMinore;
  final Sesso sesso;

  const GraficoCrescitaWidget({
    super.key,
    required this.misurazioni,
    required this.dataNascita,
    required this.isMinore,
    this.sesso = Sesso.neutro,
  });

  @override
  Widget build(BuildContext context) {
    if (misurazioni.isEmpty) return const SizedBox.shrink();

    final c = context.appColors;
    final misurazioniOrdinate = [...misurazioni]..sort((a, b) => a.data.compareTo(b.data));
    final hasPeso = misurazioniOrdinate.any((m) => m.peso != null);
    final hasAltezza = misurazioniOrdinate.any((m) => m.altezza != null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasPeso) ...[
          _buildGrafico(
            context,
            'Peso (kg)',
            misurazioniOrdinate,
            (m) => m.peso,
            c.info,
            isMinore ? PercentileType.peso : null,
          ),
          const SizedBox(height: 12),
        ],
        if (hasAltezza)
          _buildGrafico(
            context,
            'Altezza (cm)',
            misurazioniOrdinate,
            (m) => m.altezza,
            c.ok,
            isMinore ? PercentileType.altezza : null,
          ),
      ],
    );
  }

  Widget _buildGrafico(
    BuildContext context,
    String titolo,
    List<MisurazioneCrescita> misurazioni,
    double? Function(MisurazioneCrescita) getValore,
    Color colore,
    PercentileType? percentileType,
  ) {
    final c = context.appColors;
    final datiValidi = misurazioni.where((m) => getValore(m) != null).toList();
    if (datiValidi.isEmpty) return const SizedBox.shrink();

    final spots = datiValidi.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), getValore(entry.value)!);
    }).toList();

    final valori = datiValidi.map((m) => getValore(m)!).toList();
    final minY = valori.reduce((a, b) => a < b ? a : b);
    final maxY = valori.reduce((a, b) => a > b ? a : b);
    final span = maxY - minY;
    final padding = span == 0 ? 1.0 : span * 0.2;

    String? percentileInfo;
    if (percentileType != null && datiValidi.isNotEmpty) {
      final ultima = datiValidi.last;
      final etaMesi = AppDates.ageMonths(dataNascita, at: ultima.data);
      final percentile = PercentileService.calcolaPercentile(
        etaMesi: etaMesi,
        valore: getValore(ultima)!,
        tipo: percentileType,
        sesso: sesso,
      );
      if (percentile != null) {
        percentileInfo = 'Percentile: ${percentile.toStringAsFixed(0)}°';
      }
    }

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
                  titolo,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.textPrimary),
                ),
                if (percentileInfo != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: colore.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      percentileInfo,
                      style: AppTheme.tabular(
                        TextStyle(color: colore, fontWeight: FontWeight.w700, fontSize: 11),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (datiValidi.length == 1)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Misura unica: ${valori.first.toStringAsFixed(1)} (${AppDates.date(datiValidi.first.data)})',
                  style: AppTheme.tabular(TextStyle(fontSize: 13, color: c.textSecondary)),
                ),
              )
            else ...[
              SizedBox(
                height: 160,
                child: LineChart(
                  LineChartData(
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: span == 0 ? 1.0 : span / 4,
                      getDrawingHorizontalLine: (_) => FlLine(color: c.border, strokeWidth: 1),
                    ),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 38,
                          getTitlesWidget: (value, _) => Text(
                            value.toStringAsFixed(0),
                            style: AppTheme.tabular(TextStyle(fontSize: 10, color: c.textSecondary)),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 24,
                          interval: (datiValidi.length / 4).ceilToDouble().clamp(1, 99),
                          getTitlesWidget: (value, _) {
                            final index = value.toInt();
                            if (index >= 0 && index < datiValidi.length) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  AppDates.short(datiValidi[index].data),
                                  style: AppTheme.tabular(TextStyle(fontSize: 9, color: c.textSecondary)),
                                ),
                              );
                            }
                            return const SizedBox.shrink();
                          },
                        ),
                      ),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    borderData: FlBorderData(show: false),
                    minY: minY - padding,
                    maxY: maxY + padding,
                    lineBarsData: [
                      LineChartBarData(
                        spots: spots,
                        isCurved: true,
                        color: colore,
                        barWidth: 3,
                        dotData: FlDotData(
                          show: true,
                          getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                            radius: 4,
                            color: colore,
                            strokeWidth: 2,
                            strokeColor: c.surface,
                          ),
                        ),
                        belowBarData: BarAreaData(
                          show: true,
                          color: colore.withValues(alpha: 0.14),
                        ),
                      ),
                    ],
                    lineTouchData: LineTouchData(
                      touchTooltipData: LineTouchTooltipData(
                        getTooltipColor: (_) => c.textPrimary,
                        getTooltipItems: (touchedSpots) => touchedSpots.map((spot) {
                          final index = spot.x.toInt();
                          if (index >= 0 && index < datiValidi.length) {
                            final m = datiValidi[index];
                            return LineTooltipItem(
                              '${AppDates.date(m.data)}\n${spot.y.toStringAsFixed(1)}',
                              TextStyle(color: c.surface, fontWeight: FontWeight.w700, fontSize: 12),
                            );
                          }
                          return null;
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _buildLegenda(c, datiValidi, getValore),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLegenda(
    AppColors c,
    List<MisurazioneCrescita> datiValidi,
    double? Function(MisurazioneCrescita) getValore,
  ) {
    final prima = getValore(datiValidi.first);
    final ultima = getValore(datiValidi.last);
    if (prima == null || ultima == null) return const SizedBox.shrink();

    final diff = ultima - prima;
    final segno = diff >= 0 ? '+' : '';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _StatItem(c: c, label: 'Prima', value: prima.toStringAsFixed(1)),
        _StatItem(c: c, label: 'Ultima', value: ultima.toStringAsFixed(1)),
        _StatItem(c: c, label: 'Variazione', value: '$segno${diff.toStringAsFixed(1)}'),
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  final AppColors c;
  final String label;
  final String value;
  const _StatItem({required this.c, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 11, color: c.textSecondary)),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTheme.tabular(
            TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.textPrimary),
          ),
        ),
      ],
    );
  }
}
