import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../services/health_range_service.dart';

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
    if (valori.isEmpty) {
      if (isCompact) return const SizedBox.shrink();
      return Card(
        margin: const EdgeInsets.symmetric(vertical: 8),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titolo, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 16),
              const Center(child: Text('Nessun dato', style: TextStyle(fontSize: 10))),
            ],
          ),
        ),
      );
    }

    double minY = valori.reduce((a, b) => a < b ? a : b);
    double maxY = valori.reduce((a, b) => a > b ? a : b);
    
    if (rangeOttimale != null) {
      if (rangeOttimale!.min < minY) minY = rangeOttimale!.min;
      if (rangeOttimale!.max > maxY) maxY = rangeOttimale!.max;
    }
    
    final padding = (maxY - minY) == 0 ? 1.0 : (maxY - minY) * 0.2;
    minY -= padding;
    maxY += padding;

    final chartColore = colore ?? const Color(0xFFFF8C42);
    final ultimoValore = valori.last;
    final displayUnit = unit ?? rangeOttimale?.unit ?? '';

    return Card(
      margin: isCompact ? EdgeInsets.zero : const EdgeInsets.symmetric(vertical: 8),
      elevation: isCompact ? 1 : 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: isCompact 
            ? const EdgeInsets.fromLTRB(12, 12, 12, 8) 
            : const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titolo, 
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: isCompact ? 12 : 14,
                          color: Colors.grey[700],
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (isCompact && badge != null)
                        Text(
                          badge!,
                          style: TextStyle(
                            fontSize: 8,
                            color: chartColore,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                  ),
                ),
                Text(
                  '${ultimoValore.toStringAsFixed(1)} $displayUnit',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: isCompact ? 16 : 14,
                  ),
                ),
              ],
            ),
            if (rangeOttimale != null) ...[
              const SizedBox(height: 2),
              Text(
                'Ottimale: ${rangeOttimale!.min}-${rangeOttimale!.max}${rangeOttimale!.unit}',
                style: TextStyle(
                  fontSize: isCompact ? 8 : 9, 
                  color: Colors.green, 
                  fontWeight: FontWeight.bold
                ),
              ),
            ],
            SizedBox(height: isCompact ? 8 : 16),
            SizedBox(
              height: isCompact ? 60 : 160,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: !isCompact,
                    drawVerticalLine: true,
                    horizontalInterval: (maxY - minY) == 0 ? 1.0 : (maxY - minY) / 5,
                    getDrawingHorizontalLine: (value) => FlLine(color: Colors.grey.withOpacity(0.2), strokeWidth: 1),
                    getDrawingVerticalLine: (value) => FlLine(color: Colors.grey.withOpacity(0.2), strokeWidth: 1),
                  ),
                  titlesData: FlTitlesData(
                    show: !isCompact,
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            value.toStringAsFixed(1),
                            style: const TextStyle(fontSize: 7, color: Colors.grey),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 20,
                        interval: 1,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() >= 0 && value.toInt() < date.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Text(
                                DateFormat('dd/MM').format(date[value.toInt()]),
                                style: const TextStyle(fontSize: 8, color: Colors.grey),
                              ),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(
                    show: !isCompact, 
                    border: Border.all(color: Colors.grey.withOpacity(0.3))
                  ),
                  minY: minY,
                  maxY: maxY,
                  lineBarsData: [
                    LineChartBarData(
                      spots: List.generate(valori.length, (i) => FlSpot(i.toDouble(), valori[i])),
                      isCurved: true,
                      color: chartColore,
                      barWidth: isCompact ? 2 : 3,
                      isStrokeCapRound: true,
                      dotData: FlDotData(show: !isCompact),
                      belowBarData: BarAreaData(
                        show: true,
                        color: chartColore.withOpacity(0.1),
                      ),
                    ),
                    if (rangeOttimale != null) ...[
                      LineChartBarData(
                        spots: List.generate(valori.length, (i) => FlSpot(i.toDouble(), rangeOttimale!.min)),
                        isCurved: false,
                        color: Colors.green.withOpacity(0.3),
                        barWidth: 1,
                        dashArray: [5, 5],
                        dotData: const FlDotData(show: false),
                      ),
                      LineChartBarData(
                        spots: List.generate(valori.length, (i) => FlSpot(i.toDouble(), rangeOttimale!.max)),
                        isCurved: false,
                        color: Colors.green.withOpacity(0.3),
                        barWidth: 1,
                        dashArray: [5, 5],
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
