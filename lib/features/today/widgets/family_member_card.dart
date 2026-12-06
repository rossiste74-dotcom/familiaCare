import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/ui/ui.dart';
import '../../../core/utils/app_dates.dart';
import '../../../core/utils/health.dart';
import '../../../data/app_store.dart';
import '../../../data/models/malattia.dart';
import '../../../data/models/persona.dart';
import '../../../data/models/referto_medico.dart';
import '../../care/malattia_detail_screen.dart';
import '../../care/sheets/malattia_sheets.dart';
import '../../family/persona_detail/persona_detail_screen.dart';
import '../../family/widgets/aggiungi_misurazione_dialog.dart';
import '../../reports/parametro_history_screen.dart';
import '../../reports/referto_scan_screen.dart';
import '../models/member_dashboard_stats.dart';
import 'member_chart_widgets.dart';

/// Card familiare evoluta ed espandibile per la schermata Oggi (Home).
class FamilyMemberCard extends StatefulWidget {
  final Persona persona;
  final MemberDashboardStats stats;
  final bool initiallyExpanded;

  const FamilyMemberCard({
    super.key,
    required this.persona,
    required this.stats,
    this.initiallyExpanded = false,
  });

  @override
  State<FamilyMemberCard> createState() => _FamilyMemberCardState();
}

