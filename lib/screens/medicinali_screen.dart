import 'package:flutter/material.dart';
import '../models/medicinale.dart';
import '../services/database_service.dart';

class MedicinaliScreen extends StatefulWidget {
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
          ? Center(child: Text('Nessun medicinale inserito'))
          : ListView.builder(
              itemCount: _medicinali.length,
              itemBuilder: (context, index) {
                final medicinale = _medicinali[index];
                return Card(
                  margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    title: Text(medicinale.nome, style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Descrizione: ${medicinale.descrizione}'),
                        Text('Frequenza: ${medicinale.frequenza}'),
                      ],
                    ),
                    trailing: IconButton(
                      icon: Icon(Icons.edit, color:  Color(0xFFFF8C42)),
                      onPressed: () => _showAddMedicinaleDialog(medicinale),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddMedicinaleDialog,
        child: Icon(Icons.add),
        backgroundColor: Color(0xFFFF8C42),
      ),
    );
  }
}
