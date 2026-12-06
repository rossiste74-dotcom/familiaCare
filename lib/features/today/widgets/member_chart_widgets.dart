import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/ui/ui.dart';
import '../../../core/utils/app_dates.dart';
import '../../../core/utils/health.dart';
import '../../../data/models/malattia.dart';
import '../../../data/models/persona.dart';
import '../../../data/models/referto_medico.dart';
import '../../../data/services/health_range_service.dart';
import '../models/member_dashboard_stats.dart';

/// Mini sparkline non interattiva per le metriche compatte delle card Home.
class MiniSparkline extends StatelessWidget {
  final List<double> values;
  final Color color;
  final double width;
  final double height;

  const MiniSparkline({
    super.key,
    required this.values,
    required this.color,
    this.width = 56,
    this.height = 24,
  });

  @override
  Widget build(BuildContext context) {
    if (values.length < 2) return const SizedBox.shrink();

    final minVal = values.reduce(math.min);
    final maxVal = values.reduce(math.max);
    final span = maxVal - minVal;
    final pad = span == 0 ? 1.0 : span * 0.22;

    final spots = List.generate(
      values.length,
      (i) => FlSpot(i.toDouble(), values[i]),
    );

    return IgnorePointer(
      child: SizedBox(
        width: width,
        height: height,
        child: LineChart(
          LineChartData(
            gridData: const FlGridData(show: false),
            titlesData: const FlTitlesData(show: false),
            borderData: FlBorderData(show: false),
            lineTouchData: const LineTouchData(enabled: false),
            minY: minVal - pad,
            maxY: maxVal + pad,
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: true,
                preventCurveOverShooting: true,
                color: color,
                barWidth: 2,
                isStrokeCapRound: true,
                dotData: FlDotData(
                  show: true,
                  checkToShowDot: (spot, bar) => spot.x.toInt() == values.length - 1,
                  getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                    radius: 2.6,
                    color: color,
                    strokeWidth: 0,
                  ),
                ),
                belowBarData: BarAreaData(
                  show: true,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      color.withValues(alpha: 0.22),
                      color.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Barra orizzontale clinica riutilizzabile per Composizione, Percentili OMS e Referti.
class RangeBulletBar extends StatelessWidget {
  final String label;
  final String valueText;
  final String? rangeLabel;
  final double? value;
  final double? min;
  final double? max;
  final Severity severity;
  final String? statusText;
  final Trend? trend;
  final VoidCallback? onTap;
  final double? domainMin;
  final double? domainMax;

  const RangeBulletBar({
    super.key,
    required this.label,
    required this.valueText,
    this.rangeLabel,
    this.value,
    this.min,
    this.max,
    this.severity = Severity.info,
    this.statusText,
    this.trend,
    this.onTap,
    this.domainMin,
    this.domainMax,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final tone = c.ofSeverity(severity);
    final hasRange = min != null || max != null;

    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (trend != null && trend != Trend.none) ...[
                _CompactTrendIcon(trend: trend!, color: tone),
                const SizedBox(width: 4),
              ],
              Text(
                valueText,
                style: AppTheme.tabular(
                  TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: severity == Severity.info ? c.textPrimary : tone,
                  ),
                ),
              ),
              if (statusText != null && statusText!.isNotEmpty) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: c.bgOfSeverity(severity),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    statusText!,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: tone,
                    ),
                  ),
                ),
              ],
              if (onTap != null) ...[
                const SizedBox(width: 2),
                Icon(Icons.chevron_right, size: 15, color: c.textSecondary),
              ],
            ],
          ),
          if (hasRange && value != null) ...[
            const SizedBox(height: 5),
            _BulletTrack(
              value: value!,
              min: min,
              max: max,
              domainMin: domainMin,
              domainMax: domainMax,
              markerColor: tone,
            ),
          ],
          if (rangeLabel != null && rangeLabel!.trim().isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              'Rif. ${rangeLabel!.trim()}',
              style: AppTheme.tabular(
                TextStyle(fontSize: 10, color: c.textSecondary),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return content;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: content,
    );
  }
}

class _CompactTrendIcon extends StatelessWidget {
  final Trend trend;
  final Color color;

