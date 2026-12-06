import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../core/ui/ui.dart';
import '../../../core/utils/app_dates.dart';
import '../../../data/services/health_range_service.dart';

class GraficoSaluteWidget extends StatelessWidget {
  final String titolo;
  final List<double> valori;
  final List<DateTime> date;
  final HealthRange? rangeOttimale;
  final bool isCompact;
  final Color? colore;
  final String? unit;
  final String? badge;

  const GraficoSaluteWidget({
    super.key,
    required this.titolo,
    required this.valori,
    required this.date,
    this.rangeOttimale,
    this.isCompact = false,
    this.colore,
    this.unit,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    if (valori.isEmpty) {
      if (isCompact) return const SizedBox.shrink();
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titolo, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 16),
              Center(child: Text('Nessun dato', style: TextStyle(fontSize: 12, color: c.textSecondary))),
            ],
          ),
        ),
      );
    }

    final chartColore = colore ?? c.primary;
    final ultimoValore = valori.last;
    final displayUnit = unit ?? rangeOttimale?.unit ?? '';
    final inRange = rangeOttimale == null
        ? null
        : (ultimoValore >= rangeOttimale!.min && ultimoValore <= rangeOttimale!.max);

    double minY = valori.reduce((a, b) => a < b ? a : b);
    double maxY = valori.reduce((a, b) => a > b ? a : b);
    if (rangeOttimale != null) {
      if (rangeOttimale!.min < minY) minY = rangeOttimale!.min;
      if (rangeOttimale!.max > maxY) maxY = rangeOttimale!.max;
    }
    final span = maxY - minY;
    final padding = span == 0 ? 1.0 : span * 0.2;
    minY -= padding;
    maxY += padding;

    return Card(
      child: Padding(
        padding: isCompact
            ? const EdgeInsets.fromLTRB(12, 12, 12, 10)
            : const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titolo,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: isCompact ? 12 : 14,
                          color: c.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (isCompact && badge != null)
                        Text(
                          badge!,
                          style: TextStyle(
                            fontSize: 10,
                            color: chartColore,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
                Text(
                  '${ultimoValore.toStringAsFixed(1)}${displayUnit.isNotEmpty ? ' $displayUnit' : ''}',
                  style: AppTheme.tabular(
                    TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: isCompact ? 16 : 15,
                      color: c.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            if (rangeOttimale != null) ...[
              const SizedBox(height: 2),
              Text(
                'Ottimale: ${rangeOttimale!.min}-${rangeOttimale!.max}${rangeOttimale!.unit}',
                style: AppTheme.tabular(
                  TextStyle(
                    fontSize: isCompact ? 10 : 11,
                    color: inRange == true ? c.ok : c.warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            SizedBox(height: isCompact ? 8 : 14),
            if (valori.length == 1)
              SizedBox(
                height: isCompact ? 48 : 80,
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(color: chartColore, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        height: 2,
                        decoration: BoxDecoration(
                          color: chartColore.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      date.isNotEmpty ? AppDates.short(date.last) : '1 misura',
                      style: AppTheme.tabular(TextStyle(fontSize: 11, color: c.textSecondary)),
                    ),
                  ],
                ),
              )
            else
              SizedBox(
                height: isCompact ? 56 : 160,
                child: LineChart(
                  LineChartData(
                    gridData: FlGridData(
                      show: !isCompact,
                      drawVerticalLine: true,
                      horizontalInterval: (maxY - minY) == 0 ? 1.0 : (maxY - minY) / 4,
                      getDrawingHorizontalLine: (_) => FlLine(color: c.border, strokeWidth: 1),
                      getDrawingVerticalLine: (_) => FlLine(color: c.border, strokeWidth: 1),
                    ),
                    titlesData: FlTitlesData(
                      show: !isCompact,
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 32,
                          getTitlesWidget: (value, _) => Text(
                            value.toStringAsFixed(1),
                            style: AppTheme.tabular(TextStyle(fontSize: 9, color: c.textSecondary)),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 22,
                          interval: 1,
                          getTitlesWidget: (value, _) {
                            final i = value.toInt();
                            if (i >= 0 && i < date.length) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  AppDates.short(date[i]),
                                  style: AppTheme.tabular(TextStyle(fontSize: 9, color: c.textSecondary)),
                                ),
                              );
                            }
                            return const SizedBox.shrink();
                          },
                        ),
                      ),
                    ),
                    borderData: FlBorderData(
                      show: !isCompact,
                      border: Border.all(color: c.border),
                    ),
                    minY: minY,
                    maxY: maxY,
                    lineTouchData: LineTouchData(enabled: !isCompact),
                    lineBarsData: [
                      LineChartBarData(
                        spots: List.generate(valori.length, (i) => FlSpot(i.toDouble(), valori[i])),
                        isCurved: true,
                        color: chartColore,
                        barWidth: isCompact ? 2.2 : 3,
                        isStrokeCapRound: true,
                        dotData: FlDotData(show: !isCompact),
                        belowBarData: BarAreaData(
                          show: true,
                          color: chartColore.withValues(alpha: 0.14),
                        ),
                      ),
                      if (rangeOttimale != null) ...[
                        LineChartBarData(
                          spots: List.generate(valori.length, (i) => FlSpot(i.toDouble(), rangeOttimale!.min)),
                          isCurved: false,
                          color: c.ok.withValues(alpha: 0.4),
                          barWidth: 1,
                          dashArray: const [5, 5],
                          dotData: const FlDotData(show: false),
                        ),
                        LineChartBarData(
                          spots: List.generate(valori.length, (i) => FlSpot(i.toDouble(), rangeOttimale!.max)),
                          isCurved: false,
                          color: c.ok.withValues(alpha: 0.4),
                          barWidth: 1,
                          dashArray: const [5, 5],
                          dotData: const FlDotData(show: false),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
