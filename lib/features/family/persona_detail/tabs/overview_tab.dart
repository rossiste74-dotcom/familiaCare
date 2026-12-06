import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/ui/ui.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../core/utils/health.dart';
import '../../../../data/app_store.dart';
import '../../../../data/models/persona.dart';
import '../../../../data/services/health_range_service.dart';
import '../../../care/malattia_detail_screen.dart';
import '../persona_detail_screen.dart';

class OverviewTab extends StatelessWidget {
  final Persona persona;
  final ValueChanged<int> onSwitchTab;

  const OverviewTab({
    super.key,
    required this.persona,
    required this.onSwitchTab,
  });

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final c = context.appColors;
    final attive = store.malattieInCorsoDi(persona.id);
    final referti = store.refertiDi(persona.id);
    final fuoriRangeReferti = store.parametriStoriciDi(persona.id).where((p) => p.ultimo.valore.stato.isFuoriRange).length;
    final severity = store.severityPersona(persona.id);
    final temp = store.ultimaTemperaturaDi(persona.id);
    final ultima = persona.ultimaMisurazione;

    final bmiRange = HealthRangeService.getBmiRange();
    final bmiVal = ultima?.bmi;
    final bmiSeverity = bmiVal == null
        ? null
        : (bmiVal >= bmiRange.min && bmiVal <= bmiRange.max ? Severity.ok : Severity.warning);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        // Stato clinico attuale
        Card(
          color: c.bgOfSeverity(severity),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: c.ofSeverity(severity).withValues(alpha: 0.3)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: c.ofSeverity(severity).withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    attive.isEmpty ? Icons.verified_user_outlined : Icons.healing,
                    color: c.ofSeverity(severity),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        attive.isEmpty
                            ? 'Nessuna malattia in corso'
                            : '${attive.length} ${attive.length == 1 ? 'malattia attiva' : 'malattie attive'}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        temp != null
                            ? 'Ultima rilevazione: ${Fever.format(temp)} (${Fever.label(temp)})'
                            : attive.isEmpty
                                ? 'Stato di salute regolare'
                                : 'Nessuna febbre registrata',
                        style: TextStyle(fontSize: 12, color: c.textSecondary),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => onSwitchTab(PersonaDetailScreen.tabHealth),
                  child: const Text('Salute'),
                ),
              ],
            ),
          ),
        ),

        if (attive.isNotEmpty) ...[
          const SizedBox(height: 12),
          ...attive.map((m) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: c.bgOfSeverity(m.severity),
                      child: Icon(Icons.sick_outlined, color: c.ofSeverity(m.severity)),
                    ),
                    title: Text(m.nome, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('Dal ${AppDates.date(m.dataInizio)} • ${m.durataGiorni}g'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FeverBadge(malattia: m, compact: true),
                        const SizedBox(width: 4),
                        Icon(Icons.chevron_right, color: c.textSecondary),
                      ],
                    ),
                    onTap: () {
                      if (m.id == null) return;
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => MalattiaDetailScreen(malattiaId: m.id!)),
                      );
                    },
                  ),
                ),
              )),
        ],

        const SizedBox(height: 20),
        SectionHeader(
          title: 'Referti medici',
          badge: referti.isNotEmpty ? '${referti.length}' : null,
          trailing: TextButton(
            onPressed: () => onSwitchTab(PersonaDetailScreen.tabReports),
            child: const Text('Referti'),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: fuoriRangeReferti > 0 ? c.warningBg : c.primarySoft,
              child: Icon(
                Icons.biotech_outlined,
                color: fuoriRangeReferti > 0 ? c.warning : c.primary,
              ),
            ),
            title: Text(
              referti.isEmpty
                  ? 'Nessun referto salvato'
                  : '${referti.length} ${referti.length == 1 ? 'referto' : 'referti'} • Ultimo ${AppDates.date(referti.first.data)}',
              style: const TextStyle(fontWeight: FontWeight.w700),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              referti.isEmpty
                  ? 'Fotografa analisi e referti per storicizzare i valori'
                  : fuoriRangeReferti > 0
                      ? '$fuoriRangeReferti ${fuoriRangeReferti == 1 ? 'parametro' : 'parametri'} fuori range'
                      : 'Tutti i parametri recenti nella norma',
              style: TextStyle(
                color: fuoriRangeReferti > 0 ? c.warning : c.textSecondary,
                fontWeight: fuoriRangeReferti > 0 ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
            trailing: Icon(Icons.chevron_right, color: c.textSecondary),
            onTap: () => onSwitchTab(PersonaDetailScreen.tabReports),
          ),
        ),

        const SizedBox(height: 20),
        SectionHeader(
          title: 'Parametri fisici',
          subtitle: ultima != null ? 'Aggiornati al ${AppDates.date(ultima.data)}' : 'Nessuna misura',
          trailing: TextButton(
            onPressed: () => onSwitchTab(PersonaDetailScreen.tabGrowth),
            child: const Text('Crescita'),
          ),
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.38,
          children: [
            MetricTile(
              label: 'Peso',
              value: ultima?.peso != null ? ultima!.peso!.toStringAsFixed(1) : '--',
              unit: 'kg',
              icon: Icons.monitor_weight_outlined,
              accentColor: c.info,
              onTap: () => onSwitchTab(PersonaDetailScreen.tabGrowth),
            ),
            MetricTile(
              label: 'Altezza',
              value: ultima?.altezza != null ? ultima!.altezza!.toStringAsFixed(0) : '--',
              unit: 'cm',
              icon: Icons.height,
              accentColor: c.ok,
              onTap: () => onSwitchTab(PersonaDetailScreen.tabGrowth),
            ),
            MetricTile(
              label: 'BMI',
              value: bmiVal != null ? bmiVal.toStringAsFixed(1) : '--',
              subtitle: bmiVal == null
                  ? 'Calcolato da peso/altezza'
                  : (bmiSeverity == Severity.ok ? 'Normopeso' : 'Fuori range 18.5-24.9'),
              icon: Icons.calculate_outlined,
              severity: bmiSeverity,
              onTap: () => onSwitchTab(PersonaDetailScreen.tabGrowth),
            ),
            MetricTile(
              label: 'Composizione',
              value: ultima?.grassoCorporeo != null
                  ? '${ultima!.grassoCorporeo!.toStringAsFixed(1)}%'
                  : '${persona.misurazioniCrescita.length}',
              subtitle: ultima?.grassoCorporeo != null ? 'Massa grassa' : 'Misure salvate',
              icon: Icons.pie_chart_outline,
              accentColor: c.primary,
              onTap: () => onSwitchTab(PersonaDetailScreen.tabGrowth),
            ),
          ],
        ),

        const SizedBox(height: 20),
        SectionHeader(
          title: 'Fitness & AI',
          trailing: TextButton(
            onPressed: () => onSwitchTab(PersonaDetailScreen.tabFitness),
            child: const Text('Apri'),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: c.primarySoft,
              child: Icon(Icons.fitness_center, color: c.primary),
            ),
            title: Text(
              persona.attivitaSportive.isEmpty
                  ? 'Nessuno sport registrato'
                  : persona.attivitaSportive.map((a) => a.sport).join(' • '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              persona.preferenzaAllenamento?.isNotEmpty == true
                  ? '${persona.preferenzaAllenamento} • ${persona.durataAllenamento ?? 'durata n/d'}'
                  : 'Imposta preferenze allenamento e analisi Gemini',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Icon(Icons.chevron_right, color: c.textSecondary),
            onTap: () => onSwitchTab(PersonaDetailScreen.tabFitness),
          ),
        ),
      ],
    );
  }
}
