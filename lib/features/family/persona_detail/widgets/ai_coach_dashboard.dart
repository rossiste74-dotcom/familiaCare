import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../../../../core/ui/ui.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../data/models/ai_health_report.dart';
import '../../../../data/models/persona.dart';
import '../../../../data/models/referto_medico.dart';
import '../../../../data/services/ai_report_parser.dart';

/// Dashboard interattiva "Coach Dashboard" (Variante A) per l'Analisi AI Gemini.
class AiCoachDashboard extends StatefulWidget {
  final Persona persona;
  final List<RefertoMedico> referti;
  final bool loading;
  final String? errorMessage;
  final VoidCallback onGenerate;

  const AiCoachDashboard({
    super.key,
    required this.persona,
    required this.referti,
    required this.loading,
    this.errorMessage,
    required this.onGenerate,
  });

  @override
  State<AiCoachDashboard> createState() => _AiCoachDashboardState();
}

class _AiCoachDashboardState extends State<AiCoachDashboard> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    final parsed = AiReportParser.tryParse(widget.persona.ultimaAnalisiAi);
    final hasErrorState = widget.errorMessage != null || (parsed?.isError ?? false);
    final effectiveError = widget.errorMessage ?? (parsed?.isError == true ? parsed!.sintesi : null);
    final report = (parsed != null && !parsed.isError) ? parsed : null;

    if (widget.loading && report == null) {
      return const _LoadingCard();
    }

    if (report == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasErrorState && effectiveError != null) ...[
            _ErrorBanner(message: effectiveError, onRetry: widget.onGenerate),
            const SizedBox(height: 12),
          ],
          _EmptyCard(onGenerate: widget.onGenerate),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.loading) ...[
          const _LoadingCard(compact: true),
          const SizedBox(height: 12),
        ],
        if (hasErrorState && effectiveError != null && !widget.loading) ...[
          _ErrorBanner(message: effectiveError, onRetry: widget.onGenerate),
          const SizedBox(height: 12),
        ],
        _HeroCoachCard(
          report: report,
          loading: widget.loading,
          onGenerate: widget.onGenerate,
        ),
        ..._buildPrioritySection(report),
        const SizedBox(height: 12),
        _SegmentedTabBar(
          selectedIndex: _selectedTab,
          onChanged: (idx) => setState(() => _selectedTab = idx),
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: switch (_selectedTab) {
            0 => KeyedSubtree(
                key: const ValueKey('tab-corpo'),
                child: _BodyReportsTab(
                  persona: widget.persona,
                  referti: widget.referti,
                  report: report,
                ),
              ),
            1 => KeyedSubtree(
                key: const ValueKey('tab-nutrizione'),
                child: _NutritionTab(
                  persona: widget.persona,
                  report: report,
                  onGenerate: widget.onGenerate,
                ),
              ),
            _ => KeyedSubtree(
                key: const ValueKey('tab-allenamento'),
                child: _WorkoutTab(
                  persona: widget.persona,
                  report: report,
                  onGenerate: widget.onGenerate,
                ),
              ),
          },
        ),
      ],
    );
  }

  List<Widget> _buildPrioritySection(AiHealthReport report) {
    final tags = _effectivePriorities(report);
    if (tags.isEmpty) return const [];
    return [
      const SizedBox(height: 12),
      SizedBox(
        height: 32,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: tags.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final t = tags[index];
            return StatusChip(
              label: t.label,
              severity: t.severity,
              compact: true,
            );
          },
        ),
      ),
    ];
  }

  List<AiPriorityTag> _effectivePriorities(AiHealthReport report) {
    if (report.priorita.isNotEmpty) return report.priorita;

    // Fallback utile per report Markdown storici prima della rigenerazione.
    final fallback = <AiPriorityTag>[];
    final outOfRange = aggregaParametri(widget.referti)
        .where((p) => p.ultimo.valore.stato.isFuoriRange)
        .take(2);
    for (final p in outOfRange) {
      final stato = p.ultimo.valore.stato;
      fallback.add(
        AiPriorityTag(
          label: '${p.nome} ${stato.label.toLowerCase()}',
          severity: stato.severity,
        ),
      );
    }
    if (widget.persona.intolleranze?.trim().isNotEmpty ?? false) {
      fallback.add(
        AiPriorityTag(
          label: 'Intolleranza: ${widget.persona.intolleranze!.trim()}',
          severity: Severity.critical,
        ),
      );
    }
    if (widget.persona.allergie?.trim().isNotEmpty ?? false) {
      fallback.add(
        AiPriorityTag(
          label: 'Allergie: ${widget.persona.allergie!.trim()}',
          severity: Severity.critical,
        ),
      );
    }
    return fallback;
  }
}

