// ignore_for_file: library_private_types_in_public_api
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/medicinale.dart';

class MedicinaleFasceScreen extends StatefulWidget {
  final Medicinale? medicinale;
  
  const MedicinaleFasceScreen({super.key, this.medicinale});

  @override
  _MedicinaleFasceScreenState createState() => _MedicinaleFasceScreenState();
}

class _MedicinaleFasceScreenState extends State<MedicinaleFasceScreen> {
  final TextEditingController _nomeController = TextEditingController();
  final TextEditingController _descrizioneController = TextEditingController();
  List<DoseFasciaEta> _fasce = [];
  String _categoriaSelezionata = 'Altro';
  
  final List<String> _categorie = [
    'Antipiretico',
    'Antibiotico',
    'Antidolorifico',
    'Antitussivo',
    'Antistaminico',
    'Antiemetico',
    'Altro',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.medicinale != null) {
      _nomeController.text = widget.medicinale!.nome;
      _descrizioneController.text = widget.medicinale!.descrizione;
      _fasce = List.from(widget.medicinale!.fasceDose);
      _categoriaSelezionata = widget.medicinale!.categoria;
    }
  }

  void _aggiungiFascia() {
    setState(() {
      _fasce.add(DoseFasciaEta(
        etaMin: 0,
        etaMax: 100,
        dose: '',
        frequenzaOre: 8,
      ));
    });
  }

  void _rimuoviFascia(int index) {
    setState(() {
      _fasce.removeAt(index);
    });
  }

  void _salva() {
    if (_nomeController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Inserisci il nome del medicinale')),
      );
      return;
    }

    if (_fasce.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aggiungi almeno una fascia di età')),
      );
      return;
    }

    // Verifica che tutte le fasce abbiano dati validi
    for (var fascia in _fasce) {
      if (fascia.dose.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Compila tutti i campi delle fasce')),
        );
        return;
      }
    }

    final medicinale = Medicinale(
      id: widget.medicinale?.id,
      nome: _nomeController.text,
      descrizione: _descrizioneController.text,
      fasceDose: _fasce,
      categoria: _categoriaSelezionata,
    );

    Navigator.pop(context, medicinale);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.medicinale == null ? 'Nuovo medicinale' : 'Modifica medicinale'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: _salva,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nomeController,
              decoration: const InputDecoration(
                labelText: 'Nome medicinale',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _descrizioneController,
              decoration: const InputDecoration(
                labelText: 'Descrizione',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _categoriaSelezionata,
              decoration: const InputDecoration(
                labelText: 'Categoria',
                border: OutlineInputBorder(),
              ),
              items: _categorie.map((cat) => DropdownMenuItem(
                value: cat,
                child: Text(cat),
              )).toList(),
              onChanged: (value) {
                setState(() {
                  _categoriaSelezionata = value ?? 'Altro';
                });
              },
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Fasce di età',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                ElevatedButton.icon(
                  onPressed: _aggiungiFascia,
                  icon: const Icon(Icons.add),
                  label: const Text('Aggiungi fascia'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF8C42),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_fasce.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'Nessuna fascia di età configurata.\nAggiungi almeno una fascia.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _fasce.length,
                itemBuilder: (context, index) {
                  return _buildFasciaCard(index);
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFasciaCard(int index) {
    final fascia = _fasce[index];
    
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Fascia ${index + 1}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _rimuoviFascia(index),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    initialValue: fascia.etaMin.toString(),
                    decoration: const InputDecoration(
                      labelText: 'Età min (anni)',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (value) {
                      setState(() {
                        _fasce[index] = DoseFasciaEta(
                          etaMin: int.tryParse(value) ?? 0,
                          etaMax: fascia.etaMax,
                          dose: fascia.dose,
                          frequenzaOre: fascia.frequenzaOre,
                        );
                      });
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    initialValue: fascia.etaMax.toString(),
                    decoration: const InputDecoration(
                      labelText: 'Età max (anni)',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (value) {
                      setState(() {
                        _fasce[index] = DoseFasciaEta(
                          etaMin: fascia.etaMin,
                          etaMax: int.tryParse(value) ?? 100,
                          dose: fascia.dose,
                          frequenzaOre: fascia.frequenzaOre,
                        );
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: fascia.dose,
              decoration: const InputDecoration(
                labelText: 'Dose (es: 500mg, 1 compressa)',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() {
                  _fasce[index] = DoseFasciaEta(
                    etaMin: fascia.etaMin,
                    etaMax: fascia.etaMax,
                    dose: value,
                    frequenzaOre: fascia.frequenzaOre,
                  );
                });
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: fascia.frequenzaOre.toString(),
              decoration: const InputDecoration(
                labelText: 'Frequenza (ore)',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (value) {
                setState(() {
                  _fasce[index] = DoseFasciaEta(
                    etaMin: fascia.etaMin,
                    etaMax: fascia.etaMax,
                    dose: fascia.dose,
                    frequenzaOre: int.tryParse(value) ?? 8,
                  );
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _descrizioneController.dispose();
    super.dispose();
  }
}