class _FamilyMemberCardState extends State<FamilyMemberCard> {
  late bool _expanded;
  late MemberChartTab _activeTab;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
    _activeTab = widget.stats.defaultExpandedTab;
  }

  @override
  void didUpdateWidget(covariant FamilyMemberCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.persona.id != widget.persona.id) {
      _activeTab = widget.stats.defaultExpandedTab;
    }
  }

  void _expandTo(MemberChartTab tab) {
    setState(() {
      if (_expanded && _activeTab == tab) {
        _expanded = false;
      } else {
        _activeTab = tab;
        _expanded = true;
      }
    });
  }

  void _openDetailTab(int initialTab, {bool withHero = false}) {
    final id = widget.persona.id;
    if (id == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PersonaDetailScreen(
          personaId: id,
          initialTab: initialTab,
          heroTag: withHero ? 'today_persona_$id' : null,
        ),
      ),
    );
  }

  void _openMalattia(Malattia m) {
    if (m.id == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MalattiaDetailScreen(malattiaId: m.id!)),
    );
  }

  void _openParametroHistory(ParametroStorico p) {
    final id = widget.persona.id;
    if (id == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ParametroHistoryScreen(
          personaId: id,
          chiaveParametro: p.chiave,
        ),
      ),
    );
  }

  Future<void> _addMeasurement() async {
    final id = widget.persona.id;
    if (id == null) return;
    final store = context.read<AppStore>();
    final res = await showAddMisurazioneSheet(context, personaId: id);
    if (res != null && mounted) {
      await store.addMisurazioneCrescita(res);
    }
  }

  Future<void> _scanReport() async {
    final id = widget.persona.id;
    if (id == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RefertoScanScreen(personaId: id)),
    );
  }

  Future<void> _showMemberQuickActions() async {
    final id = widget.persona.id;
    if (id == null) return;
    final store = context.read<AppStore>();
    final s = widget.stats;
    final activeMalattia = s.malattiaPrincipale;

    final action = await showAppBottomSheet<String>(
      context: context,
      title: 'Azioni per ${widget.persona.nome}',
      subtitle: 'Registrazione rapida senza cambiare profilo',
      builder: (ctx) {
        final c = ctx.appColors;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (activeMalattia != null) ...[
              _MemberActionTile(
                icon: Icons.thermostat,
                color: c.critical,
                title: 'Misura febbre',
                subtitle: activeMalattia.nome,
                onTap: () => Navigator.pop(ctx, 'febbre'),
              ),
              _MemberActionTile(
                icon: Icons.medication_outlined,
                color: c.primary,
                title: 'Registra dose',
                subtitle: activeMalattia.nome,
                onTap: () => Navigator.pop(ctx, 'dose'),
              ),
            ],
            _MemberActionTile(
              icon: Icons.monitor_weight_outlined,
              color: c.ok,
              title: 'Nuova misurazione',
              subtitle: 'Peso, altezza o composizione corporea',
              onTap: () => Navigator.pop(ctx, 'crescita'),
            ),
            _MemberActionTile(
              icon: Icons.document_scanner_outlined,
              color: c.primary,
              title: 'Scansiona referto',
              subtitle: 'Fotografa analisi e aggiorna lo storico',
              onTap: () => Navigator.pop(ctx, 'referto'),
            ),
            _MemberActionTile(
              icon: Icons.healing_outlined,
              color: c.warning,
              title: 'Nuova malattia',
              subtitle: 'Avvia monitoraggio sintomi e terapie',
              onTap: () => Navigator.pop(ctx, 'malattia'),
            ),
            _MemberActionTile(
              icon: Icons.person_outline,
              color: c.info,
              title: 'Apri profilo',
              subtitle: 'Scheda completa di ${widget.persona.nome}',
              onTap: () => Navigator.pop(ctx, 'profilo'),
            ),
          ],
        );
      },
    );

    if (!mounted || action == null) return;

    switch (action) {
      case 'febbre':
        if (activeMalattia?.id != null) {
          await showAddFebbreSheet(context, malattiaId: activeMalattia!.id!);
        }
        break;
      case 'dose':
        if (activeMalattia != null) {
          await showAddSomministrazioneSheet(context, malattia: activeMalattia);
        }
        break;
      case 'crescita':
        final res = await showAddMisurazioneSheet(context, personaId: id);
        if (res != null && mounted) {
          await store.addMisurazioneCrescita(res);
        }
        break;
      case 'referto':
        await _scanReport();
        break;
      case 'malattia':
        await showAddMalattiaSheet(context, initialPersonaId: id);
        break;
      case 'profilo':
        _openDetailTab(PersonaDetailScreen.tabOverview, withHero: true);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final p = widget.persona;
    final s = widget.stats;

    final String subtitleText;
    if (s.malattiaPrincipale != null) {
      subtitleText = '${p.etaLabel} • ${s.malattiaPrincipale!.nome}';
    } else if (s.giorniSano != null) {
      subtitleText = '${p.etaLabel} • Sano da ${s.giorniSano}g';
    } else {
      subtitleText = p.etaLabel;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Header
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _openDetailTab(PersonaDetailScreen.tabOverview, withHero: true),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          PersonAvatar(
                            persona: p,
                            radius: 22,
                            heroTag: 'today_persona_${p.id}',
                            showStatusDot: true,
                            severity: s.severity,
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.nome,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: c.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  subtitleText,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: s.malattiaPrincipale != null
                                        ? c.ofSeverity(s.severity)
                                        : c.textSecondary,
                                    fontWeight: s.malattiaPrincipale != null
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _buildStatusBadge(s),
                const SizedBox(width: 2),
                IconButton(
                  onPressed: p.id == null ? null : _showMemberQuickActions,
                  tooltip: 'Azioni rapide per ${p.nome}',
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.all(6),
                  constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                  icon: Icon(Icons.add_circle_outline, color: c.primary, size: 22),
                ),
              ],
            ),

            // 2. Fascia Alert / Dose personale
            if ((p.allergie?.trim().isNotEmpty ?? false) ||
                (p.intolleranze?.trim().isNotEmpty ?? false)) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (p.allergie?.trim().isNotEmpty ?? false)
                    StatusChip(
                      label: 'Allergie: ${p.allergie!.trim()}',
                      severity: Severity.critical,
                      icon: Icons.warning_amber_rounded,
                      compact: true,
                    ),
                  if (p.intolleranze?.trim().isNotEmpty ?? false)
                    StatusChip(
                      label: 'Intoll.: ${p.intolleranze!.trim()}',
                      severity: Severity.warning,
                      icon: Icons.no_food_outlined,
                      compact: true,
                    ),
                ],
              ),
            ],

            if (s.prossimaDose != null) ...[
              const SizedBox(height: 8),
              _buildDoseBanner(c, s.prossimaDose!),
            ],

            // 3. Riga 3 Mini-KPI compatti
            const SizedBox(height: 10),
            _buildKpiRow(c, s),

            // 4. Footer compatto (Sport & AI + Toggle Grafici)
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: (s.hasSport || s.hasAiAnalysis)
                      ? InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => _openDetailTab(PersonaDetailScreen.tabFitness),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                            child: Row(
                              children: [
                                Icon(Icons.fitness_center, size: 14, color: c.primary),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    _sportFooterLabel(s),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: c.textSecondary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (s.hasAiAnalysis) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: c.primarySoft,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      'AI',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: c.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        )
                      : InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => _openDetailTab(PersonaDetailScreen.tabOverview, withHero: true),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                            child: Text(
                              'Apri profilo →',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: c.textSecondary,
                              ),
                            ),
                          ),
                        ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => setState(() => _expanded = !_expanded),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                    decoration: BoxDecoration(
                      color: _expanded ? c.primarySoft : c.surfaceAlt,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: _expanded ? c.primary.withValues(alpha: 0.45) : c.border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Grafici',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _expanded ? c.primary : c.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 3),
                        Icon(
                          _expanded ? Icons.expand_less : Icons.expand_more,
                          size: 16,
                          color: _expanded ? c.primary : c.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // 5. Sezione espansa con 4 tab e grafici interattivi
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeInOut,
              alignment: Alignment.topCenter,
              child: !_expanded
                  ? const SizedBox.shrink()
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Divider(height: 20),
                        _buildExpandedTabBar(c, s),
                        const SizedBox(height: 12),
                        _buildExpandedContent(s),
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () => _openDetailTab(_personaTabForChartTab(_activeTab)),
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            ),
                            child: const Text('Apri dettaglio completo →', style: TextStyle(fontSize: 12)),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(MemberDashboardStats s) {
    if (s.malattiaPrincipale != null && s.ultimaTemperatura != null) {
      return FeverBadge(malattia: s.malattiaPrincipale!, compact: true);
    }
    if (s.malattieAttive.isNotEmpty) {
      return StatusChip(label: 'In cura', severity: s.severity, compact: true);
    }
    if (s.parametriFuoriRange.isNotEmpty) {
      return StatusChip(
        label: '${s.parametriFuoriRange.length} ${s.parametriFuoriRange.length == 1 ? 'esame' : 'esami'}',
        severity: Severity.warning,
        compact: true,
      );
    }
    return const StatusChip(label: 'OK', severity: Severity.ok, compact: true);
  }

  Widget _buildDoseBanner(AppColors c, ProssimaDose dose) {
    final sev = dose.inRitardo ? Severity.critical : Severity.warning;
    final fg = c.ofSeverity(sev);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _openMalattia(dose.malattia),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: c.bgOfSeverity(sev),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: fg.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.medication_outlined, size: 15, color: fg),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                '${dose.medicinale.nome}${dose.dose.isNotEmpty ? ' (${dose.dose})' : ''}',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.textPrimary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              dose.inRitardo ? 'In ritardo (${AppDates.relative(dose.ora)})' : AppDates.relative(dose.ora),
              style: AppTheme.tabular(
                TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: fg),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKpiRow(AppColors c, MemberDashboardStats s) {
    // KPI 1: Corpo / Crescita
    final String kpi1Label;
    final String kpi1Value;
    final String kpi1Sub;
    final CompactSparklineData? kpi1Spark;
    final Color kpi1SubColor;

    if (s.isMinore) {
      kpi1Label = 'Crescita';
      if (s.altezza != null) {
        kpi1Value = '${s.altezza!.toStringAsFixed(0)} cm';
      } else if (s.peso != null) {
        kpi1Value = '${s.peso!.toStringAsFixed(1)} kg';
      } else {
        kpi1Value = '--';
      }
      if (s.percentileAltezza != null) {
        kpi1Sub = 'P${s.percentileAltezza!.round()} OMS';
        kpi1SubColor = c.ok;
      } else if (s.percentilePeso != null) {
        kpi1Sub = 'P${s.percentilePeso!.round()} OMS';
        kpi1SubColor = c.ok;
      } else {
        kpi1Sub = s.ultimaMisurazione != null ? AppDates.short(s.ultimaMisurazione!.data) : 'Aggiungi';
        kpi1SubColor = c.textSecondary;
      }
      kpi1Spark = (s.compactSparkline != null &&
              (s.compactSparkline!.kind == CompactSparklineKind.altezza ||
                  s.compactSparkline!.kind == CompactSparklineKind.peso))
          ? s.compactSparkline
          : null;
    } else {
      kpi1Label = 'Peso';
      kpi1Value = s.peso != null ? '${s.peso!.toStringAsFixed(1)} kg' : '--';
      if (s.deltaPeso != null) {
        final sign = s.deltaPeso! >= 0 ? '+' : '';
        kpi1Sub = '$sign${s.deltaPeso!.toStringAsFixed(1)} kg';
        kpi1SubColor = c.info;
      } else if (s.ultimaMisurazione != null && s.peso != null) {
        kpi1Sub = AppDates.short(s.ultimaMisurazione!.data);
        kpi1SubColor = c.textSecondary;
      } else {
        kpi1Sub = 'Aggiungi';
        kpi1SubColor = c.textSecondary;
      }
      kpi1Spark = (s.compactSparkline != null && s.compactSparkline!.kind == CompactSparklineKind.peso)
          ? s.compactSparkline
          : null;
    }

    // KPI 2: Stato Fisico o Febbre se malato
    final String kpi2Label;
    final String kpi2Value;
    final Color kpi2ValueColor;
    final String kpi2Sub;
    final Color kpi2SubColor;
    final CompactSparklineData? kpi2Spark;
    final MemberChartTab kpi2Tab;

    if (s.malattieAttive.isNotEmpty) {
      kpi2Tab = MemberChartTab.salute;
      kpi2Label = s.ultimaTemperatura != null ? 'Febbre' : 'In cura';
      kpi2Value = s.ultimaTemperatura != null
          ? Fever.format(s.ultimaTemperatura!)
          : '${s.malattieAttive.length} attiva';
      kpi2ValueColor = c.ofSeverity(s.severity);
      kpi2Sub = s.ultimaTemperatura != null ? Fever.label(s.ultimaTemperatura!) : 'Monitorata';
      kpi2SubColor = kpi2ValueColor;
      kpi2Spark = (s.compactSparkline?.kind == CompactSparklineKind.febbre) ? s.compactSparkline : null;
    } else if (!s.isMinore && (s.bmi != null || s.grassoCorporeo != null)) {
      kpi2Tab = MemberChartTab.corpo;
      kpi2Spark = null;
      if (s.bmi != null) {
        final sev = s.bmiSeverity ?? Severity.info;
        kpi2Label = 'BMI';
        kpi2Value = s.bmi!.toStringAsFixed(1);
        kpi2ValueColor = c.ofSeverity(sev);
        kpi2Sub = s.grassoCorporeo != null
            ? 'Grasso ${s.grassoCorporeo!.toStringAsFixed(1)}%'
            : (sev == Severity.ok ? 'Normopeso' : 'Fuori range');
        kpi2SubColor = s.grassoCorporeo != null ? c.textSecondary : kpi2ValueColor;
      } else {
        kpi2Label = 'Corpo';
        kpi2Value = '${s.grassoCorporeo!.toStringAsFixed(1)}%';
        kpi2ValueColor = c.textPrimary;
        kpi2Sub = 'Massa grassa';
        kpi2SubColor = c.textSecondary;
      }
    } else if (s.isMinore && s.peso != null) {
      kpi2Tab = MemberChartTab.corpo;
      kpi2Spark = null;
      kpi2Label = 'Peso';
      kpi2Value = '${s.peso!.toStringAsFixed(1)} kg';
      kpi2ValueColor = c.textPrimary;
      kpi2Sub = s.percentilePeso != null ? 'P${s.percentilePeso!.round()} OMS' : 'Ultima misura';
      kpi2SubColor = s.percentilePeso != null ? c.ok : c.textSecondary;
    } else {
      kpi2Tab = MemberChartTab.salute;
      kpi2Spark = null;
      kpi2Label = 'Salute 12m';
      kpi2Value = '${s.episodiUltimi12Mesi} ep.';
      kpi2ValueColor = c.textPrimary;
      kpi2Sub = s.giorniSano != null ? 'Sano ${s.giorniSano}g' : 'Ultimo anno';
      kpi2SubColor = c.ok;
    }

    // KPI 3: Referti
    final String kpi3Label = 'Referti';
    final String kpi3Value;
    final Color kpi3ValueColor;
    final String kpi3Sub;
    final Color kpi3SubColor;

    if (s.parametriFuoriRange.isNotEmpty) {
      final firstOut = s.parametriFuoriRange.first.ultimo.valore;
      kpi3Value = '${s.parametriFuoriRange.length} alert';
      kpi3ValueColor = c.warning;
      kpi3Sub = '${firstOut.nome} ${firstOut.displayValore}';
      kpi3SubColor = c.warning;
    } else if (s.referti.isNotEmpty) {
      kpi3Value = s.parametriValutati > 0
          ? '${s.parametriNellaNorma}/${s.parametriValutati} OK'
          : '${s.referti.length} salv.';
      kpi3ValueColor = c.ok;
      kpi3Sub = AppDates.short(s.ultimoReferto!.data);
      kpi3SubColor = c.textSecondary;
    } else {
      kpi3Value = '--';
      kpi3ValueColor = c.textSecondary;
      kpi3Sub = 'Scansiona';
      kpi3SubColor = c.primary;
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _MemberMiniKpiBox(
              label: kpi1Label,
              value: kpi1Value,
              valueColor: c.textPrimary,
              subtitle: kpi1Sub,
              subtitleColor: kpi1SubColor,
              sparkline: kpi1Spark,
              sparklineColor: s.isMinore ? c.ok : c.primary,
              onTap: () => _expandTo(MemberChartTab.trend),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _MemberMiniKpiBox(
              label: kpi2Label,
              value: kpi2Value,
              valueColor: kpi2ValueColor,
              subtitle: kpi2Sub,
              subtitleColor: kpi2SubColor,
              sparkline: kpi2Spark,
              sparklineColor: kpi2ValueColor,
              onTap: () => _expandTo(kpi2Tab),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _MemberMiniKpiBox(
              label: kpi3Label,
              value: kpi3Value,
              valueColor: kpi3ValueColor,
              subtitle: kpi3Sub,
              subtitleColor: kpi3SubColor,
              onTap: () => _expandTo(MemberChartTab.referti),
            ),
          ),
        ],
      ),
    );
  }

  String _sportFooterLabel(MemberDashboardStats s) {
    if (s.sportSummary.isNotEmpty && s.workoutPrefLabel != null) {
      return '${s.sportSummary} • ${s.workoutPrefLabel}';
    }
    if (s.sportSummary.isNotEmpty) return s.sportSummary;
    if (s.workoutPrefLabel != null) return s.workoutPrefLabel!;
    return 'Fitness & Analisi AI';
  }

  Widget _buildExpandedTabBar(AppColors c, MemberDashboardStats s) {
    final tabs = [
      (tab: MemberChartTab.trend, label: 'Trend', dotColor: null),
      (tab: MemberChartTab.corpo, label: s.isMinore ? 'OMS' : 'Corpo', dotColor: null),
      (
        tab: MemberChartTab.referti,
        label: 'Referti',
        dotColor: s.parametriFuoriRange.isNotEmpty ? c.warning : null,
      ),
      (
        tab: MemberChartTab.salute,
        label: 'Salute',
        dotColor: s.malattieAttive.isNotEmpty ? c.ofSeverity(s.severity) : null,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: tabs.map((item) {
          final selected = _activeTab == item.tab;
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(9),
              onTap: () => setState(() => _activeTab = item.tab),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                decoration: BoxDecoration(
                  color: selected ? c.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                  border: selected ? Border.all(color: c.border) : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        item.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                          color: selected ? c.primary : c.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (item.dotColor != null) ...[
                      const SizedBox(width: 4),
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(color: item.dotColor, shape: BoxShape.circle),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildExpandedContent(MemberDashboardStats s) {
    return switch (_activeTab) {
      MemberChartTab.trend => MemberTrendChart(
          persona: widget.persona,
          stats: s,
          onAddMeasurement: _addMeasurement,
        ),
      MemberChartTab.corpo => MemberBodyPanel(
          persona: widget.persona,
          stats: s,
          onAddMeasurement: _addMeasurement,
        ),
      MemberChartTab.referti => MemberReportsPanel(
          persona: widget.persona,
          stats: s,
          onScanReport: _scanReport,
          onOpenReports: () => _openDetailTab(PersonaDetailScreen.tabReports),
          onTapParametro: _openParametroHistory,
        ),
      MemberChartTab.salute => MemberHealthPanel(
          persona: widget.persona,
          stats: s,
          onOpenMalattia: _openMalattia,
          onOpenHealthTab: () => _openDetailTab(PersonaDetailScreen.tabHealth),
        ),
    };
  }

  int _personaTabForChartTab(MemberChartTab tab) => switch (tab) {
        MemberChartTab.trend || MemberChartTab.corpo => PersonaDetailScreen.tabGrowth,
        MemberChartTab.referti => PersonaDetailScreen.tabReports,
        MemberChartTab.salute => PersonaDetailScreen.tabHealth,
      };
}

class _MemberMiniKpiBox extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final String subtitle;
  final Color subtitleColor;
  final CompactSparklineData? sparkline;
  final Color? sparklineColor;
  final VoidCallback onTap;

  const _MemberMiniKpiBox({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.subtitle,
    required this.subtitleColor,
    this.sparkline,
    this.sparklineColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Material(
      color: c.surfaceAlt,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: c.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (sparkline != null && sparkline!.values.length >= 2)
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: MiniSparkline(
                        values: sparkline!.values,
                        color: sparklineColor ?? c.primary,
                        width: 34,
                        height: 14,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: AppTheme.tabular(
                  TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: valueColor,
                    letterSpacing: -0.3,
                  ),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: AppTheme.tabular(
                  TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: subtitleColor,
                  ),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MemberActionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MemberActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.14),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)),
      subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: c.textSecondary)),
      trailing: Icon(Icons.chevron_right, color: c.textSecondary, size: 18),
      onTap: onTap,
    );
  }
}