  const _CompactTrendIcon({required this.trend, required this.color});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return switch (trend) {
      Trend.up => Icon(Icons.trending_up_rounded, size: 14, color: color),
      Trend.down => Icon(Icons.trending_down_rounded, size: 14, color: color),
      Trend.stable => Icon(Icons.trending_flat_rounded, size: 14, color: c.textSecondary),
      Trend.none => const SizedBox.shrink(),
    };
  }
}

class _BulletTrack extends StatelessWidget {
  final double value;
  final double? min;
  final double? max;
  final double? domainMin;
  final double? domainMax;
  final Color markerColor;

  const _BulletTrack({
    required this.value,
    required this.min,
    required this.max,
    required this.domainMin,
    required this.domainMax,
    required this.markerColor,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final geom = _computeGeometry();

    return SizedBox(
      height: 14,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          if (width <= 0) return const SizedBox.shrink();

          final bandLeft = geom.bandStart * width;
          final bandWidth = math.max(6.0, (geom.bandEnd - geom.bandStart) * width);
          const markerSize = 12.0;
          final double maxMarkerLeft = math.max(0.0, width - markerSize);
          final double markerLeft =
              (geom.markerPos * width - markerSize / 2).clamp(0.0, maxMarkerLeft).toDouble();

          return Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: 7,
                width: width,
                decoration: BoxDecoration(
                  color: c.surfaceAlt,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: c.border, width: 0.8),
                ),
              ),
              Positioned(
                left: bandLeft,
                width: bandWidth.clamp(0.0, math.max(0.0, width - bandLeft)).toDouble(),
                child: Container(
                  height: 7,
                  decoration: BoxDecoration(
                    color: c.ok.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Positioned(
                left: markerLeft,
                child: Container(
                  width: markerSize,
                  height: markerSize,
                  decoration: BoxDecoration(
                    color: markerColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.surface, width: 2),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  ({double bandStart, double bandEnd, double markerPos}) _computeGeometry() {
    double dMin;
    double dMax;

    if (domainMin != null && domainMax != null && domainMax! > domainMin!) {
      dMin = domainMin!;
      dMax = domainMax!;
    } else if (min != null && max != null) {
      final low = math.min(min!, max!);
      final high = math.max(min!, max!);
      final span = high - low;
      final pad = span == 0 ? math.max(1.0, high.abs() * 0.25) : span * 0.45;
      dMin = low - pad;
      dMax = high + pad;
    } else if (min != null) {
      final low = math.min(min!, value);
      final high = math.max(min!, value);
      final span = high - low;
      final pad = span == 0 ? math.max(1.0, min!.abs() * 0.35) : span * 0.35;
      dMin = low - pad;
      dMax = high + pad;
    } else if (max != null) {
      final low = math.min(max!, value);
      final high = math.max(max!, value);
      final span = high - low;
      final pad = span == 0 ? math.max(1.0, max!.abs() * 0.35) : span * 0.35;
      dMin = low - pad;
      dMax = high + pad;
    } else {
      return (bandStart: 0.0, bandEnd: 1.0, markerPos: 0.5);
    }

    if (value < dMin) {
      final margin = math.max(0.5, (dMax - dMin) * 0.12);
      dMin = value - margin;
    }
    if (value > dMax) {
      final margin = math.max(0.5, (dMax - dMin) * 0.12);
      dMax = value + margin;
    }

    final total = dMax - dMin;
    double norm(double v) {
      if (total <= 0 || total.isNaN || total.isInfinite) return 0.5;
      return ((v - dMin) / total).clamp(0.0, 1.0);
    }

    final double bandStart;
    final double bandEnd;
    if (min != null && max != null) {
      bandStart = norm(math.min(min!, max!));
      bandEnd = norm(math.max(min!, max!));
    } else if (min != null) {
      bandStart = norm(min!);
      bandEnd = 1.0;
    } else {
      bandStart = 0.0;
      bandEnd = norm(max!);
    }

    final markerPos = norm(value).clamp(0.04, 0.96);
    return (bandStart: bandStart, bandEnd: bandEnd, markerPos: markerPos);
  }
}

enum _TrendMode { peso, altezza, bmi }

/// Grafico andamento peso/BMI (adulti) o altezza/peso (minori).
class MemberTrendChart extends StatefulWidget {
  final Persona persona;
  final MemberDashboardStats stats;
  final VoidCallback onAddMeasurement;

  const MemberTrendChart({
    super.key,
    required this.persona,
    required this.stats,
    required this.onAddMeasurement,
  });

  @override
  State<MemberTrendChart> createState() => _MemberTrendChartState();
}

class _MemberTrendChartState extends State<MemberTrendChart> {
  late _TrendMode _mode;

  @override
  void initState() {
    super.initState();
    _mode = _defaultMode(widget.stats);
  }

  @override
  void didUpdateWidget(covariant MemberTrendChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.persona.id != widget.persona.id || oldWidget.stats.isMinore != widget.stats.isMinore) {
      _mode = _defaultMode(widget.stats);
    }
  }

  _TrendMode _defaultMode(MemberDashboardStats s) {
    if (s.isMinore) {
      if (s.serieAltezza.length >= 2 || s.seriePeso.isEmpty) return _TrendMode.altezza;
      return _TrendMode.peso;
    }
    if (s.seriePeso.length >= 2 || s.serieBmi.isEmpty) return _TrendMode.peso;
    return _TrendMode.bmi;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final s = widget.stats;

    final availableModes = s.isMinore
        ? [
            if (s.serieAltezza.isNotEmpty) _TrendMode.altezza,
            if (s.seriePeso.isNotEmpty) _TrendMode.peso,
          ]
        : [
            if (s.seriePeso.isNotEmpty) _TrendMode.peso,
            if (s.serieBmi.isNotEmpty) _TrendMode.bmi,
          ];

    final activeMode = availableModes.contains(_mode)
        ? _mode
        : (availableModes.isEmpty ? _defaultMode(s) : availableModes.first);

    final (points, unit, lineColor) = switch (activeMode) {
      _TrendMode.altezza => (
          s.serieAltezza.map((m) => (data: m.data, val: m.altezza!)).toList(),
          'cm',
          c.ok,
        ),
      _TrendMode.peso => (
          s.seriePeso.map((m) => (data: m.data, val: m.peso!)).toList(),
          'kg',
          c.primary,
        ),
      _TrendMode.bmi => (
          s.serieBmi.map((m) => (data: m.data, val: m.bmi!)).toList(),
          '',
          c.info,
        ),
    };

    final latestVal = points.isEmpty ? null : points.last.val;
    final deltaVal = points.length >= 2 ? points.last.val - points[points.length - 2].val : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(
                    latestVal == null
                        ? '--'
                        : activeMode == _TrendMode.altezza
                            ? '${latestVal.toStringAsFixed(0)} $unit'
                            : '${latestVal.toStringAsFixed(1)}${unit.isNotEmpty ? ' $unit' : ''}',
                    style: AppTheme.tabular(
                      TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: c.textPrimary),
                    ),
                  ),
                  if (deltaVal != null) _DeltaPill(delta: deltaVal, unit: unit, positiveIsGood: activeMode == _TrendMode.altezza),
                  Text(
                    '${points.length} ${points.length == 1 ? 'misura' : 'misure'}',
                    style: TextStyle(fontSize: 11, color: c.textSecondary),
                  ),
                ],
              ),
            ),
            if (availableModes.length > 1)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: availableModes.map((m) {
                  final selected = m == activeMode;
                  final text = switch (m) {
                    _TrendMode.peso => 'Peso',
                    _TrendMode.altezza => 'Altezza',
                    _TrendMode.bmi => 'BMI',
                  };
                  return Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => setState(() => _mode = m),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: selected ? c.primarySoft : c.surfaceAlt,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: selected ? c.primary.withValues(alpha: 0.45) : c.border,
                          ),
                        ),
                        child: Text(
                          text,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: selected ? c.primary : c.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (points.length < 2)
          _CompactEmptyBox(
            icon: Icons.show_chart,
            message: points.isEmpty
                ? 'Nessuna misurazione disponibile per il grafico.'
                : 'Servono almeno 2 misure per visualizzare l\'andamento.',
            actionLabel: 'Nuova misurazione',
            onAction: widget.onAddMeasurement,
          )
        else
          _buildLineChart(c, points, unit, lineColor),
      ],
    );
  }

