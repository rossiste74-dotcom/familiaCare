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
  DateTime _selectedDate = DateTime.now();

  @override
  void dispose() {
    _pesoController.dispose();
    _altezzaController.dispose();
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
              TextFormField(
                controller: _pesoController,
                decoration: const InputDecoration(
                  labelText: 'Peso (kg)',
                  hintText: 'es. 65.5',
                  prefixIcon: Icon(Icons.monitor_weight),
                  border: OutlineInputBorder(),
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return null; // peso opzionale
                  }
                  final peso = double.tryParse(value.replaceAll(',', '.'));
                  if (peso == null || peso <= 0 || peso > 500) {
                    return 'Inserisci un peso valido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _altezzaController,
                decoration: const InputDecoration(
                  labelText: 'Altezza (cm)',
                  hintText: 'es. 175',
                  prefixIcon: Icon(Icons.height),
                  border: OutlineInputBorder(),
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return null; // altezza opzionale
                  }
                  final altezza = double.tryParse(value.replaceAll(',', '.'));
                  if (altezza == null || altezza <= 0 || altezza > 300) {
                    return 'Inserisci un\'altezza valida';
                  }
                  return null;
                },
              ),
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
              final peso = _pesoController.text.isEmpty 
                  ? null 
                  : double.parse(_pesoController.text.replaceAll(',', '.'));
              final altezza = _altezzaController.text.isEmpty 
                  ? null 
                  : double.parse(_altezzaController.text.replaceAll(',', '.'));

              if (peso == null && altezza == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Inserisci almeno peso o altezza')),
                );
                return;
              }

              final misurazione = MisurazioneCrescita(
                personaId: widget.personaId,
                data: _selectedDate,
                peso: peso,
                altezza: altezza,
              );

              Navigator.pop(context, misurazione);
            }
          },
          child: const Text('Salva'),
        ),
      ],
    );
  }
}
