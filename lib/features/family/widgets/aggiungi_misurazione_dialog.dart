import 'package:flutter/material.dart';
import '../../../core/ui/ui.dart';
import '../../../core/utils/app_dates.dart';
import '../../../data/models/misurazione_crescita.dart';

/// Apre il bottom sheet per registrare una nuova misurazione corporea/crescita.
Future<MisurazioneCrescita?> showAddMisurazioneSheet(
  BuildContext context, {
  required int personaId,
}) {
  return showAppBottomSheet<MisurazioneCrescita>(
    context: context,
    title: 'Nuova misurazione',
    subtitle: 'Il BMI viene calcolato automaticamente da peso e altezza.',
    builder: (ctx) => _AddMisurazioneForm(personaId: personaId),
  );
}

class _AddMisurazioneForm extends StatefulWidget {
  final int personaId;
  const _AddMisurazioneForm({required this.personaId});

  @override
  State<_AddMisurazioneForm> createState() => _AddMisurazioneFormState();
}

class _AddMisurazioneFormState extends State<_AddMisurazioneForm> {
  final _formKey = GlobalKey<FormState>();
  final _pesoController = TextEditingController();
  final _altezzaController = TextEditingController();
  final _grassoController = TextEditingController();
  final _acquaController = TextEditingController();
  final _muscoloController = TextEditingController();
  final _ossoController = TextEditingController();
  final _bmiController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  bool _bmiManual = false;

  @override
  void dispose() {
    _pesoController.dispose();
    _altezzaController.dispose();
    _grassoController.dispose();
    _acquaController.dispose();
    _muscoloController.dispose();
    _ossoController.dispose();
    _bmiController.dispose();
    super.dispose();
  }

  void _recalcBmi() {
    if (_bmiManual) return;
    final peso = _parseDouble(_pesoController.text);
    final altezzaCm = _parseDouble(_altezzaController.text);
    if (peso != null && altezzaCm != null && altezzaCm > 0) {
      final h = altezzaCm / 100.0;
      final bmi = peso / (h * h);
      _bmiController.text = bmi.toStringAsFixed(1);
    } else if (!_bmiManual) {
      _bmiController.clear();
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final peso = _parseDouble(_pesoController.text);
    final altezza = _parseDouble(_altezzaController.text);
    final grasso = _parseDouble(_grassoController.text);
    final acqua = _parseDouble(_acquaController.text);
    final muscolo = _parseDouble(_muscoloController.text);
    final osso = _parseDouble(_ossoController.text);
    final bmi = _parseDouble(_bmiController.text);

    if (peso == null &&
        altezza == null &&
        grasso == null &&
        acqua == null &&
        muscolo == null &&
        osso == null &&
        bmi == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Inserisci almeno un dato')),
      );
      return;
    }

    Navigator.pop(
      context,
      MisurazioneCrescita(
        personaId: widget.personaId,
        data: _selectedDate,
        peso: peso,
        altezza: altezza,
        grassoCorporeo: grasso,
        acquaCorporea: acqua,
        massaMuscolare: muscolo,
        massaOssea: osso,
        bmi: bmi,
      ),
    );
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
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: _selectDate,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.border),
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_today_outlined, size: 18, color: c.primary),
                  const SizedBox(width: 10),
                  Text('Data', style: TextStyle(color: c.textSecondary, fontSize: 13)),
                  const Spacer(),
                  Text(
                    AppDates.date(_selectedDate),
                    style: AppTheme.tabular(
                      TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _numField(
                  _pesoController,
                  'Peso (kg)',
                  Icons.monitor_weight_outlined,
                  onChanged: (_) => _recalcBmi(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _numField(
                  _altezzaController,
                  'Altezza (cm)',
                  Icons.height,
                  onChanged: (_) => _recalcBmi(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _numField(_grassoController, 'Grasso (%)', Icons.pie_chart_outline)),
              const SizedBox(width: 10),
              Expanded(child: _numField(_acquaController, 'Acqua (%)', Icons.water_drop_outlined)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _numField(_muscoloController, 'Muscolo (%)', Icons.fitness_center)),
              const SizedBox(width: 10),
              Expanded(child: _numField(_ossoController, 'Ossa (kg)', Icons.accessibility_new)),
            ],
          ),
          const SizedBox(height: 10),
          _numField(
            _bmiController,
            'BMI',
            Icons.calculate_outlined,
            onChanged: (v) {
              _bmiManual = v.trim().isNotEmpty;
              if (!_bmiManual) _recalcBmi();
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
                  onPressed: _submit,
                  child: const Text('Salva'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _numField(
    TextEditingController controller,
    String label,
    IconData icon, {
    ValueChanged<String>? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 18),
      ),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: onChanged,
      validator: (value) {
        if (value == null || value.trim().isEmpty) return null;
        final d = double.tryParse(value.trim().replaceAll(',', '.'));
        if (d == null || d <= 0) return 'Non valido';
        return null;
      },
    );
  }

  double? _parseDouble(String text) {
    final t = text.trim();
    if (t.isEmpty) return null;
    return double.tryParse(t.replaceAll(',', '.'));
  }
}