  Widget _buildLineChart(
    AppColors c,
    List<({DateTime data, double val})> points,
    String unit,
    Color color,
  ) {
    final vals = points.map((p) => p.val);
    final minV = vals.reduce(math.min);
    final maxV = vals.reduce(math.max);
    final span = maxV - minV;
    final pad = span == 0 ? 2.0 : span * 0.22;
    final minY = (minV - pad).clamp(0.0, 9999.0);
    final maxY = maxV + pad;
    final spots = List.generate(points.length, (i) => FlSpot(i.toDouble(), points[i].val));

    return SizedBox(
      height: 165,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(2, 6, 10, 2),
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
                    value.toStringAsFixed(value >= 100 ? 0 : 1),
                    style: AppTheme.tabular(TextStyle(fontSize: 10, color: c.textSecondary)),
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 22,
                  interval: (points.length / 4).ceilToDouble().clamp(1, 99),
                  getTitlesWidget: (value, _) {
                    final i = value.toInt();
                    if (i < 0 || i >= points.length) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        AppDates.short(points[i].data),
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
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (_) => c.textPrimary,
                getTooltipItems: (touched) => touched.map((spot) {
                  final idx = spot.x.toInt();
                  final when = (idx >= 0 && idx < points.length) ? '${AppDates.date(points[idx].data)}\n' : '';
                  final suffix = unit.isNotEmpty ? ' $unit' : '';
                  return LineTooltipItem(
                    '$when${spot.y.toStringAsFixed(1)}$suffix',
                    TextStyle(color: c.surface, fontWeight: FontWeight.w700, fontSize: 11),
                  );
                }).toList(),
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: true,
                preventCurveOverShooting: true,
                color: color,
                barWidth: 2.8,
                isStrokeCapRound: true,
                dotData: FlDotData(
                  show: true,
                  getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                    radius: 3.4,
                    color: color,
                    strokeColor: c.surface,
                    strokeWidth: 1.5,
                  ),
                ),
                belowBarData: BarAreaData(
                  show: true,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      color.withValues(alpha: 0.2),
                      color.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DeltaPill extends StatelessWidget {
  final double delta;
  final String unit;
  final bool positiveIsGood;

  const _DeltaPill({
    required this.delta,
    required this.unit,
    required this.positiveIsGood,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final sign = delta >= 0 ? '+' : '';
    final formatted = delta.abs() >= 10
        ? '$sign${delta.toStringAsFixed(0)}'
        : '$sign${delta.toStringAsFixed(1)}';
    final label = unit.isNotEmpty ? '$formatted $unit' : formatted;
    final fg = (positiveIsGood && delta > 0) ? c.ok : c.info;
    final bg = (positiveIsGood && delta > 0) ? c.okBg : c.infoBg;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTheme.tabular(
          TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
        ),
      ),
    );
  }
}

/// Pannello Composizione corporea (adulti) o Percentili OMS (minori).
class MemberBodyPanel extends StatelessWidget {
  final Persona persona;
  final MemberDashboardStats stats;
  final VoidCallback onAddMeasurement;

  const MemberBodyPanel({
    super.key,
    required this.persona,
    required this.stats,
    required this.onAddMeasurement,
  });

  Severity _rangeSeverity(double val, HealthRange r) {
    if (val >= r.min && val <= r.max) return Severity.ok;
    return Severity.warning;
  }

  String _rangeStatus(double val, HealthRange r) {
    if (val < r.min) return 'Basso';
    if (val > r.max) return 'Alto';
    return 'OK';
  }

  Severity _percentileSeverity(double perc) {
    if (perc >= 15 && perc <= 85) return Severity.ok;
    if (perc >= 3 && perc <= 97) return Severity.info;
    return Severity.warning;
  }

  String _fmtRange(HealthRange r) =>
      '${r.min.toStringAsFixed(1)}–${r.max.toStringAsFixed(1)}${r.unit.isNotEmpty ? ' ${r.unit}' : ''}';

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final ultima = stats.ultimaMisurazione;

    if (ultima == null) {
      return _CompactEmptyBox(
        icon: Icons.accessibility_new_outlined,
        message: 'Nessuna misura corporea registrata.',
        actionLabel: 'Registra misura',
        onAction: onAddMeasurement,
      );
    }

    if (stats.isMinore) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Percentili OMS (${persona.etaLabel})',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                AppDates.date(ultima.data),
                style: TextStyle(fontSize: 11, color: c.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (stats.percentileAltezza != null && stats.altezza != null)
            RangeBulletBar(
              label: 'Altezza',
              valueText: '${stats.altezza!.toStringAsFixed(0)} cm • ${stats.percentileAltezza!.round()}° perc.',
              rangeLabel: 'P15–P85 (${stats.descrizionePercentileAltezza ?? 'OMS'})',
              value: stats.percentileAltezza,
              min: 15,
              max: 85,
              domainMin: 0,
              domainMax: 100,
              severity: _percentileSeverity(stats.percentileAltezza!),
              statusText: '${stats.percentileAltezza!.round()}°',
            )
          else if (stats.altezza != null)
            RangeBulletBar(
              label: 'Altezza',
              valueText: '${stats.altezza!.toStringAsFixed(0)} cm',
              severity: Severity.info,
            ),
          if (stats.percentilePeso != null && stats.peso != null)
            RangeBulletBar(
              label: 'Peso',
              valueText: '${stats.peso!.toStringAsFixed(1)} kg • ${stats.percentilePeso!.round()}° perc.',
              rangeLabel: 'P15–P85 (${stats.descrizionePercentilePeso ?? 'OMS'})',
              value: stats.percentilePeso,
              min: 15,
              max: 85,
              domainMin: 0,
              domainMax: 100,
              severity: _percentileSeverity(stats.percentilePeso!),
              statusText: '${stats.percentilePeso!.round()}°',
            )
          else if (stats.peso != null)
            RangeBulletBar(
              label: 'Peso',
              valueText: '${stats.peso!.toStringAsFixed(1)} kg',
              severity: Severity.info,
            ),
          if (stats.bmi != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'BMI: ${stats.bmi!.toStringAsFixed(1)}',
                style: AppTheme.tabular(TextStyle(fontSize: 11, color: c.textSecondary)),
              ),
            ),
          if (stats.percentileAltezza == null && stats.percentilePeso == null)
            _CompactEmptyBox(
              icon: Icons.straighten,
              message: 'Aggiungi peso e altezza per calcolare i percentili OMS.',
              actionLabel: 'Registra misura',
              onAction: onAddMeasurement,
            ),
        ],
      );
    }

