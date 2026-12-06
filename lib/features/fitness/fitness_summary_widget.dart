import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../core/ui/ui.dart';
import '../../core/utils/app_dates.dart';
import '../../data/models/misurazione_crescita.dart';
import '../../data/models/persona.dart';

class FitnessSummaryWidget extends StatefulWidget {
  final Persona persona;
  final bool embedded;
  final VoidCallback? onTapHeader;

  const FitnessSummaryWidget({
    super.key,
    required this.persona,
    this.embedded = false,
    this.onTapHeader,
  });

  @override
  State<FitnessSummaryWidget> createState() => _FitnessSummaryWidgetState();
}

class _FitnessSummaryWidgetState extends State<FitnessSummaryWidget> {
  int _currentIndex = 0;

  static const _titles = ['Composizione', 'Trend Peso', 'Radar Forma'];

  @override
  Widget build(BuildContext context) {
    final ordinate = widget.persona.misurazioniOrdinate;
    if (ordinate.isEmpty) return const SizedBox.shrink();

    final c = context.appColors;
    final ultima = ordinate.last;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!widget.embedded) ...[
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: widget.onTapHeader,
                child: Row(
                  children: [
                    PersonAvatar(persona: widget.persona, radius: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.persona.nome,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: c.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Aggiornato ${AppDates.short(ultima.data)}',
                            style: TextStyle(fontSize: 12, color: c.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    StatusChip(
                      label: _titles[_currentIndex],
                      severity: Severity.info,
                      compact: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ] else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _titles[_currentIndex],
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  Text(
                    AppDates.date(ultima.data),
                    style: TextStyle(fontSize: 12, color: c.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            SizedBox(
              height: 210,
              child: PageView(
                onPageChanged: (idx) => setState(() => _currentIndex = idx),
                children: [
                  _buildDonutChart(c, ultima),
                  _buildWeightLineChart(c, ordinate),
                  _buildRadarChart(c, ultima),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (index) {
                final active = _currentIndex == index;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 18 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: active ? c.primary : c.border,
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDonutChart(AppColors c, MisurazioneCrescita misurazione) {
    final grasso = misurazione.grassoCorporeo ?? 0.0;
    final acqua = misurazione.acquaCorporea ?? 0.0;
    final muscolo = misurazione.massaMuscolare ?? 0.0;

    if (grasso <= 0 && acqua <= 0 && muscolo <= 0) {
      return Center(
        child: Text(
          'Dati composizione non disponibili',
          style: TextStyle(color: c.textSecondary, fontSize: 13),
        ),
      );
    }

    final grassoColor = c.accent;
    final acquaColor = c.info;
    final muscoloColor = c.primary;

    return Column(
      children: [
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 3,
                  centerSpaceRadius: 42,
                  sections: [
                    if (grasso > 0)
                      PieChartSectionData(
                        color: grassoColor,
                        value: grasso,
                        title: '${grasso.toStringAsFixed(1)}%',
                        radius: 28,
                        titleStyle: AppTheme.tabular(
                          const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                      ),
                    if (acqua > 0)
                      PieChartSectionData(
                        color: acquaColor,
                        value: acqua,
                        title: '${acqua.toStringAsFixed(1)}%',
                        radius: 32,
                        titleStyle: AppTheme.tabular(
                          const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                      ),
                    if (muscolo > 0)
                      PieChartSectionData(
                        color: muscoloColor,
                        value: muscolo,
                        title: '${muscolo.toStringAsFixed(1)}%',
                        radius: 36,
                        titleStyle: AppTheme.tabular(
                          const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                      ),
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    misurazione.peso != null ? '${misurazione.peso!.toStringAsFixed(1)} kg' : 'Composizione',
                    style: AppTheme.tabular(
                      TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: c.textPrimary),
                    ),
                  ),
                  if (misurazione.bmi != null)
                    Text(
                      'BMI ${misurazione.bmi!.toStringAsFixed(1)}',
                      style: AppTheme.tabular(TextStyle(fontSize: 10, color: c.textSecondary)),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 4,
          children: [
            if (grasso > 0) _LegendItem(color: grassoColor, label: 'Grasso ${grasso.toStringAsFixed(1)}%'),
            if (acqua > 0) _LegendItem(color: acquaColor, label: 'Acqua ${acqua.toStringAsFixed(1)}%'),
            if (muscolo > 0) _LegendItem(color: muscoloColor, label: 'Muscolo ${muscolo.toStringAsFixed(1)}%'),
          ],
        ),
      ],
    );
  }

  Widget _buildWeightLineChart(AppColors c, List<MisurazioneCrescita> ordinate) {
    final valid = ordinate.where((m) => (m.peso ?? 0) > 0).toList();
    if (valid.length < 2) {
      return Center(
        child: Text(
          valid.isEmpty
              ? 'Nessuna misurazione peso registrata'
              : 'Peso attuale: ${valid.first.peso!.toStringAsFixed(1)} kg\n(servono almeno 2 misure per il trend)',
          textAlign: TextAlign.center,
          style: TextStyle(color: c.textSecondary, fontSize: 13),
        ),
      );
    }

    final spots = List.generate(valid.length, (i) => FlSpot(i.toDouble(), valid[i].peso!));
    final pesi = valid.map((m) => m.peso!);
    final minPeso = pesi.reduce((a, b) => a < b ? a : b);
    final maxPeso = pesi.reduce((a, b) => a > b ? a : b);
    final pad = (maxPeso - minPeso) == 0 ? 2.0 : (maxPeso - minPeso) * 0.25;

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 12, 4),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(color: c.border, strokeWidth: 1),
          ),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 38,
                getTitlesWidget: (value, _) => Text(
                  value.toStringAsFixed(1),
                  style: AppTheme.tabular(TextStyle(fontSize: 10, color: c.textSecondary)),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 22,
                interval: (valid.length / 4).ceilToDouble().clamp(1, 99),
                getTitlesWidget: (value, _) {
                  final i = value.toInt();
                  if (i < 0 || i >= valid.length) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      AppDates.short(valid[i].data),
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
          minY: (minPeso - pad).clamp(0, 999),
          maxY: maxPeso + pad,
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => c.textPrimary,
              getTooltipItems: (touched) => touched
                  .map((s) => LineTooltipItem(
                        '${s.y.toStringAsFixed(1)} kg',
                        TextStyle(color: c.surface, fontWeight: FontWeight.w700, fontSize: 12),
                      ))
                  .toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: c.ok,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: true,
                getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                  radius: 3.5,
                  color: c.ok,
                  strokeColor: c.surface,
                  strokeWidth: 1.5,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                color: c.ok.withValues(alpha: 0.16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRadarChart(AppColors c, MisurazioneCrescita misurazione) {
    final bmiNorm = (misurazione.bmi ?? 0) * 3.0;
    final grassoNorm = misurazione.grassoCorporeo ?? 0;
    final acquaNorm = misurazione.acquaCorporea ?? 0;
    final muscoloNorm = misurazione.massaMuscolare ?? 0;

    if (bmiNorm == 0 && grassoNorm == 0 && acquaNorm == 0 && muscoloNorm == 0) {
      return Center(
        child: Text(
          'Dati insufficienti per il Radar',
          style: TextStyle(color: c.textSecondary, fontSize: 13),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: RadarChart(
        RadarChartData(
          radarBorderData: const BorderSide(color: Colors.transparent),
          tickBorderData: BorderSide(color: c.border),
          gridBorderData: BorderSide(color: c.border, width: 1.2),
          radarShape: RadarShape.polygon,
          ticksTextStyle: const TextStyle(color: Colors.transparent, fontSize: 9),
          titleTextStyle: TextStyle(
            color: c.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
          tickCount: 4,
          getTitle: (index, _) => switch (index) {
            0 => const RadarChartTitle(text: 'BMI'),
            1 => const RadarChartTitle(text: 'Acqua %'),
            2 => const RadarChartTitle(text: 'Muscolo %'),
            3 => const RadarChartTitle(text: 'Grasso %'),
            _ => const RadarChartTitle(text: ''),
          },
          dataSets: [
            RadarDataSet(
              fillColor: c.primary.withValues(alpha: 0.25),
              borderColor: c.primary,
              borderWidth: 2,
              entryRadius: 3,
              dataEntries: [
                RadarEntry(value: bmiNorm.clamp(0, 100)),
                RadarEntry(value: acquaNorm.clamp(0, 100)),
                RadarEntry(value: muscoloNorm.clamp(0, 100)),
                RadarEntry(value: grassoNorm.clamp(0, 100)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: AppTheme.tabular(
            TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c.textSecondary),
          ),
        ),
      ],
    );
  }
}