class _LoadingCard extends StatelessWidget {
  final bool compact;
  const _LoadingCard({this.compact = false});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            c.primary.withValues(alpha: isDark ? 0.20 : 0.08),
            c.surface,
          ],
        ),
      ),
      padding: EdgeInsets.symmetric(horizontal: 18, vertical: compact ? 16 : 28),
      child: compact
          ? Row(
              children: [
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'Aggiornamento analisi AI Gemini in corso...',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.textPrimary),
                  ),
                ),
              ],
            )
          : Column(
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(
                  'Gemini sta elaborando la Coach Dashboard...',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.textPrimary),
                ),
                const SizedBox(height: 6),
                Text(
                  'Analisi di composizione corporea, referti, nutrizione e piano di allenamento.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: c.textSecondary, height: 1.4),
                ),
              ],
            ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final VoidCallback onGenerate;
  const _EmptyCard({required this.onGenerate});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            c.primary.withValues(alpha: isDark ? 0.22 : 0.10),
            c.surface,
          ],
        ),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.auto_awesome, size: 28, color: c.primary),
          ),
          const SizedBox(height: 12),
          Text(
            'Coach Dashboard AI',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: c.textPrimary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Genera un report personalizzato organizzato in schede su stato fisico, referti, nutrizione e allenamento.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: c.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: const [
              StatusChip(label: 'Corpo & Referti', severity: Severity.info, compact: true),
              StatusChip(label: 'Nutrizione', severity: Severity.ok, compact: true),
              StatusChip(label: 'Allenamento', severity: Severity.warning, compact: true),
            ],
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: onGenerate,
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Genera analisi AI'),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorBanner({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.criticalBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.critical.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, size: 18, color: c.critical),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(fontSize: 12, color: c.textPrimary, height: 1.35),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: c.critical,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Riprova', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class _HeroCoachCard extends StatelessWidget {
  final AiHealthReport report;
  final bool loading;
  final VoidCallback onGenerate;

  const _HeroCoachCard({
    required this.report,
    required this.loading,
    required this.onGenerate,
  });

  Future<void> _copyReport(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: report.toPlainText()));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Analisi copiata negli appunti')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dateChipText = report.generatedAt != null
        ? 'Aggiornata · ${AppDates.date(report.generatedAt!)}'
        : (report.isLegacyMarkdown ? 'Report testuale' : 'Analisi Gemini');

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            c.primary.withValues(alpha: isDark ? 0.22 : 0.10),
            c.surface,
          ],
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: c.surfaceAlt,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: c.border),
                  ),
                  child: Text(
                    dateChipText,
                    style: AppTheme.tabular(
                      TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: c.textSecondary,
                      ),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _CompactActionChip(
                icon: Icons.copy_rounded,
                label: 'Copia',
                bg: c.surfaceAlt,
                fg: c.textPrimary,
                onTap: () => _copyReport(context),
              ),
              const SizedBox(width: 6),
              _CompactActionChip(
                icon: Icons.refresh_rounded,
                label: 'Rigenera',
                bg: c.primarySoft,
                fg: c.primary,
                onTap: loading ? null : onGenerate,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _ScoreRing(score: report.score),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.titoloStato.toUpperCase(),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                        color: c.primary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      report.sintesi.isNotEmpty
                          ? report.sintesi
                          : 'Analisi AI disponibile nelle schede sottostanti.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: c.textPrimary,
                      ),
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompactActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;
  final VoidCallback? onTap;

  const _CompactActionChip({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: fg),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScoreRing extends StatelessWidget {
  final int? score;
  const _ScoreRing({required this.score});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;

    if (score == null) {
      return Container(
        width: 78,
        height: 78,
        decoration: BoxDecoration(
          color: c.primarySoft,
          shape: BoxShape.circle,
          border: Border.all(color: c.primary.withValues(alpha: 0.35), width: 2),
        ),
        child: Icon(Icons.auto_awesome, size: 30, color: c.primary),
      );
    }

    final target = score!.clamp(0, 100);
    final ringColor = target >= 75
        ? c.primary
        : (target >= 55 ? c.warning : c.critical);

    return SizedBox(
      width: 80,
      height: 80,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: target / 100),
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeOutCubic,
        builder: (context, progress, _) {
          return CustomPaint(
            painter: _ScoreRingPainter(
              progress: progress,
              trackColor: c.surfaceAlt,
              progressColor: ringColor,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$target',
                    style: AppTheme.tabular(
                      TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        height: 1.0,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    '/100',
                    style: AppTheme.tabular(
                      TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: c.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ScoreRingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;

  _ScoreRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 7.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final activePaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScoreRingPainter old) =>
      old.progress != progress ||
      old.trackColor != trackColor ||
      old.progressColor != progressColor;
}

class _SegmentedTabBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const _SegmentedTabBar({
    required this.selectedIndex,
    required this.onChanged,
  });

  static const _labels = ['Corpo & Referti', 'Nutrizione', 'Allenamento'];

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: List.generate(_labels.length, (idx) {
          final active = idx == selectedIndex;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(idx),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
                decoration: BoxDecoration(
                  color: active ? c.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _labels[idx],
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                      color: active ? Colors.white : c.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _BodyReportsTab extends StatelessWidget {
  final Persona persona;
  final List<RefertoMedico> referti;
  final AiHealthReport report;

  const _BodyReportsTab({
    required this.persona,
    required this.referti,
    required this.report,
  });

  List<AiBodyMetric> _effectiveMetrics() {
    if (report.metricheCorpo.isNotEmpty) {
      return report.metricheCorpo.take(3).toList();
    }
    final last = persona.ultimaMisurazione;
    if (last == null) return const [];

    final out = <AiBodyMetric>[];
    if (last.bmi != null) {
      final bmi = last.bmi!;
      final (stato, sev) = bmi < 18.5
          ? ('Sottopeso', Severity.warning)
          : (bmi < 25 ? ('Normopeso', Severity.ok) : ('Attenzione', Severity.warning));
      out.add(AiBodyMetric(
        label: 'BMI',
        valore: bmi.toStringAsFixed(1),
        statoLabel: stato,
        severity: sev,
      ));
    }
    if (last.grassoCorporeo != null) {
      out.add(AiBodyMetric(
        label: 'Grasso',
        valore: '${last.grassoCorporeo!.toStringAsFixed(1)}%',
        statoLabel: 'Rilevato',
        severity: Severity.info,
      ));
    }
    if (last.massaMuscolare != null) {
      out.add(AiBodyMetric(
        label: 'Muscolo',
        valore: '${last.massaMuscolare!.toStringAsFixed(1)}%',
        statoLabel: 'Rilevato',
        severity: Severity.info,
      ));
    }
    if (out.isEmpty && last.peso != null) {
      out.add(AiBodyMetric(
        label: 'Peso',
        valore: '${last.peso!.toStringAsFixed(1)} kg',
        statoLabel: 'Ultima misura',
        severity: Severity.ok,
      ));
    }
    if (out.length < 3 && last.altezza != null) {
      out.add(AiBodyMetric(
        label: 'Altezza',
        valore: '${last.altezza!.toStringAsFixed(0)} cm',
        statoLabel: 'Ultima misura',
        severity: Severity.info,
      ));
    }
    return out.take(3).toList();
  }

  List<AiLabAlert> _effectiveAlerts() {
    if (report.refertiAlert.isNotEmpty) return report.refertiAlert;
    return aggregaParametri(referti)
        .where((p) => p.ultimo.valore.stato.isFuoriRange)
        .take(4)
        .map((p) {
          final v = p.ultimo.valore;
          return AiLabAlert(
            parametro: p.nome,
            valore: v.displayValore,
            riferimento: v.displayRange,
            stato: v.stato.label,
            severity: v.stato.severity,
          );
        })
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final metrics = _effectiveMetrics();
    final alerts = _effectiveAlerts();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (metrics.isNotEmpty) ...[
          Row(
            children: [
              for (int i = 0; i < metrics.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: _MiniKpiCard(metric: metrics[i])),
              ],
            ],
          ),
          const SizedBox(height: 10),
        ],
        if (alerts.isNotEmpty) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Referti da monitorare',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: c.textPrimary),
                  ),
                  const SizedBox(height: 10),
                  for (int i = 0; i < alerts.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    _LabAlertRow(alert: alerts[i]),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (report.osservazioniCorpo.isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Osservazioni chiave',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: c.textPrimary),
                  ),
                  const SizedBox(height: 10),
                  for (int i = 0; i < report.osservazioniCorpo.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            report.osservazioniCorpo[i],
                            style: TextStyle(fontSize: 13, height: 1.4, color: c.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          )
        else if (report.isLegacyMarkdown && (report.legacyCorpoMarkdown?.isNotEmpty ?? false))
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: _StyledMarkdown(data: report.legacyCorpoMarkdown!),
            ),
          )
        else if (metrics.isEmpty && alerts.isEmpty)
          const EmptyState(
            compact: true,
            icon: Icons.monitor_heart_outlined,
            title: 'Nessun dettaglio corporeo',
            subtitle: 'Aggiungi una misurazione o un referto medico e rigenera.',
          ),
      ],
    );
  }
}

class _MiniKpiCard extends StatelessWidget {
  final AiBodyMetric metric;
  const _MiniKpiCard({required this.metric});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final tone = c.ofSeverity(metric.severity);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              metric.label,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.textSecondary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              metric.valore,
              style: AppTheme.tabular(
                TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c.textPrimary),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              metric.statoLabel,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: tone),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _LabAlertRow extends StatelessWidget {
  final AiLabAlert alert;
  const _LabAlertRow({required this.alert});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final fg = c.ofSeverity(alert.severity);
    final bg = c.bgOfSeverity(alert.severity);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: fg.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${alert.parametro} · ${alert.valore}',
                  style: AppTheme.tabular(
                    TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.textPrimary),
                  ),
                ),
              ),
              if (alert.stato.isNotEmpty) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    alert.stato,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
                  ),
                ),
              ],
            ],
          ),
          if (alert.riferimento.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              'Rif. ${alert.riferimento}',
              style: AppTheme.tabular(TextStyle(fontSize: 12, color: c.textSecondary)),
            ),
          ],
          if (alert.nota.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              alert.nota,
              style: TextStyle(fontSize: 12, color: c.textPrimary, height: 1.35),
            ),
          ],
        ],
      ),
    );
  }
}

