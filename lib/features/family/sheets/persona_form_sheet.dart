import 'package:flutter/material.dart';
import '../../../core/ui/ui.dart';
import '../../../core/utils/app_dates.dart';
import '../../../data/models/persona.dart';

/// Apre un bottom sheet per creare o modificare una [Persona].
Future<Persona?> showPersonaFormSheet(BuildContext context, {Persona? existing}) {
  return showAppBottomSheet<Persona>(
    context: context,
    title: existing == null ? 'Nuovo familiare' : 'Modifica profilo',
    subtitle: existing == null
        ? 'Inserisci i dati anagrafici e le eventuali allergie.'
        : 'Aggiorna i dati di ${existing.nome}.',
    builder: (ctx) => _PersonaForm(existing: existing),
  );
}

class _PersonaForm extends StatefulWidget {
  final Persona? existing;
  const _PersonaForm({this.existing});

  @override
  State<_PersonaForm> createState() => _PersonaFormState();
}

class _PersonaFormState extends State<_PersonaForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nomeCtrl;
  late final TextEditingController _allergieCtrl;
  late final TextEditingController _intolleranzeCtrl;
  late DateTime _birthDate;
  late String _sesso;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _nomeCtrl = TextEditingController(text: p?.nome ?? '');
    _allergieCtrl = TextEditingController(text: p?.allergie ?? '');
    _intolleranzeCtrl = TextEditingController(text: p?.intolleranze ?? '');
    _birthDate = p?.dataNascita ?? DateTime(1995, 1, 1);
    _sesso = (p?.sesso == 'F') ? 'F' : 'M';
  }

  @override
  void dispose() {
    _nomeCtrl.dispose();
    _allergieCtrl.dispose();
    _intolleranzeCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate.isAfter(DateTime.now()) ? DateTime.now() : _birthDate,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _birthDate = picked);
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final nome = _nomeCtrl.text.trim();
    final allergie = _allergieCtrl.text.trim();
    final intolleranze = _intolleranzeCtrl.text.trim();

    final result = widget.existing != null
        ? widget.existing!.copyWith(
            nome: nome,
            dataNascita: _birthDate,
            sesso: _sesso,
            allergie: allergie,
            intolleranze: intolleranze,
          )
        : Persona(
            nome: nome,
            dataNascita: _birthDate,
            sesso: _sesso,
            allergie: allergie,
            intolleranze: intolleranze,
          );

    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _nomeCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nome',
              prefixIcon: Icon(Icons.person_outline),
            ),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Inserisci il nome' : null,
          ),
          const SizedBox(height: 12),
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: _pickDate,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.border),
              ),
              child: Row(
                children: [
                  Icon(Icons.cake_outlined, size: 18, color: c.primary),
                  const SizedBox(width: 10),
                  Text('Data di nascita', style: TextStyle(fontSize: 13, color: c.textSecondary)),
                  const Spacer(),
                  Text(
                    AppDates.date(_birthDate),
                    style: AppTheme.tabular(
                      TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text('Sesso', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.textSecondary)),
          const SizedBox(height: 6),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'M', label: Text('Maschio'), icon: Icon(Icons.male)),
              ButtonSegment(value: 'F', label: Text('Femmina'), icon: Icon(Icons.female)),
            ],
            selected: {_sesso},
            onSelectionChanged: (val) => setState(() => _sesso = val.first),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _allergieCtrl,
            decoration: const InputDecoration(
              labelText: 'Allergie (opzionale)',
              prefixIcon: Icon(Icons.warning_amber_rounded),
              hintText: 'es. Penicillina, Arachidi',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _intolleranzeCtrl,
            decoration: const InputDecoration(
              labelText: 'Intolleranze (opzionale)',
              prefixIcon: Icon(Icons.no_food_outlined),
              hintText: 'es. Lattosio, Glutine',
            ),
          ),
          const SizedBox(height: 20),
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