    // Adulto
    final hasAnyBar = stats.bmi != null || stats.hasComposizione;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (stats.hasSegmentedComposition) ...[
          _SegmentedCompositionBar(
            muscolo: stats.massaMuscolare,
            acqua: stats.acquaCorporea,
            grasso: stats.grassoCorporeo,
          ),
          const SizedBox(height: 10),
        ],
        if (stats.bmi != null)
          RangeBulletBar(
            label: 'BMI',
            valueText: stats.bmi!.toStringAsFixed(1),
            rangeLabel: _fmtRange(stats.bmiRange),
            value: stats.bmi,
            min: stats.bmiRange.min,
            max: stats.bmiRange.max,
            severity: stats.bmiSeverity ?? Severity.info,
            statusText: _rangeStatus(stats.bmi!, stats.bmiRange),
          ),
        if (stats.grassoCorporeo != null && stats.fatRange != null)
          RangeBulletBar(
            label: 'Massa grassa',
            valueText: '${stats.grassoCorporeo!.toStringAsFixed(1)}%',
            rangeLabel: _fmtRange(stats.fatRange!),
            value: stats.grassoCorporeo,
            min: stats.fatRange!.min,
            max: stats.fatRange!.max,
            severity: _rangeSeverity(stats.grassoCorporeo!, stats.fatRange!),
            statusText: _rangeStatus(stats.grassoCorporeo!, stats.fatRange!),
          ),
        if (stats.acquaCorporea != null && stats.waterRange != null)
          RangeBulletBar(
            label: 'Acqua corporea',
            valueText: '${stats.acquaCorporea!.toStringAsFixed(1)}%',
            rangeLabel: _fmtRange(stats.waterRange!),
            value: stats.acquaCorporea,
            min: stats.waterRange!.min,
            max: stats.waterRange!.max,
            severity: _rangeSeverity(stats.acquaCorporea!, stats.waterRange!),
            statusText: _rangeStatus(stats.acquaCorporea!, stats.waterRange!),
          ),
        if (stats.massaMuscolare != null && stats.muscleRange != null)
          RangeBulletBar(
            label: 'Massa muscolare',
            valueText: '${stats.massaMuscolare!.toStringAsFixed(1)}%',
            rangeLabel: _fmtRange(stats.muscleRange!),
            value: stats.massaMuscolare,
            min: stats.muscleRange!.min,
            max: stats.muscleRange!.max,
            severity: _rangeSeverity(stats.massaMuscolare!, stats.muscleRange!),
            statusText: _rangeStatus(stats.massaMuscolare!, stats.muscleRange!),
          ),
        if (stats.massaOssea != null && stats.boneRange != null)
          RangeBulletBar(
            label: 'Massa ossea',
            valueText: '${stats.massaOssea!.toStringAsFixed(1)} kg',
            rangeLabel: _fmtRange(stats.boneRange!),
            value: stats.massaOssea,
            min: stats.boneRange!.min,
            max: stats.boneRange!.max,
            severity: _rangeSeverity(stats.massaOssea!, stats.boneRange!),
            statusText: _rangeStatus(stats.massaOssea!, stats.boneRange!),
          ),
        if (!hasAnyBar)
          _CompactEmptyBox(
            icon: Icons.pie_chart_outline,
            message: stats.peso != null
                ? 'Ultimo peso: ${stats.peso!.toStringAsFixed(1)} kg. Aggiungi altezza o composizione per i range.'
                : 'Aggiungi altezza o composizione corporea per i range.',
            actionLabel: 'Aggiorna misure',
            onAction: onAddMeasurement,
          ),
      ],
    );
  }
}

