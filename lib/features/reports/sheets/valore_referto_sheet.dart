import 'package:flutter/material.dart';
import '../../../core/ui/ui.dart';
import '../../../data/models/referto_medico.dart';

/// Bottom sheet per inserire o modificare un singolo [ValoreReferto].
Future<ValoreReferto?> showValoreRefertoSheet(
  BuildContext context, {
  ValoreReferto? existing,
}) {
  return showAppBottomSheet<ValoreReferto>(
    context: context,
    title: existing == null ? 'Nuovo valore' : 'Modifica valore',
    subtitle: 'Se inserisci min e max, lo stato viene calcolato automaticamente.',
    builder: (ctx) => _ValoreRefertoForm(existing: existing),
  );
}

class _ValoreRefertoForm extends StatefulWidget {
  final ValoreReferto? existing;
  const _ValoreRefertoForm({this.existing});

  @override
  State<_ValoreRefertoForm> createState() => _ValoreRefertoFormState();
}

class _ValoreRefertoFormState extends State<_ValoreRefertoForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nomeCtrl;
  late final TextEditingController _valoreCtrl;
  late final TextEditingController _unitaCtrl;
  late final TextEditingController _minCtrl;
  late final TextEditingController _maxCtrl;
  late final TextEditingController _rangeTestoCtrl;
  late String _categoria;
  late StatoValoreReferto _manualStato;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nomeCtrl = TextEditingController(text: e?.nome ?? '');
    _valoreCtrl = TextEditingController(text: e?.valoreTesto ?? '');
    _unitaCtrl = TextEditingController(text: e?.unita ?? '');
    _minCtrl = TextEditingController(text: e?.rangeMin != null ? _fmt(e!.rangeMin!) : '');
    _maxCtrl = TextEditingController(text: e?.rangeMax != null ? _fmt(e!.rangeMax!) : '');
    _rangeTestoCtrl = TextEditingController(text: e?.rangeTesto ?? '');
    _categoria = (e != null && ValoreReferto.categorie.contains(e.categoria)) ? e.categoria : 'Altro';
    _manualStato = e?.stato ?? StatoValoreReferto.normale;
  }

  static String _fmt(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  @override
  void dispose() {
    _nomeCtrl.dispose();
    _valoreCtrl.dispose();
    _unitaCtrl.dispose();
    _minCtrl.dispose();
    _maxCtrl.dispose();
    _rangeTestoCtrl.dispose();
    super.dispose();
  }

  double? _parseNum(String s) {
    final t = s.trim();
    if (t.isEmpty) return null;
    return double.tryParse(t.replaceAll(',', '.'));
  }

  bool get _hasAutoRange {
    final val = _parseNum(_valoreCtrl.text);
    final min = _parseNum(_minCtrl.text);
    final max = _parseNum(_maxCtrl.text);
    return val != null && (min != null || max != null);
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final nome = _nomeCtrl.text.trim();
    final valTesto = _valoreCtrl.text.trim();
    final valNum = _parseNum(valTesto);
    final min = _parseNum(_minCtrl.text);
    final max = _parseNum(_maxCtrl.text);
    final rangeTesto = _rangeTestoCtrl.text.trim();

    final stato = ValoreReferto.computeStato(
      valore: valNum,
      min: min,
      max: max,
      fallback: _manualStato,
    );

    Navigator.pop(
      context,
      ValoreReferto(
        nome: nome,
        chiave: ValoreReferto.normalizeKey(nome),
        valoreNumerico: valNum,
        valoreTesto: valTesto,
        unita: _unitaCtrl.text.trim(),
        rangeMin: min,
        rangeMax: max,
        rangeTesto: rangeTesto.isEmpty ? null : rangeTesto,
        categoria: _categoria,
        stato: stato,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final auto = _hasAutoRange;

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _nomeCtrl,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nome parametro',
              hintText: 'es. Glicemia, Emoglobina, TSH',
              prefixIcon: Icon(Icons.biotech_outlined),
            ),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Inserisci il nome' : null,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextFormField(
                  controller: _valoreCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Valore',
                    hintText: 'es. 92 o Negativo',
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Obbligatorio' : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: TextFormField(
                  controller: _unitaCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Unità',
                    hintText: 'mg/dL',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _minCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Range min'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _maxCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Range max'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _rangeTestoCtrl,
            decoration: const InputDecoration(
              labelText: 'Range testuale (opzionale)',
              hintText: 'es. < 200 oppure Assenti',
            ),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _categoria,
            decoration: const InputDecoration(
              labelText: 'Categoria',
              prefixIcon: Icon(Icons.category_outlined),
            ),
            items: ValoreReferto.categorie
                .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _categoria = v);
            },
          ),
          const SizedBox(height: 10),
          if (auto)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: c.primarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.auto_fix_high, size: 16, color: c.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Stato calcolato automaticamente: ${ValoreReferto.computeStato(valore: _parseNum(_valoreCtrl.text), min: _parseNum(_minCtrl.text), max: _parseNum(_maxCtrl.text)).label}',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.primary),
                    ),
                  ),
                ],
              ),
            )
          else
            DropdownButtonFormField<StatoValoreReferto>(
              initialValue: _manualStato,
              decoration: const InputDecoration(
                labelText: 'Stato',
                prefixIcon: Icon(Icons.flag_outlined),
              ),
              items: StatoValoreReferto.values
                  .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _manualStato = v);
              },
            ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Annulla'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _save,
                  child: const Text('Salva'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
