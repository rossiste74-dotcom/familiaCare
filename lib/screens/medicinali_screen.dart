// ignore_for_file: library_private_types_in_public_api
import 'package:flutter/material.dart';
import '../models/medicinale.dart';
import '../services/database_service.dart';

class MedicinaliScreen extends StatefulWidget {
  const MedicinaliScreen({super.key});

  @override
  _MedicinaliScreenState createState() => _MedicinaliScreenState();
}

class _MedicinaliScreenState extends State<MedicinaliScreen> {
  final DatabaseService _dbService = DatabaseService();
  List<Medicinale> _medicinali = [];

  @override
  void initState() {
    super.initState();
    _loadMedicinali();
  }

  Future<void> _loadMedicinali() async {
    List<Medicinale> medicinali = await _dbService.getMedicinali();
    setState(() {
      _medicinali = medicinali;
    });
  }

  Future<void> _deleteMedicinale(Medicinale medicinale) async {
    if (!mounted) return;
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Elimina medicinale'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Sei sicuro di voler eliminare "${medicinale.nome}"?'),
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
      await _dbService.deleteMedicinale(medicinale.id!);
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${medicinale.nome} eliminato con successo'),
          backgroundColor: Colors.green,
        ),
      );
      
      _loadMedicinali();
    }
  }

  Future<void> _showAddMedicinaleDialog([Medicinale? medicinale]) async {
    final TextEditingController nomeController = TextEditingController(text: medicinale?.nome);
    final TextEditingController descrizioneController = TextEditingController(text: medicinale?.descrizione);
    final TextEditingController frequenzaController = TextEditingController(text: medicinale?.frequenza);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(medicinale == null ? 'Aggiungi medicinale' : 'Modifica medicinale'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nomeController,
              decoration: InputDecoration(labelText: 'Nome'),
            ),
            TextField(
              controller: descrizioneController,
              decoration: InputDecoration(labelText: 'Descrizione'),
            ),
            TextField(
              controller: frequenzaController,
              decoration: InputDecoration(labelText: 'Frequenza di somministrazione'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nomeController.text.isNotEmpty &&
                  descrizioneController.text.isNotEmpty &&
                  frequenzaController.text.isNotEmpty) {
                if (medicinale == null) {
                  await _dbService.insertMedicinale(Medicinale(
                    nome: nomeController.text,
                    descrizione: descrizioneController.text,
                    frequenza: frequenzaController.text,
                  ));
                } else {
                  await _dbService.updateMedicinale(Medicinale(
                    id: medicinale.id,
                    nome: nomeController.text,
                    descrizione: descrizioneController.text,
                    frequenza: frequenzaController.text,
                  ));
                }
                Navigator.pop(context);
                _loadMedicinali();
              }
            },
            child: Text('Salva'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _medicinali.isEmpty
          ? const Center(child: Text('Nessun medicinale inserito'))
          : ListView.builder(
              itemCount: _medicinali.length,
              itemBuilder: (context, index) {
                final medicinale = _medicinali[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    title: Text(medicinale.nome, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Descrizione: ${medicinale.descrizione}'),
                        Text('Frequenza: ${medicinale.frequenza}'),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Color(0xFFFF8C42)),
                          onPressed: () => _showAddMedicinaleDialog(medicinale),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _deleteMedicinale(medicinale),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddMedicinaleDialog,
        backgroundColor: const Color(0xFFFF8C42),
        child: const Icon(Icons.add),
      ),
    );
  }
}
