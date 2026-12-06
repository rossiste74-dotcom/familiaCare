import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/persona.dart';
import '../models/misurazione_crescita.dart';
import 'package:intl/intl.dart';

class FitnessSummaryWidget extends StatefulWidget {
  final Persona persona;

  const FitnessSummaryWidget({super.key, required this.persona});

  @override
  _FitnessSummaryWidgetState createState() => _FitnessSummaryWidgetState();
}

class _FitnessSummaryWidgetState extends State<FitnessSummaryWidget> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    if (widget.persona.misurazioniCrescita.isEmpty) {
      return SizedBox.shrink();
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFF6B3410),
                  child: Text(
                    widget.persona.nome[0].toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFFF8C42)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Riepilogo Fitness - ${widget.persona.nome}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Ultima misurazione: ${DateFormat('dd/MM').format(widget.persona.misurazioniCrescita.last.data)}',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 220,
            child: PageView(
              onPageChanged: (idx) => setState(() => _currentIndex = idx),
              children: [
                _buildDonutChart(),
                _buildWeightLineChart(),
                _buildRadarChart(),
              ],
            ),
          ),
          // Indicatori PageView
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(3, (index) {
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _currentIndex == index ? const Color(0xFFFF8C42) : Colors.grey[300],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildDonutChart() {
    final misurazione = widget.persona.misurazioniCrescita.last;
    final gras = (misurazione.grassoCorporeo ?? 0).toDouble();
    final acqua = (misurazione.acquaCorporea ?? 0).toDouble();
    final musc = (misurazione.massaMuscolare != null && misurazione.peso != null)
        ? ((misurazione.massaMuscolare! / misurazione.peso!) * 100)
        : 0.0;
    
    // Check if we have valid data, otherwise show message
    if (gras == 0 && acqua == 0 && musc == 0) {
      return Center(
        child: Text("Dati composizione insufficienti", style: TextStyle(color: Colors.grey)),
      );
    }

    return Stack(
      alignment: Alignment.center,
      children: [
        PieChart(
          PieChartData(
            sectionsSpace: 4,
            centerSpaceRadius: 40,
            sections: [
              if (gras > 0)
                PieChartSectionData(
                  color: Colors.orange,
                  value: gras,
                  title: '${gras.toStringAsFixed(1)}%',
                  radius: 30,
                  titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              if (acqua > 0)
                PieChartSectionData(
                  color: Colors.blue,
                  value: acqua,
                  title: '${acqua.toStringAsFixed(1)}%',
                  radius: 35,
                  titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              if (musc > 0)
                PieChartSectionData(
                  color: Colors.redAccent,
                  value: musc,
                  title: '${musc.toStringAsFixed(1)}%',
                  radius: 40,
                  titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                ),
            ],
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Composizione', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
            Text('${misurazione.peso} kg', style: const TextStyle(fontSize: 10)),
          ],
        )
      ],
    );
  }

  Widget _buildWeightLineChart() {
    final misurazioni = widget.persona.misurazioniCrescita;
    if (misurazioni.length < 2) {
      return Center(
        child: Text("Poche misurazioni per ricavare un trend", style: TextStyle(color: Colors.grey)),
      );
    }

    List<FlSpot> spots = [];
    double minPeso = 999;
    double maxPeso = 0;
    
    for (int i = 0; i < misurazioni.length; i++) {
      final peso = misurazioni[i].peso ?? 0;
      if (peso == 0) continue;
      if (peso < minPeso) minPeso = peso;
      if (peso > maxPeso) maxPeso = peso;
      spots.add(FlSpot(i.toDouble(), peso));
    }

    if (spots.isEmpty) return SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(
        children: [
          const Text('Andamento Peso', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 10),
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: FlGridData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 30, getTitlesWidget: (value, meta) {
                    return Text(value.toStringAsFixed(0), style: TextStyle(fontSize: 10, color: Colors.grey));
                  })),
                  bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                minY: (minPeso - 5).clamp(0, 999),
                maxY: maxPeso + 5,
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: Colors.teal,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(show: true),
                    belowBarData: BarAreaData(
                      show: true,
                      color: Colors.teal.withValues(alpha: 0.2),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRadarChart() {
    final misurazione = widget.persona.misurazioniCrescita.last;
    
    // Normalize properties to 0-100 ranges for a pleasant radar
    double bmiNorm = (misurazione.bmi ?? 0) * 3.0; // BMI 20 -> 60
    double grassoNorm = misurazione.grassoCorporeo ?? 0;
    double acquaNorm = misurazione.acquaCorporea ?? 0;
    double muscoloNorm = (misurazione.massaMuscolare != null && misurazione.peso != null)
        ? ((misurazione.massaMuscolare! / misurazione.peso!) * 100) : 0;
        
    if (bmiNorm == 0 && grassoNorm == 0 && acquaNorm == 0 && muscoloNorm == 0) {
      return Center(child: Text("Dati insufficienti per il Radar", style: TextStyle(color: Colors.grey)));
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
           const Text('Benessere GLOBALE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
           Expanded(
             child: RadarChart(
              RadarChartData(
                radarBorderData: const BorderSide(color: Colors.transparent),
                tickBorderData: BorderSide(color: Colors.grey.withValues(alpha: 0.3)),
                gridBorderData: BorderSide(color: Colors.grey.withValues(alpha: 0.3), width: 1.5),
                radarShape: RadarShape.polygon,
                ticksTextStyle: const TextStyle(color: Colors.transparent, fontSize: 10),
                tickCount: 4,
                getTitle: (index, angle) {
                  switch (index) {
                    case 0: return const RadarChartTitle(text: 'BMI', angle: 0);
                    case 1: return const RadarChartTitle(text: 'Acqua', angle: 0);
                    case 2: return const RadarChartTitle(text: 'Muscolo', angle: 0);
                    case 3: return const RadarChartTitle(text: 'Grasso', angle: 0);
                    default: return const RadarChartTitle(text: '');
                  }
                },
                dataSets: [
                  RadarDataSet(
                    fillColor: Colors.deepPurpleAccent.withValues(alpha: 0.3),
                    borderColor: Colors.deepPurpleAccent,
                    entryRadius: 3,
                    dataEntries: [
                      RadarEntry(value: bmiNorm.clamp(0, 100)),
                      RadarEntry(value: acquaNorm.clamp(0, 100)),
                      RadarEntry(value: muscoloNorm.clamp(0, 100)),
                      RadarEntry(value: grassoNorm.clamp(0, 100)),
                    ],
                  )
                ]
              )
             ),
           )
        ]
      )
    );
  }
}
