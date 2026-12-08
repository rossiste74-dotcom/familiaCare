import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/ui/ui.dart';
import '../../core/utils/app_dates.dart';
import '../../core/utils/health.dart';
import '../../data/app_store.dart';
import '../../data/models/persona.dart';
import '../../data/models/referto_medico.dart';
import 'parametro_history_screen.dart';
import 'referto_detail_screen.dart';
import 'referto_scan_screen.dart';

enum _ReportsMode { parametri, referti }

class RefertiTab extends StatefulWidget {
  final Persona persona;

  const RefertiTab({super.key, required this.persona});

  @override
  State<RefertiTab> createState() => _RefertiTabState();
}

class _RefertiTabState extends State<RefertiTab> {
  _ReportsMode _mode = _ReportsMode.parametri;
  String _query = '';
  bool _onlyOutOfRange = false;

  void _openScan({bool manual = false}) {
    if (widget.persona.id == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RefertoScanScreen(
          personaId: widget.persona.id!,
          startManual: manual,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final c = context.appColors;
    final referti = store.refertiDi(widget.persona.id);
    final parametri = store.parametriStoriciDi(widget.persona.id);

    final filteredParams = parametri.where((p) {
      if (_onlyOutOfRange && !p.ultimo.valore.stato.isFuoriRange) return false;
      final q = _query.trim().toLowerCase();
      if (q.isEmpty) return true;
      return p.nome.toLowerCase().contains(q) || p.categoria.toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _openScan(),
                icon: const Icon(Icons.document_scanner_outlined, size: 18),
                label: const Text('Scansiona referto'),
              ),
            ),
            const SizedBox(width: 10),
            OutlinedButton.icon(
              onPressed: () => _openScan(manual: true),
              icon: const Icon(Icons.edit_note, size: 18),
              label: const Text('Manuale'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (referti.isEmpty)
          EmptyState(
            icon: Icons.biotech_outlined,
            title: 'Nessun referto medico',
            subtitle:
                'Fotografa o carica più immagini e PDF dei referti per estrarre i singoli valori anche in modalità batch e seguirne lo storico nel tempo.',
            actionLabel: 'Scansiona primo referto',
            onAction: () => _openScan(),
          )
        else ...[
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<_ReportsMode>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: _ReportsMode.parametri,
                  label: Text('Parametri (${parametri.length})'),
                  icon: const Icon(Icons.show_chart, size: 17),
                ),
                ButtonSegment(
                  value: _ReportsMode.referti,
                  label: Text('Referti (${referti.length})'),
                  icon: const Icon(Icons.description_outlined, size: 17),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (sel) => setState(() => _mode = sel.first),
            ),
          ),
          const SizedBox(height: 14),
          if (_mode == _ReportsMode.parametri) ...[
            if (parametri.length > 3) ...[
              TextField(
                decoration: const InputDecoration(
                  hintText: 'Cerca parametro o categoria...',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
              const SizedBox(height: 10),
            ],
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: Text('Tutti (${parametri.length})'),
                  selected: !_onlyOutOfRange,
                  onSelected: (_) => setState(() => _onlyOutOfRange = false),
                ),
                ChoiceChip(
                  label: Text(
                    'Fuori range (${parametri.where((p) => p.ultimo.valore.stato.isFuoriRange).length})',
                  ),
                  selected: _onlyOutOfRange,
                  onSelected: (_) => setState(() => _onlyOutOfRange = true),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (filteredParams.isEmpty)
              const EmptyState(
                compact: true,
                icon: Icons.filter_list_off,
                title: 'Nessun parametro trovato',
              )
            else
              ...filteredParams.map((p) => _ParametroRow(personaId: widget.persona.id!, param: p, c: c)),
          ] else
            ...referti.map((r) => _RefertoRow(referto: r, c: c)),
        ],
      ],
    );
  }
}

class _ParametroRow extends StatelessWidget {
  final int personaId;
  final ParametroStorico param;
  final AppColors c;

  const _ParametroRow({required this.personaId, required this.param, required this.c});

  @override
  Widget build(BuildContext context) {
    final ultimo = param.ultimo;
    final trendIcon = switch (param.trend) {
      Trend.up => Icons.trending_up,
      Trend.down => Icons.trending_down,
      Trend.stable => Icons.trending_flat,
      Trend.none => null,
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ParametroHistoryScreen(
                personaId: personaId,
                chiaveParametro: param.chiave,
              ),
            ),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  param.nome,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (trendIcon != null) ...[
                const SizedBox(width: 6),
                Icon(trendIcon, size: 16, color: c.textSecondary),
              ],
            ],
          ),
          subtitle: Text(
            '${param.categoria} • ${param.punti.length} ${param.punti.length == 1 ? 'misura' : 'misure'} • ${AppDates.short(ultimo.data)}',
            style: TextStyle(fontSize: 12, color: c.textSecondary),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    ultimo.valore.displayValore,
                    style: AppTheme.tabular(
                      TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: c.textPrimary),
                    ),
                  ),
                  const SizedBox(height: 2),
                  StatusChip(
                    label: ultimo.valore.stato.label,
                    severity: ultimo.valore.stato.severity,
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
  }
}

class _RefertoRow extends StatelessWidget {
  final RefertoMedico referto;
  final AppColors c;

  const _RefertoRow({required this.referto, required this.c});

  @override
  Widget build(BuildContext context) {
    final out = referto.fuoriRangeCount;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: ListTile(
          onTap: () {
            if (referto.id == null) return;
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => RefertoDetailScreen(refertoId: referto.id!)),
            );
          },
          leading: CircleAvatar(
            backgroundColor: out > 0 ? c.warningBg : c.primarySoft,
            child: Icon(
              Icons.description_outlined,
              color: out > 0 ? c.warning : c.primary,
            ),
          ),
          title: Text(referto.titolo, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(
            [
              AppDates.date(referto.data),
              if (referto.laboratorio?.isNotEmpty ?? false) referto.laboratorio!,
              '${referto.valori.length} parametri',
            ].join(' • '),
            style: TextStyle(fontSize: 12, color: c.textSecondary),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (out > 0)
                StatusChip(label: '$out fuori', severity: Severity.warning, compact: true),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right, color: c.textSecondary, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
