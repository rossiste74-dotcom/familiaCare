import 'package:flutter/material.dart';
import '../../../core/ui/ui.dart';
import '../../../core/utils/app_dates.dart';
import '../models/member_dashboard_stats.dart';

/// Striscia superiore con i 3 KPI sintetici dell'intera famiglia.
class FamilyKpiStrip extends StatelessWidget {
  final FamilyOverviewStats stats;
  final ValueChanged<int> onNavigateTab;

  const FamilyKpiStrip({
    super.key,
    required this.stats,
    required this.onNavigateTab,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;

    final saluteValue = stats.personeInCura == 0
        ? '${stats.inSalute}/${stats.totalePersone} OK'
        : '${stats.personeInCura} in cura';
    final saluteColor = stats.personeInCura == 0
        ? c.ok
        : (stats.febbreAltaCount > 0 ? c.critical : c.warning);
    final saluteBg = stats.personeInCura == 0
        ? c.okBg
        : (stats.febbreAltaCount > 0 ? c.criticalBg : c.warningBg);
    final saluteSub = stats.personeInCura == 0
        ? 'Tutta la famiglia'
        : (stats.febbreAltaCount > 0 ? '${stats.febbreAltaCount} febbre alta' : 'Terapie attive');
    final saluteIcon = stats.personeInCura == 0
        ? Icons.verified_user_outlined
        : (stats.febbreAltaCount > 0 ? Icons.local_fire_department : Icons.healing_outlined);

    final String refertiValue;
    final Color refertiColor;
    final Color refertiBg;
    final String refertiSub;
    if (stats.parametriFuoriRangeTotali > 0) {
      refertiValue = '${stats.parametriFuoriRangeTotali} alert';
      refertiColor = c.warning;
      refertiBg = c.warningBg;
      refertiSub = 'Fuori range';
    } else if (stats.refertiTotali > 0) {
      refertiValue = '${stats.refertiTotali} ${stats.refertiTotali == 1 ? 'referto' : 'referti'}';
      refertiColor = c.ok;
      refertiBg = c.okBg;
      refertiSub = 'Nella norma';
    } else {
      refertiValue = '0 referti';
      refertiColor = c.info;
      refertiBg = c.infoBg;
      refertiSub = 'Scansiona';
    }

    final dose = stats.prossimaDoseImminente;
    final String dosiValue;
    final Color dosiColor;
    final Color dosiBg;
    final String dosiSub;
    final IconData dosiIcon;
    final int dosiTargetTab;
    if (dose != null) {
      dosiValue = AppDates.time(dose.ora);
      dosiColor = dose.inRitardo ? c.critical : c.warning;
      dosiBg = dose.inRitardo ? c.criticalBg : c.warningBg;
      dosiSub = dose.medicinale.nome;
      dosiIcon = Icons.medication_outlined;
      dosiTargetTab = 2;
    } else if (stats.remindersCount > 0) {
      dosiValue = '${stats.remindersCount}';
      dosiColor = c.primary;
      dosiBg = c.primarySoft;
      dosiSub = stats.remindersCount == 1 ? 'Reminder' : 'Reminder';
      dosiIcon = Icons.notifications_active_outlined;
      dosiTargetTab = 3;
    } else {
      dosiValue = 'OK';
      dosiColor = c.ok;
      dosiBg = c.okBg;
      dosiSub = 'Nessuna dose';
      dosiIcon = Icons.event_available_outlined;
      dosiTargetTab = 3;
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _KpiMiniCard(
              label: 'Salute',
              value: saluteValue,
              subtitle: saluteSub,
              icon: saluteIcon,
              color: saluteColor,
              bgColor: saluteBg,
              onTap: () => onNavigateTab(stats.personeInCura > 0 ? 2 : 1),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _KpiMiniCard(
              label: 'Referti',
              value: refertiValue,
              subtitle: refertiSub,
              icon: Icons.biotech_outlined,
              color: refertiColor,
              bgColor: refertiBg,
              onTap: () => onNavigateTab(1),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _KpiMiniCard(
              label: dose != null ? 'Prossima dose' : 'Agenda',
              value: dosiValue,
              subtitle: dosiSub,
              icon: dosiIcon,
              color: dosiColor,
              bgColor: dosiBg,
              onTap: () => onNavigateTab(dosiTargetTab),
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiMiniCard extends StatelessWidget {
  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;

  const _KpiMiniCard({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Icon(icon, size: 13, color: color),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: c.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                value,
                style: AppTheme.tabular(
                  TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: c.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: color,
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