class _SegmentedCompositionBar extends StatelessWidget {
  final double? muscolo;
  final double? acqua;
  final double? grasso;

  const _SegmentedCompositionBar({
    required this.muscolo,
    required this.acqua,
    required this.grasso,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final items = <({String label, double val, Color color})>[
      if ((muscolo ?? 0) > 0) (label: 'Muscolo', val: muscolo!, color: c.primary),
      if ((acqua ?? 0) > 0) (label: 'Acqua', val: acqua!, color: c.info),
      if ((grasso ?? 0) > 0) (label: 'Grasso', val: grasso!, color: c.accent),
    ];
    if (items.length < 2) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 10,
            child: Row(
              children: items.map((e) {
                return Expanded(
                  flex: (e.val * 10).round().clamp(1, 10000),
                  child: Container(color: e.color),
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: items.map((e) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: e.color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 4),
                Text(
                  '${e.label} ${e.val.toStringAsFixed(1)}%',
                  style: AppTheme.tabular(
                    TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c.textSecondary),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }
}

/// Pannello Referti Medici e parametri chiave / fuori range.
class MemberReportsPanel extends StatelessWidget {
  final Persona persona;
  final MemberDashboardStats stats;
  final VoidCallback onScanReport;
  final VoidCallback onOpenReports;
  final ValueChanged<ParametroStorico> onTapParametro;

  const MemberReportsPanel({
    super.key,
    required this.persona,
    required this.stats,
    required this.onScanReport,
    required this.onOpenReports,
    required this.onTapParametro,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;

    if (stats.referti.isEmpty) {
      return _CompactEmptyBox(
        icon: Icons.document_scanner_outlined,
        message: 'Nessun referto acquisito per ${persona.nome}.',
        actionLabel: 'Scansiona primo referto',
        onAction: onScanReport,
      );
    }

    final hasOut = stats.parametriFuoriRange.isNotEmpty;
    final ringColor = hasOut ? c.warning : c.ok;
    final ringText = stats.parametriValutati > 0
        ? '${stats.parametriNellaNorma}/${stats.parametriValutati}'
        : '${stats.referti.length}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            SizedBox(
              width: 44,
              height: 44,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(
                    value: stats.percentualeNorma ?? 1.0,
                    strokeWidth: 4.5,
                    backgroundColor: c.border,
                    color: ringColor,
                  ),
                  Text(
                    ringText,
                    style: AppTheme.tabular(
                      TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: c.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${stats.referti.length} ${stats.referti.length == 1 ? 'referto' : 'referti'} • Ultimo ${AppDates.date(stats.ultimoReferto!.data)}',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hasOut
                        ? '${stats.parametriFuoriRange.length} ${stats.parametriFuoriRange.length == 1 ? 'valore fuori range' : 'valori fuori range'}'
                        : stats.refertoDatato
                            ? 'Ultimo controllo oltre 12 mesi fa'
                            : 'Tutti i parametri valutati nella norma',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: hasOut || stats.refertoDatato ? FontWeight.w700 : FontWeight.w500,
                      color: hasOut || stats.refertoDatato ? c.warning : c.ok,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (hasOut && stats.refertoDatato) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Ultimo controllo oltre 12 mesi fa',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: c.textSecondary),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        if (stats.parametriInEvidenza.isNotEmpty) ...[
          const SizedBox(height: 8),
          ...stats.parametriInEvidenza.map((p) {
            final v = p.ultimo.valore;
            return RangeBulletBar(
              label: v.nome,
              valueText: v.displayValore,
              rangeLabel: v.displayRange,
              value: v.valoreNumerico,
              min: v.rangeMin,
              max: v.rangeMax,
              severity: v.stato.severity,
              statusText: v.stato.label,
              trend: p.trend,
              onTap: () => onTapParametro(p),
            );
          }),
        ],
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            OutlinedButton.icon(
              onPressed: onScanReport,
              icon: const Icon(Icons.document_scanner_outlined, size: 16),
              label: const Text('Scansiona'),
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
            TextButton(
              onPressed: onOpenReports,
              child: const Text('Tutti i referti'),
            ),
          ],
        ),
      ],
    );
  }
}

/// Pannello Salute: febbre attiva 24-48h e statistiche episodi degli ultimi 12 mesi.
class MemberHealthPanel extends StatelessWidget {
  final Persona persona;
  final MemberDashboardStats stats;
  final ValueChanged<Malattia> onOpenMalattia;
  final VoidCallback onOpenHealthTab;

  const MemberHealthPanel({
    super.key,
    required this.persona,
    required this.stats,
    required this.onOpenMalattia,
    required this.onOpenHealthTab,
  });

  static const _monthLetters = ['G', 'F', 'M', 'A', 'M', 'G', 'L', 'A', 'S', 'O', 'N', 'D'];
  static const _monthNames = [
    'Gen', 'Feb', 'Mar', 'Apr', 'Mag', 'Giu', 'Lug', 'Ago', 'Set', 'Ott', 'Nov', 'Dic',
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final m = stats.malattiaPrincipale;

    final maxCount = stats.episodiPerMese.fold<int>(0, (prev, b) => math.max(prev, b.count));
    final maxBarY = (maxCount < 2 ? 2.0 : maxCount + 0.5);

    final statusSummary = stats.malattieAttive.isNotEmpty
        ? 'In cura (${stats.malattieAttive.length})'
        : stats.giorniSano != null
            ? 'Sano ${stats.giorniSano}g'
            : 'Nessun ep.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (m != null) ...[
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => onOpenMalattia(m),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: c.bgOfSeverity(m.severity),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.ofSeverity(m.severity).withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.nome,
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: c.textPrimary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              'Dal ${AppDates.date(m.dataInizio)} • ${m.durataGiorni}g',
                              style: TextStyle(fontSize: 11, color: c.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      FeverBadge(malattia: m, compact: true),
                      const SizedBox(width: 4),
                      Icon(Icons.chevron_right, size: 16, color: c.textSecondary),
                    ],
                  ),
                  if (stats.serieFebbre.length >= 2) ...[
                    const SizedBox(height: 10),
                    _buildFeverMiniChart(c, stats.serieFebbre),
                  ] else if (stats.serieFebbre.length == 1) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Ultima rilevazione: ${Fever.format(stats.serieFebbre.first.valore)} alle ${AppDates.time(stats.serieFebbre.first.ora)}',
                      style: AppTheme.tabular(TextStyle(fontSize: 11, color: c.textSecondary)),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Row(
          children: [
            Expanded(
              child: _MiniStatBox(
                label: 'Episodi 12m',
                value: '${stats.episodiUltimi12Mesi}',
                color: stats.episodiUltimi12Mesi > 0 ? c.primary : c.ok,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MiniStatBox(
                label: 'Durata media',
                value: stats.durataMediaGiorni12Mesi != null
                    ? '${stats.durataMediaGiorni12Mesi!.toStringAsFixed(1)} g'
                    : '--',
                color: c.info,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MiniStatBox(
                label: 'Stato',
                value: statusSummary,
                color: stats.malattieAttive.isNotEmpty ? c.ofSeverity(stats.severity) : c.ok,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                'Episodi ultimi 12 mesi',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c.textSecondary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: onOpenHealthTab,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Storico salute', style: TextStyle(fontSize: 11)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 96,
          child: BarChart(
            BarChartData(
              maxY: maxBarY,
              alignment: BarChartAlignment.spaceAround,
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 18,
                    getTitlesWidget: (value, _) {
                      final idx = value.toInt();
                      if (idx < 0 || idx >= stats.episodiPerMese.length) {
                        return const SizedBox.shrink();
                      }
                      final mNum = stats.episodiPerMese[idx].month;
                      return Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          _monthLetters[(mNum - 1).clamp(0, 11)],
                          style: AppTheme.tabular(TextStyle(fontSize: 9, color: c.textSecondary)),
                        ),
                      );
                    },
                  ),
                ),
              ),
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (_) => c.textPrimary,
                  getTooltipItem: (group, _, rod, __) {
                    final idx = group.x.toInt();
                    if (idx < 0 || idx >= stats.episodiPerMese.length) return null;
                    final b = stats.episodiPerMese[idx];
                    return BarTooltipItem(
                      '${_monthNames[(b.month - 1).clamp(0, 11)]} ${b.year}: ${b.count} ep.',
                      TextStyle(color: c.surface, fontWeight: FontWeight.w700, fontSize: 11),
                    );
                  },
                ),
              ),
              barGroups: List.generate(stats.episodiPerMese.length, (i) {
                final b = stats.episodiPerMese[i];
                final isCurrentMonthWithActive =
                    i == stats.episodiPerMese.length - 1 && stats.malattieAttive.isNotEmpty;
                return BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: b.count.toDouble(),
                      width: 10,
                      color: isCurrentMonthWithActive ? c.warning : c.primary,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      backDrawRodData: BackgroundBarChartRodData(
                        show: true,
                        toY: maxBarY,
                        color: c.surfaceAlt,
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeverMiniChart(AppColors c, List<MisurazioneFebbre> punti) {
    final vals = punti.map((p) => p.valore);
    var minY = math.min(vals.reduce(math.min), Fever.alta) - 0.4;
    var maxY = math.max(vals.reduce(math.max), Fever.alta) + 0.4;
    if (maxY - minY < 0.8) {
      minY -= 0.4;
      maxY += 0.4;
    }

    return SizedBox(
      height: 135,
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(color: c.border, strokeWidth: 0.8),
          ),
          extraLinesData: ExtraLinesData(
            horizontalLines: [
              HorizontalLine(
                y: Fever.alta,
                color: c.critical.withValues(alpha: 0.5),
                strokeWidth: 1.4,
                dashArray: const [4, 4],
              ),
            ],
          ),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                getTitlesWidget: (v, _) => Text(
                  '${v.toStringAsFixed(1)}°',
                  style: AppTheme.tabular(TextStyle(fontSize: 9, color: c.textSecondary)),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 20,
                interval: (punti.length / 4).ceilToDouble().clamp(1, 99),
                getTitlesWidget: (v, _) {
                  final i = v.toInt();
                  if (i < 0 || i >= punti.length) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      AppDates.time(punti[i].ora),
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
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => c.textPrimary,
              getTooltipItems: (touched) => touched.map((spot) {
                final idx = spot.x.toInt();
                final when = (idx >= 0 && idx < punti.length)
                    ? '${AppDates.short(punti[idx].ora)} ${AppDates.time(punti[idx].ora)}\n'
                    : '';
                return LineTooltipItem(
                  '$when${Fever.format(spot.y)}',
                  TextStyle(color: c.surface, fontWeight: FontWeight.w700, fontSize: 11),
                );
              }).toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: List.generate(punti.length, (i) => FlSpot(i.toDouble(), punti[i].valore)),
              isCurved: true,
              preventCurveOverShooting: true,
              color: c.accent,
              barWidth: 2.6,
              dotData: FlDotData(
                show: true,
                getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                  radius: 3.0,
                  color: c.accent,
                  strokeColor: c.surface,
                  strokeWidth: 1.4,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                color: c.accent.withValues(alpha: 0.14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniStatBox({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: c.textSecondary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppTheme.tabular(
              TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _CompactEmptyBox extends StatelessWidget {
  final IconData icon;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  const _CompactEmptyBox({
    required this.icon,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, size: 22, color: c.textSecondary),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: c.textSecondary),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: onAction,
            style: OutlinedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            ),
            child: Text(actionLabel, style: const TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