class _NutritionTab extends StatelessWidget {
  final Persona persona;
  final AiHealthReport report;
  final VoidCallback onGenerate;

  const _NutritionTab({
    required this.persona,
    required this.report,
    required this.onGenerate,
  });

  String? _effectiveConstraints() {
    final fromReport = report.nutrizione.vincoliLabel?.trim();
    if (fromReport != null && fromReport.isNotEmpty) return fromReport;
    final parts = <String>[];
    if (persona.allergie?.trim().isNotEmpty ?? false) {
      parts.add('Allergie: ${persona.allergie!.trim()}');
    }
    if (persona.intolleranze?.trim().isNotEmpty ?? false) {
      parts.add('Intolleranze: ${persona.intolleranze!.trim()}');
    }
    return parts.isEmpty ? null : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final nut = report.nutrizione;
    final constraints = _effectiveConstraints();

    if (report.isLegacyMarkdown && nut.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.restaurant_menu_rounded, color: c.primary, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Scheda Nutrizione strutturata disponibile rigenerando',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.textPrimary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Questo report è stato salvato nel formato testuale precedente e mostra dieta e stato fisico insieme nel tab "Corpo & Referti". Premi Rigenera per separare automaticamente i consigli alimentari.',
                style: TextStyle(fontSize: 12, color: c.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onGenerate,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Rigenera analisi'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (constraints != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: c.criticalBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.critical.withValues(alpha: 0.35)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded, size: 18, color: c.critical),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    constraints,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.textPrimary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (nut.daPrivilegiare.isNotEmpty) ...[
          _BulletCard(
            title: 'Da privilegiare',
            icon: Icons.check_circle_outline_rounded,
            accent: c.ok,
            items: nut.daPrivilegiare,
          ),
          const SizedBox(height: 10),
        ],
        if (nut.daLimitare.isNotEmpty) ...[
          _BulletCard(
            title: 'Da limitare',
            icon: Icons.do_not_disturb_on_outlined,
            accent: c.critical,
            items: nut.daLimitare,
          ),
          const SizedBox(height: 10),
        ],
        if (nut.idratazioneTiming != null && nut.idratazioneTiming!.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.surfaceAlt,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.water_drop_outlined, size: 16, color: c.info),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Idratazione & Timing',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: c.info),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  nut.idratazioneTiming!,
                  style: TextStyle(fontSize: 13, height: 1.4, color: c.textSecondary),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _BulletCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color accent;
  final List<String> items;

  const _BulletCard({
    required this.title,
    required this.icon,
    required this.accent,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: accent),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (int i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('•', style: TextStyle(color: accent, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      items[i],
                      style: TextStyle(fontSize: 13, height: 1.4, color: c.textSecondary),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _WorkoutTab extends StatelessWidget {
  final Persona persona;
  final AiHealthReport report;
  final VoidCallback onGenerate;

  const _WorkoutTab({
    required this.persona,
    required this.report,
    required this.onGenerate,
  });

  Color _phaseColor(AppColors c, AiWorkoutBlock block, int index, int total) {
    final lower = block.fase.toLowerCase();
    if (lower.contains('riscald') || lower.contains('warm')) return c.info;
    if (lower.contains('defatic') || lower.contains('stretch') || lower.contains('cool')) {
      return c.ok;
    }
    if (index == 0 && total > 2) return c.info;
    if (index == total - 1 && total > 2) return c.ok;
    return c.accent;
  }

  String _fallbackSubtitle() {
    final pref = persona.preferenzaAllenamento?.trim() ?? '';
    final dur = persona.durataAllenamento?.trim() ?? '';
    if (pref.isNotEmpty && dur.isNotEmpty) return '$pref · $dur';
    if (pref.isNotEmpty) return pref;
    if (dur.isNotEmpty) return dur;
    return 'Scheda personalizzata';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final workout = report.allenamento;

    if (report.isLegacyMarkdown && workout.blocchi.isEmpty) {
      if (report.legacyAllenamentoMarkdown?.isNotEmpty ?? false) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _fallbackSubtitle(),
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: c.accent),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: onGenerate,
                          icon: const Icon(Icons.refresh, size: 15),
                          label: const Text('Struttura'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    _StyledMarkdown(data: report.legacyAllenamentoMarkdown!),
                  ],
                ),
              ),
            ),
          ],
        );
      }

      return EmptyState(
        compact: true,
        icon: Icons.fitness_center_rounded,
        title: 'Scheda non separata nel report precedente',
        subtitle: 'Rigenera l’analisi per ottenere blocchi, serie e recuperi dedicati.',
        actionLabel: 'Rigenera',
        onAction: onGenerate,
      );
    }

    final bannerTitle = (workout.titolo?.isNotEmpty ?? false) ? workout.titolo! : _fallbackSubtitle();
    final bannerSub = workout.sottotitolo;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: c.accentSoft,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.accent.withValues(alpha: 0.45)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bannerTitle,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: c.accent),
                    ),
                    if (bannerSub != null && bannerSub.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        bannerSub,
                        style: TextStyle(fontSize: 12, color: c.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
              if (workout.blocchi.isNotEmpty) ...[
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${workout.blocchi.length} blocchi',
                    style: AppTheme.tabular(
                      TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.textPrimary),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (workout.valutazioneAttivita != null && workout.valutazioneAttivita!.isNotEmpty) ...[
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                workout.valutazioneAttivita!,
                style: TextStyle(fontSize: 13, height: 1.4, color: c.textSecondary),
              ),
            ),
          ),
        ],
        for (int i = 0; i < workout.blocchi.length; i++) ...[
          const SizedBox(height: 10),
          _WorkoutBlockCard(
            block: workout.blocchi[i],
            phaseColor: _phaseColor(c, workout.blocchi[i], i, workout.blocchi.length),
          ),
        ],
      ],
    );
  }
}

