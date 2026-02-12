import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/misurazione_crescita.dart';

class AggiungiMisurazioneDialog extends StatefulWidget {
  final int personaId;

  const AggiungiMisurazioneDialog({super.key, required this.personaId});

  @override
  State<AggiungiMisurazioneDialog> createState() => _AggiungiMisurazioneDialogState();
}

class _AggiungiMisurazioneDialogState extends State<AggiungiMisurazioneDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _pesoController = TextEditingController();
  final TextEditingController _altezzaController = TextEditingController();
  final TextEditingController _grassoController = TextEditingController();
  final TextEditingController _acquaController = TextEditingController();
  final TextEditingController _muscoloController = TextEditingController();
  final TextEditingController _ossoController = TextEditingController();
  final TextEditingController _bmiController = TextEditingController();
  DateTime _selectedDate = DateTime.now();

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

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nuova Misurazione'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today),
                title: const Text('Data'),
                subtitle: Text(DateFormat('dd/MM/yyyy').format(_selectedDate)),
                onTap: () => _selectDate(context),
              ),
              const SizedBox(height: 8),
              _buildField(_pesoController, 'Peso (kg)', Icons.monitor_weight),
              const SizedBox(height: 16),
              _buildField(_altezzaController, 'Altezza (cm)', Icons.height),
              const SizedBox(height: 16),
              _buildField(_grassoController, 'Grasso Corporeo (%)', Icons.pie_chart),
              const SizedBox(height: 16),
              _buildField(_acquaController, 'Acqua Corporea (%)', Icons.water_drop),
              const SizedBox(height: 16),
              _buildField(_muscoloController, 'Massa Muscolare (%)', Icons.fitness_center),
              const SizedBox(height: 16),
              _buildField(_ossoController, 'Massa Ossea (kg)', Icons.accessibility),
              const SizedBox(height: 16),
              _buildField(_bmiController, 'BMI', Icons.calculate),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annulla'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              final peso = _parseDouble(_pesoController.text);
              final altezza = _parseDouble(_altezzaController.text);
              final grasso = _parseDouble(_grassoController.text);
              final acqua = _parseDouble(_acquaController.text);
              final muscolo = _parseDouble(_muscoloController.text);
              final osso = _parseDouble(_ossoController.text);
              final bmi = _parseDouble(_bmiController.text);

              if (peso == null && altezza == null && grasso == null && acqua == null && muscolo == null && osso == null && bmi == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Inserisci almeno un dato')),
                );
                return;
              }

              final misurazione = MisurazioneCrescita(
                personaId: widget.personaId,
                data: _selectedDate,
                peso: peso,
                altezza: altezza,
                grassoCorporeo: grasso,
                acquaCorporea: acqua,
                massaMuscolare: muscolo,
                massaOssea: osso,
                bmi: bmi,
              );

              Navigator.pop(context, misurazione);
            }
          },
          child: const Text('Salva'),
        ),
      ],
    );
  }

  Widget _buildField(TextEditingController controller, String label, IconData icon) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
      ),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: (value) {
        if (value == null || value.isEmpty) return null;
        final d = double.tryParse(value.replaceAll(',', '.'));
        if (d == null || d <= 0) return 'Valore non valido';
        return null;
      },
    );
  }

  double? _parseDouble(String text) {
    if (text.isEmpty) return null;
    return double.tryParse(text.replaceAll(',', '.'));
  }
}
