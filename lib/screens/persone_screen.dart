// ignore_for_file: library_private_types_in_public_api
import 'package:flutter/material.dart';
import '../models/persona.dart';
import '../models/malattia.dart';
import '../services/database_service.dart';
import 'package:intl/intl.dart';
import 'persona_detail_screen.dart';

class PersoneScreen extends StatefulWidget {
  const PersoneScreen({super.key});

  @override
  _PersoneScreenState createState() => _PersoneScreenState();
}

class _PersoneScreenState extends State<PersoneScreen> {
  final DatabaseService _dbService = DatabaseService();
  List<Persona> _persone = [];

  @override
  void initState() {
    super.initState();
    _loadPersone();
  }

  Future<void> _loadPersone() async {
    List<Persona> persone = await _dbService.getPersone();
    setState(() {
      _persone = persone;
    });
  }

  Future<void> _deletePersona(Persona persona) async {
    // Conta le malattie associate
    List<Malattia> malattie = await _dbService.getMalattie();
    int countMalattie = malattie.where((m) => m.personaId == persona.id).length;

    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Elimina persona'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Sei sicuro di voler eliminare ${persona.nome}?'),
            if (countMalattie > 0) ...[
              SizedBox(height: 16),
              Text(
                '⚠️ ATTENZIONE: Verranno eliminate anche $countMalattie malattia/e associate!',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
            SizedBox(height: 8),
            Text(
              'Questa azione è irreversibile.',
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: Text('Elimina'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      // Elimina prima le malattie associate
      for (var malattia in malattie.where((m) => m.personaId == persona.id)) {
        await _dbService.deleteMalattia(malattia.id!);
      }
      
      // Poi elimina la persona
      await _dbService.deletePersona(persona.id!);
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${persona.nome} eliminata con successo'),
          backgroundColor: Colors.green,
        ),
      );
      
      _loadPersone();
    }
  }

  Future<void> _showAddPersonaDialog() async {
    final TextEditingController nomeController = TextEditingController();
    final TextEditingController dataController = TextEditingController();
    final TextEditingController allergieController = TextEditingController();
    final TextEditingController intolleranzeController = TextEditingController();
    DateTime selectedDate = DateTime.now();
    dataController.text = DateFormat('dd/MM/yyyy').format(selectedDate);
    String selectedSesso = 'M';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Aggiungi persona'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nomeController,
                  decoration: const InputDecoration(labelText: 'Nome'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: dataController,
                  decoration: const InputDecoration(labelText: 'Data di nascita'),
                  readOnly: true,
                  onTap: () async {
                    final DateTime? picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(1900),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) {
                      setState(() {
                        selectedDate = picked;
                        dataController.text = DateFormat('dd/MM/yyyy').format(picked);
                      });
                    }
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: allergieController,
                  decoration: const InputDecoration(labelText: 'Allergie'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: intolleranzeController,
                  decoration: const InputDecoration(labelText: 'Intolleranze'),
                ),
                const SizedBox(height: 16),
                const Text('Sesso', style: TextStyle(fontWeight: FontWeight.bold)),
                Row(
                  children: [
                    Expanded(
                      child: RadioListTile<String>(
                        title: const Text('M'),
                        value: 'M',
                        groupValue: selectedSesso,
                        onChanged: (value) => setState(() => selectedSesso = value!),
                      ),
                    ),
                    Expanded(
                      child: RadioListTile<String>(
                        title: const Text('F'),
                        value: 'F',
                        groupValue: selectedSesso,
                        onChanged: (value) => setState(() => selectedSesso = value!),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annulla'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nomeController.text.isNotEmpty && dataController.text.isNotEmpty) {
                  await _dbService.insertPersona(Persona(
                    nome: nomeController.text,
                    dataNascita: dataController.text,
                    sesso: selectedSesso,
                    allergie: allergieController.text,
                    intolleranze: intolleranzeController.text,
                  ));
                  Navigator.pop(context);
                  _loadPersone();
                }
              },
              child: const Text('Salva'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _persone.isEmpty
          ? const Center(child: Text('Nessuna persona inserita'))
          : ListView.builder(
              itemCount: _persone.length,
              itemBuilder: (context, index) {
                final persona = _persone[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor:  const Color(0xFFFF8C42),
                      child: Text(
                        persona.nome[0].toUpperCase(),
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    title: Text(persona.nome, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('Data di nascita: ${persona.dataNascita}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _deletePersona(persona),
                        ),
                        const Icon(Icons.arrow_forward_ios),
                      ],
                    ),
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PersonaDetailScreen(persona: persona),
                        ),
                      );
                      if (!mounted) return;
                      _loadPersone();
                    },
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddPersonaDialog,
        backgroundColor: const Color(0xFFFF8C42),
        child: const Icon(Icons.add),
      ),
    );
  }
}