class _WorkoutBlockCard extends StatelessWidget {
  final AiWorkoutBlock block;
  final Color phaseColor;

  const _WorkoutBlockCard({
    required this.block,
    required this.phaseColor,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    block.fase,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: phaseColor),
                  ),
                ),
                if (block.durata.isNotEmpty)
                  Text(
                    block.durata,
                    style: AppTheme.tabular(
                      TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.textSecondary),
                    ),
                  ),
              ],
            ),
            if (block.descrizione != null && block.descrizione!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                block.descrizione!,
                style: TextStyle(fontSize: 12, height: 1.4, color: c.textSecondary),
              ),
            ],
            if (block.esercizi.isNotEmpty) ...[
              const SizedBox(height: 10),
              for (int i = 0; i < block.esercizi.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                _ExerciseTile(exercise: block.esercizi[i]),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _ExerciseTile extends StatelessWidget {
  final AiExercise exercise;
  const _ExerciseTile({required this.exercise});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  exercise.nome,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.textPrimary),
                ),
              ),
              if (exercise.serieRip.isNotEmpty || exercise.recupero.isNotEmpty) ...[
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 150),
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                    if (exercise.serieRip.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: c.primarySoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          exercise.serieRip,
                          style: AppTheme.tabular(
                            TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.primary),
                          ),
                        ),
                      ),
                    if (exercise.recupero.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          exercise.recupero,
                          style: AppTheme.tabular(
                            TextStyle(fontSize: 12, color: c.textSecondary),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          if (exercise.note != null && exercise.note!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              exercise.note!,
              style: TextStyle(fontSize: 12, color: c.textSecondary, height: 1.35),
            ),
          ],
        ],
      ),
    );
  }
}

class _StyledMarkdown extends StatelessWidget {
  final String data;
  const _StyledMarkdown({required this.data});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return MarkdownBody(
      data: data,
      selectable: true,
      styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
        h3: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: c.primary),
        h4: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.textPrimary),
        p: TextStyle(fontSize: 13, color: c.textSecondary, height: 1.45),
        strong: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary),
        listBullet: TextStyle(color: c.primary),
      ),
    );
  }
}
