import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/ui/ui.dart';
import '../../core/utils/app_dates.dart';
import '../../data/app_store.dart';
import '../../data/models/referto_medico.dart';
import 'parametro_history_screen.dart';
import 'referto_scan_screen.dart';

class RefertoDetailScreen extends StatefulWidget {
  final int refertoId;

  const RefertoDetailScreen({super.key, required this.refertoId});

  @override
  State<RefertoDetailScreen> createState() => _RefertoDetailScreenState();
}

class _RefertoDetailScreenState extends State<RefertoDetailScreen> {
  bool _onlyOutOfRange = false;

  Future<void> _delete(AppStore store, RefertoMedico r) async {
    final ok = await showConfirmSheet(
      context: context,
      title: 'Eliminare referto?',
      message: 'Rimuovere "${r.titolo}" del ${AppDates.date(r.data)}? Verranno rimossi anche i suoi parametri dallo storico.',
      confirmLabel: 'Elimina',
      destructive: true,
    );
    if (ok && mounted) {
      final nav = Navigator.of(context);
      await store.deleteReferto(r);
      nav.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final referto = store.refertoById(widget.refertoId);
    final c = context.appColors;

    if (referto == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Referto')),
        body: const Center(child: Text('Referto non trovato')),
      );
    }

    final fuoriRange = referto.fuoriRangeCount;
    final visible = _onlyOutOfRange
        ? referto.valori.where((v) => v.stato.isFuoriRange).toList()
        : referto.valori;

    final byCat = <String, List<ValoreReferto>>{};
    for (final v in visible) {
      byCat.putIfAbsent(v.categoria, () => []).add(v);
    }
    final orderedCats = [
      ...ValoreReferto.categorie.where(byCat.containsKey),
      ...byCat.keys.where((k) => !ValoreReferto.categorie.contains(k)),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(referto.titolo),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Modifica referto',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => RefertoScanScreen(personaId: referto.personaId, existing: referto),
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.delete_outline, color: c.critical),
            tooltip: 'Elimina referto',
            onPressed: () => _delete(store, referto),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      StatusChip(
                        label: '${referto.valori.length} parametri',
                        severity: Severity.info,
                        compact: true,
                      ),
                      StatusChip(
                        label: fuoriRange == 0 ? 'Tutti nella norma' : '$fuoriRange fuori range',
                        severity: fuoriRange == 0 ? Severity.ok : Severity.warning,
                        compact: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.calendar_today_outlined, size: 15, color: c.textSecondary),
                      const SizedBox(width: 6),
                      Text(
                        AppDates.date(referto.data),
                        style: AppTheme.tabular(TextStyle(fontSize: 13, color: c.textPrimary, fontWeight: FontWeight.w600)),
                      ),
                      if (referto.laboratorio?.isNotEmpty ?? false) ...[
                        const SizedBox(width: 14),
                        Icon(Icons.local_hospital_outlined, size: 15, color: c.textSecondary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            referto.laboratorio!,
                            style: TextStyle(fontSize: 13, color: c.textSecondary),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (referto.note?.isNotEmpty ?? false) ...[
                    const SizedBox(height: 10),
                    Text(
                      referto.note!,
                      style: TextStyle(fontSize: 13, color: c.textSecondary, height: 1.4),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (fuoriRange > 0) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: Text('Tutti (${referto.valori.length})'),
                  selected: !_onlyOutOfRange,
                  onSelected: (_) => setState(() => _onlyOutOfRange = false),
                ),
                ChoiceChip(
                  label: Text('Fuori range ($fuoriRange)'),
                  selected: _onlyOutOfRange,
                  onSelected: (_) => setState(() => _onlyOutOfRange = true),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          if (visible.isEmpty)
            const EmptyState(
              compact: true,
              icon: Icons.biotech_outlined,
              title: 'Nessun parametro in questa vista',
            )
          else
            ...orderedCats.map((cat) {
              final items = byCat[cat]!;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8, top: 6),
                    child: SectionHeader(title: cat, badge: '${items.length}'),
                  ),
                  ...items.map((v) {
                    final rng = v.displayRange;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ParametroHistoryScreen(
                                personaId: referto.personaId,
                                chiaveParametro: v.chiave,
                              ),
                            ),
                          ),
                          title: Text(v.nome, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: rng.isNotEmpty
                              ? Text(
                                  'Rif: $rng',
                                  style: AppTheme.tabular(TextStyle(fontSize: 12, color: c.textSecondary)),
                                )
                              : null,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    v.displayValore,
                                    style: AppTheme.tabular(
                                      TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: c.textPrimary),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  StatusChip(
                                    label: v.stato.label,
                                    severity: v.stato.severity,
                                    compact: true,
                                  ),
                                ],
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.chevron_right, color: c.textSecondary, size: 18),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 6),
                ],
              );
            }),
        ],
      ),
    );
  }
}
