import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/ui/ui.dart';
import '../../data/models/medicinale.dart';

class _EditableFascia {
  final Key key = UniqueKey();
  int etaMin;
  int etaMax;
  String dose;
  int frequenzaOre;

  _EditableFascia({
    required this.etaMin,
    required this.etaMax,
    required this.dose,
    required this.frequenzaOre,
  });

  DoseFasciaEta toModel() => DoseFasciaEta(
        etaMin: etaMin,
        etaMax: etaMax,
        dose: dose.trim(),
        frequenzaOre: frequenzaOre,
      );
}

class MedicinaleFasceScreen extends StatefulWidget {
  final Medicinale? medicinale;

  const MedicinaleFasceScreen({super.key, this.medicinale});

  @override
  State<MedicinaleFasceScreen> createState() => _MedicinaleFasceScreenState();
}

class _MedicinaleFasceScreenState extends State<MedicinaleFasceScreen> {
  final _nomeController = TextEditingController();
  final _descrizioneController = TextEditingController();
  final List<_EditableFascia> _fasce = [];
  String _categoriaSelezionata = 'Altro';

  static const List<String> _categorie = [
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
    final m = widget.medicinale;
    if (m != null) {
      _nomeController.text = m.nome;
      _descrizioneController.text = m.descrizione;
      _categoriaSelezionata = _categorie.contains(m.categoria) ? m.categoria : 'Altro';
      for (final f in m.fasceDose) {
        _fasce.add(_EditableFascia(
          etaMin: f.etaMin,
          etaMax: f.etaMax,
          dose: f.dose,
          frequenzaOre: f.frequenzaOre,
        ));
      }
    }
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _descrizioneController.dispose();
    super.dispose();
  }

  void _aggiungiFascia() {
    setState(() {
      _fasce.add(_EditableFascia(etaMin: 0, etaMax: 100, dose: '', frequenzaOre: 8));
    });
  }

  void _rimuoviFascia(int index) {
    setState(() => _fasce.removeAt(index));
  }

  void _salva() {
    if (_nomeController.text.trim().isEmpty) {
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
    for (final fascia in _fasce) {
      if (fascia.dose.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Compila la dose di tutte le fasce')),
        );
        return;
      }
    }

    Navigator.pop(
      context,
      Medicinale(
        id: widget.medicinale?.id,
        nome: _nomeController.text.trim(),
        descrizione: _descrizioneController.text.trim(),
        fasceDose: _fasce.map((f) => f.toModel()).toList(),
        categoria: _categoriaSelezionata,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.medicinale == null ? 'Nuovo medicinale' : 'Modifica medicinale'),
        actions: [
          TextButton.icon(
            onPressed: _salva,
            icon: const Icon(Icons.check),
            label: const Text('Salva'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
        children: [
          TextField(
            controller: _nomeController,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nome medicinale',
              prefixIcon: Icon(Icons.medication_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descrizioneController,
            decoration: const InputDecoration(
              labelText: 'Descrizione / note',
              prefixIcon: Icon(Icons.notes_outlined),
            ),
            maxLines: 2,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _categoriaSelezionata,
            decoration: const InputDecoration(
              labelText: 'Categoria',
              prefixIcon: Icon(Icons.category_outlined),
            ),
            items: _categorie.map((cat) => DropdownMenuItem(value: cat, child: Text(cat))).toList(),
            onChanged: (value) => setState(() => _categoriaSelezionata = value ?? 'Altro'),
          ),
          const SizedBox(height: 22),
          SectionHeader(
            title: 'Fasce di età',
            badge: '${_fasce.length}',
            trailing: FilledButton.tonalIcon(
              onPressed: _aggiungiFascia,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Fascia'),
            ),
          ),
          const SizedBox(height: 10),
          if (_fasce.isEmpty)
            EmptyState(
              compact: true,
              icon: Icons.layers_outlined,
              title: 'Nessuna fascia configurata',
              subtitle: 'Aggiungi almeno una fascia di dosaggio per età.',
              actionLabel: 'Aggiungi fascia',
              onAction: _aggiungiFascia,
            )
          else
            ..._fasce.asMap().entries.map((entry) {
              final index = entry.key;
              final fascia = entry.value;
              return KeyedSubtree(
                key: fascia.key,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Fascia ${index + 1}',
                                style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary),
                              ),
                              IconButton(
                                icon: Icon(Icons.delete_outline, color: c.critical),
                                onPressed: () => _rimuoviFascia(index),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  initialValue: fascia.etaMin.toString(),
                                  decoration: const InputDecoration(labelText: 'Età min'),
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                  onChanged: (v) => fascia.etaMin = int.tryParse(v) ?? 0,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  initialValue: fascia.etaMax.toString(),
                                  decoration: const InputDecoration(labelText: 'Età max'),
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                  onChanged: (v) => fascia.etaMax = int.tryParse(v) ?? 100,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: TextFormField(
                                  initialValue: fascia.dose,
                                  decoration: const InputDecoration(
                                    labelText: 'Dose (es. 500mg)',
                                  ),
                                  onChanged: (v) => fascia.dose = v,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  initialValue: fascia.frequenzaOre.toString(),
                                  decoration: const InputDecoration(labelText: 'Ogni (h)'),
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                  onChanged: (v) => fascia.frequenzaOre = int.tryParse(v) ?? 8,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
