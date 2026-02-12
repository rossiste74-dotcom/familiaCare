import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../models/misurazione_crescita.dart';
import '../services/percentile_service.dart';

class GraficoCrescitaWidget extends StatelessWidget {
  final List<MisurazioneCrescita> misurazioni;
  final DateTime dataNascita;
  final bool isMinore;

  const GraficoCrescitaWidget({
    super.key,
    required this.misurazioni,
    required this.dataNascita,
    required this.isMinore,
  });

  @override
  Widget build(BuildContext context) {
    if (misurazioni.isEmpty) {
      return const SizedBox.shrink();
    }

    // Ordina per data
    final misurazioniOrdinate = List<MisurazioneCrescita>.from(misurazioni);
    misurazioniOrdinate.sort((a, b) => a.data.compareTo(b.data));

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
            Colors.blue,
            isMinore ? PercentileType.peso : null,
          ),
          const SizedBox(height: 24),
        ],
        if (hasAltezza) ...[
          _buildGrafico(
            context,
            'Altezza (cm)',
            misurazioniOrdinate,
            (m) => m.altezza,
            Colors.green,
            isMinore ? PercentileType.altezza : null,
          ),
        ],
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
    final datiValidi = misurazioni.where((m) => getValore(m) != null).toList();

    if (datiValidi.isEmpty) {
      return const SizedBox.shrink();
    }

    final spots = datiValidi.asMap().entries.map((entry) {
      return FlSpot(
        entry.key.toDouble(),
        getValore(entry.value)!,
      );
    }).toList();

    final valori = datiValidi.map((m) => getValore(m)!).toList();
    final minY = valori.reduce((a, b) => a < b ? a : b);
    final maxY = valori.reduce((a, b) => a > b ? a : b);
    final padding = (maxY - minY) * 0.2;

    // Calcola percentile per l'ultima misurazione se disponibile
    String? percentileInfo;
    if (percentileType != null && datiValidi.isNotEmpty) {
      final ultimaMisurazione = datiValidi.last;
      final etaMesi = _calcolaEtaMesi(dataNascita, ultimaMisurazione.data);
      final percentile = PercentileService.calcolaPercentile(
        etaMesi: etaMesi,
        valore: getValore(ultimaMisurazione)!,
        tipo: percentileType,
        sesso: Sesso.neutro, // Per semplicità, possiamo aggiungere il sesso alla persona dopo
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
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  titolo,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                if (percentileInfo != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: colore.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      percentileInfo,
                      style: TextStyle(
                        color: colore,
                        fontWeight: FontWeight.bold,
                        fontSize: 9,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 160,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    horizontalInterval: (maxY - minY) == 0 ? 1.0 : (maxY - minY) / 5,
                    getDrawingHorizontalLine: (value) {
                      return FlLine(
                        color: Colors.grey.withOpacity(0.2),
                        strokeWidth: 1,
                      );
                    },
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            value.toStringAsFixed(0),
                            style: const TextStyle(fontSize: 7, color: Colors.grey),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index >= 0 && index < datiValidi.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                DateFormat('dd/MM').format(datiValidi[index].data),
                                style: const TextStyle(fontSize: 8, color: Colors.grey),
                              ),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border.all(color: Colors.grey.withOpacity(0.3)),
                  ),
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
                        getDotPainter: (spot, percent, barData, index) {
                          return FlDotCirclePainter(
                            radius: 4,
                            color: colore,
                            strokeWidth: 2,
                            strokeColor: Colors.white,
                          );
                        },
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        color: colore.withOpacity(0.1),
                      ),
                    ),
                  ],
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipItems: (touchedSpots) {
                        return touchedSpots.map((spot) {
                          final index = spot.x.toInt();
                          if (index >= 0 && index < datiValidi.length) {
                            final misurazione = datiValidi[index];
                            return LineTooltipItem(
                              '${DateFormat('dd/MM/yyyy').format(misurazione.data)}\n${spot.y.toStringAsFixed(1)}',
                              const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            );
                          }
                          return null;
                        }).toList();
                      },
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            _buildLegenda(datiValidi, getValore),
          ],
        ),
      ),
    );
  }

  Widget _buildLegenda(
    List<MisurazioneCrescita> datiValidi,
    double? Function(MisurazioneCrescita) getValore,
  ) {
    if (datiValidi.isEmpty) return const SizedBox.shrink();

    final prima = datiValidi.first;
    final ultima = datiValidi.last;
    final valorePrima = getValore(prima);
    final valoreUltima = getValore(ultima);

    if (valorePrima == null || valoreUltima == null) {
      return const SizedBox.shrink();
    }

    final differenza = valoreUltima - valorePrima;
    final segno = differenza >= 0 ? '+' : '';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildStatistica('Prima', valorePrima.toStringAsFixed(1)),
        _buildStatistica('Ultima', valoreUltima.toStringAsFixed(1)),
        _buildStatistica('Variazione', '$segno${differenza.toStringAsFixed(1)}'),
      ],
    );
  }

  Widget _buildStatistica(String label, String valore) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: Colors.grey),
        ),
        Text(
          valore,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  int _calcolaEtaMesi(DateTime nascita, DateTime misurazione) {
    int mesi = (misurazione.year - nascita.year) * 12 + misurazione.month - nascita.month;
    if (misurazione.day < nascita.day) {
      mesi--;
    }
    return mesi;
  }
}
