// ignore_for_file: library_private_types_in_public_api
import 'package:flutter/material.dart';
import '../models/persona.dart';
import '../models/malattia.dart';
import '../models/misurazione_crescita.dart';
import '../models/attivita_sportiva.dart';
import '../services/database_service.dart';
import '../widgets/aggiungi_misurazione_dialog.dart';
import '../widgets/grafico_salute_widget.dart';
import '../services/health_range_service.dart';
import '../services/percentile_service.dart';
import '../services/ai_service.dart';
import 'malattia_detail_screen.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:intl/intl.dart';

class PersonaDetailScreen extends StatefulWidget {
  final Persona persona;

  const PersonaDetailScreen({super.key, required this.persona});

  @override
  _PersonaDetailScreenState createState() => _PersonaDetailScreenState();
}

class _PersonaDetailScreenState extends State<PersonaDetailScreen> {
  final DatabaseService _dbService = DatabaseService();
  List<Malattia> _malattie = [];
  List<MisurazioneCrescita> _misurazioni = [];
  Persona? _personaAggiornata;
  String? _analisiAi;
  bool _isCaricamentoAi = false;
  final AiService _aiService = AiService();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    List<Malattia> tutteMalattie = await _dbService.getMalattie();
    List<MisurazioneCrescita> misurazioni = await _dbService.getMisurazioniCrescitaByPersona(widget.persona.id!);
    Persona? persona = await _dbService.getPersonaById(widget.persona.id!);
    setState(() {
      _malattie = tutteMalattie.where((m) => m.personaId == widget.persona.id).toList();
      _misurazioni = misurazioni;
      _personaAggiornata = persona;
      if (persona?.ultimaAnalisiAi != null && _analisiAi == null) {
        _analisiAi = persona!.ultimaAnalisiAi;
      }
    });
  }

  String _calcolaEta() {
    try {
      DateFormat format = DateFormat('dd/MM/yyyy');
      DateTime dataNascita = format.parse(widget.persona.dataNascita);
      DateTime oggi = DateTime.now();
      int eta = oggi.year - dataNascita.year;
      if (oggi.month < dataNascita.month || 
          (oggi.month == dataNascita.month && oggi.day < dataNascita.day)) {
        eta--;
      }
      return '$eta anni';
    } catch (e) {
      return '-';
    }
  }

  bool _isMinore() {
    try {
      DateFormat format = DateFormat('dd/MM/yyyy');
      DateTime dataNascita = format.parse(widget.persona.dataNascita);
      DateTime oggi = DateTime.now();
      int eta = oggi.year - dataNascita.year;
      if (oggi.month < dataNascita.month || 
          (oggi.month == dataNascita.month && oggi.day < dataNascita.day)) {
        eta--;
      }
      return eta < 18;
    } catch (e) {
      return false;
    }
  }

  DateTime? _getDataNascita() {
    try {
      DateFormat format = DateFormat('dd/MM/yyyy');
      return format.parse(widget.persona.dataNascita);
    } catch (e) {
      return null;
    }
  }

  Future<void> _aggiungiMisurazione() async {
    final risultato = await showDialog<MisurazioneCrescita>(
      context: context,
      builder: (context) => AggiungiMisurazioneDialog(personaId: widget.persona.id!),
    );

    if (risultato != null) {
      await _dbService.insertMisurazioneCrescita(risultato);
      _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Misurazione aggiunta con successo')),
        );
      }
    }
  }

  Future<void> _analizzaConAi() async {
    setState(() {
      _isCaricamentoAi = true;
      _analisiAi = null;
    });

    try {
      final analisi = await _aiService.analizzaSalute(
        _personaAggiornata ?? widget.persona,
        _misurazioni,
      );
      
      if (_personaAggiornata != null) {
        final personaConAnalisi = _personaAggiornata!.copyWith(ultimaAnalisiAi: analisi);
        await _dbService.updatePersona(personaConAnalisi);
        setState(() {
          _personaAggiornata = personaConAnalisi;
        });
      }

      setState(() {
        _analisiAi = analisi;
      });
    } finally {
      setState(() {
        _isCaricamentoAi = false;
      });
    }
  }

  Future<void> _modificaProfilo() async {
    final persona = _personaAggiornata ?? widget.persona;
    final allergieController = TextEditingController(text: persona.allergie);
    final intolleranzeController = TextEditingController(text: persona.intolleranze);

    final salvato = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Modifica Profilo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: allergieController,
              decoration: const InputDecoration(labelText: 'Allergie'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: intolleranzeController,
              decoration: const InputDecoration(labelText: 'Intolleranze'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Salva'),
          ),
        ],
      ),
    );

    if (salvato == true) {
      final nuovaPersona = persona.copyWith(
        allergie: allergieController.text,
        intolleranze: intolleranzeController.text,
      );
      await _dbService.updatePersona(nuovaPersona);
      _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profilo aggiornato')),
        );
      }
    }
  }

  Future<void> _aggiungiFitness() async {
    final persona = _personaAggiornata ?? widget.persona;
    final sportController = TextEditingController();
    final kmOreController = TextEditingController();
    final obiettiviController = TextEditingController();

    final salvato = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Aggiungi Sport'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: sportController,
              decoration: const InputDecoration(labelText: 'Sport Praticato'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: kmOreController,
              decoration: const InputDecoration(labelText: 'Km o Ore Settimanali'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: obiettiviController,
              decoration: const InputDecoration(labelText: 'Obiettivo'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Aggiungi'),
          ),
        ],
      ),
    );

    if (salvato == true && sportController.text.isNotEmpty) {
      final nuovaAttivita = AttivitaSportiva(
        sport: sportController.text,
        kmOreSettimanali: kmOreController.text,
        obiettivi: obiettiviController.text,
      );
      
      final nuoveAttivita = List<AttivitaSportiva>.from(persona.attivitaSportive)..add(nuovaAttivita);
      
      final nuovaPersona = persona.copyWith(
        attivitaSportive: nuoveAttivita,
      );
      
      await _dbService.updatePersona(nuovaPersona);
      _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sport aggiunto')),
        );
      }
    }
  }
  
  Future<void> _rimuoviFitness(int index) async {
    final persona = _personaAggiornata ?? widget.persona;
    
    final conferma = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Conferma'),
        content: const Text('Vuoi eliminare questo sport?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Elimina'),
          ),
        ],
      ),
    );

    if (conferma == true) {
      final nuoveAttivita = List<AttivitaSportiva>.from(persona.attivitaSportive)..removeAt(index);
      
      final nuovaPersona = persona.copyWith(
        attivitaSportive: nuoveAttivita,
      );
      
      await _dbService.updatePersona(nuovaPersona);
      _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sport eliminato')),
        );
      }
    }
  }

  Future<void> _modificaPreferenzeAllenamento() async {
    final persona = _personaAggiornata ?? widget.persona;
    final preferenzaController = TextEditingController(text: persona.preferenzaAllenamento);
    final durataController = TextEditingController(text: persona.durataAllenamento);

    final salvato = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Preferenze Allenamento'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: preferenzaController,
              decoration: const InputDecoration(
                labelText: 'Tipologia (es: Corpo Libero, Pesi...)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: durataController,
              decoration: const InputDecoration(
                labelText: 'Durata (es: 60 min, 1h 30m...)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Salva'),
          ),
        ],
      ),
    );

    if (salvato == true) {
      final nuovaPersona = persona.copyWith(
        preferenzaAllenamento: preferenzaController.text,
        durataAllenamento: durataController.text,
      );
      await _dbService.updatePersona(nuovaPersona);
      _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Preferenze aggiornate')),
        );
      }
    }
  }

  Widget _buildTendenzaFebbre(Malattia malattia) {
    if (malattia.misurazioni.isEmpty) {
      return SizedBox.shrink();
    }
    
    MisurazioneFebbre ultimaMisurazione = malattia.misurazioni.last;
    
    if (malattia.misurazioni.length < 2) {
      return Row(
        children: [
          Icon(Icons.thermostat, size: 16, color: Colors.orange),
          SizedBox(width: 4),
          Text('${ultimaMisurazione.valore}°C', style: TextStyle(fontSize: 12)),
        ],
      );
    }
    
    MisurazioneFebbre penultimaMisurazione = malattia.misurazioni[malattia.misurazioni.length - 2];
    bool aumentata = ultimaMisurazione.valore > penultimaMisurazione.valore;
    
    return Row(
      children: [
        Icon(Icons.thermostat, size: 16, color: Colors.orange),
        SizedBox(width: 4),
        Text('${ultimaMisurazione.valore}°C', style: TextStyle(fontSize: 12)),
        SizedBox(width: 4),
        Icon(
          aumentata ? Icons.arrow_upward : Icons.arrow_downward,
          size: 16,
          color: aumentata ? Colors.red : Colors.green,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.persona.nome),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: _modificaProfilo,
            tooltip: 'Modifica Profilo',
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 40,
                            backgroundColor:  const Color(0xFFFF8C42),
                            child: Text(
                              widget.persona.nome[0].toUpperCase(),
                              style: const TextStyle(fontSize: 32, color: Colors.white),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.persona.nome,
                                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.cake, size: 16, color: Colors.grey),
                                    const SizedBox(width: 4),
                                    Text(widget.persona.dataNascita),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    const Icon(Icons.timeline, size: 16, color: Colors.grey),
                                    const SizedBox(width: 4),
                                    Text(_calcolaEta()),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                if ((_personaAggiornata ?? widget.persona).allergie?.isNotEmpty ?? false)
                                  Text(
                                    'Allergie: ${(_personaAggiornata ?? widget.persona).allergie}',
                                    style: const TextStyle(fontSize: 12, color: Colors.red, fontWeight: FontWeight.bold),
                                  ),
                                if ((_personaAggiornata ?? widget.persona).intolleranze?.isNotEmpty ?? false)
                                  Text(
                                    'Intolleranze: ${(_personaAggiornata ?? widget.persona).intolleranze}',
                                    style: const TextStyle(fontSize: 12, color: Colors.orange, fontWeight: FontWeight.bold),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              // Sezione Crescita
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Crescita',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Row(
                    children: [
                      if (_misurazioni.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF8C42).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${_misurazioni.length} misurazioni',
                            style: const TextStyle(
                              color: Color(0xFFFF8C42),
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: _aggiungiMisurazione,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Aggiungi'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF8C42),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_misurazioni.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Column(
                        children: const [
                          Icon(Icons.monitor_weight, size: 48, color: Colors.grey),
                          SizedBox(height: 8),
                          Text(
                            'Nessuna misurazione registrata',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else ...[
                // Grafico se ci sono più di 1 misurazione
                if (_misurazioni.length > 1 && _getDataNascita() != null) ...[
                  Builder(
                    builder: (context) {
                      final hasPeso = _misurazioni.any((m) => m.peso != null);
                      final hasAltezza = _misurazioni.any((m) => m.altezza != null);
                      final persona = _personaAggiornata ?? widget.persona;
                      final sessoValue = persona.sesso == 'F' ? Sesso.femmina : Sesso.maschio;
                      
                      String? percentilePeso;
                      String? percentileAltezza;

                      if (_isMinore()) {
                        final ultima = _misurazioni.last;
                        final nascita = _getDataNascita()!;
                        int mesi = (ultima.data.year - nascita.year) * 12 + ultima.data.month - nascita.month;
                        if (ultima.data.day < nascita.day) mesi--;
                        
                        if (ultima.peso != null) {
                          final p = PercentileService.calcolaPercentile(
                            etaMesi: mesi, valore: ultima.peso!, tipo: PercentileType.peso, sesso: sessoValue);
                          if (p != null) percentilePeso = 'Percentile: ${p.toStringAsFixed(0)}°';
                        }
                        if (ultima.altezza != null) {
                          final p = PercentileService.calcolaPercentile(
                            etaMesi: mesi, valore: ultima.altezza!, tipo: PercentileType.altezza, sesso: sessoValue);
                          if (p != null) percentileAltezza = 'Percentile: ${p.toStringAsFixed(0)}°';
                        }
                      }

                      return GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 1.4,
                        children: [
                          if (hasPeso)
                            GraficoSaluteWidget(
                              titolo: 'Peso',
                              valori: _misurazioni.map((m) => m.peso ?? 0.0).where((v) => v > 0).toList(),
                              date: _misurazioni.map((m) => m.data).toList(),
                              isCompact: true,
                              colore: Colors.blue,
                              unit: 'kg',
                              badge: percentilePeso,
                            ),
                          if (hasAltezza)
                            GraficoSaluteWidget(
                              titolo: 'Altezza',
                              valori: _misurazioni.map((m) => m.altezza ?? 0.0).where((v) => v > 0).toList(),
                              date: _misurazioni.map((m) => m.data).toList(),
                              isCompact: true,
                              colore: Colors.green,
                              unit: 'cm',
                              badge: percentileAltezza,
                            ),
                        ],
                      );
                    },
                  ),
                ],
                const SizedBox(height: 12),
                // Lista delle misurazioni
                Card(
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(4),
                            topRight: Radius.circular(4),
                          ),
                        ),
                        child: Row(
                          children: const [
                            Expanded(
                              flex: 2,
                              child: Text(
                                'Data',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                'Peso (kg)',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                'Altezza (cm)',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            SizedBox(width: 40),
                          ],
                        ),
                      ),
                      ..._misurazioni.reversed.take(10).map((misurazione) {
                        return ListTile(
                          dense: true,
                          title: Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: Text(
                                  DateFormat('dd/MM/yyyy').format(misurazione.data),
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  misurazione.peso != null
                                      ? misurazione.peso!.toStringAsFixed(1)
                                      : '-',
                                  style: const TextStyle(fontSize: 13),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  misurazione.altezza != null
                                      ? misurazione.altezza!.toStringAsFixed(1)
                                      : '-',
                                  style: const TextStyle(fontSize: 13),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete, size: 18, color: Colors.red),
                            onPressed: () async {
                              final conferma = await showDialog<bool>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Conferma'),
                                  content: const Text('Vuoi eliminare questa misurazione?'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context, false),
                                      child: const Text('Annulla'),
                                    ),
                                    ElevatedButton(
                                      onPressed: () => Navigator.pop(context, true),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.red,
                                      ),
                                      child: const Text('Elimina'),
                                    ),
                                  ],
                                ),
                              );
                              if (conferma == true) {
                                await _dbService.deleteMisurazioneCrescita(
                                  widget.persona.id!,
                                  misurazione.id!,
                                );
                                _loadData();
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Misurazione eliminata')),
                                  );
                                }
                              }
                            },
                          ),
                        );
                      }).toList(),
                      if (_misurazioni.length > 10)
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text(
                            'Mostrate le ultime 10 misurazioni su ${_misurazioni.length}',
                            style: const TextStyle(fontSize: 11, color: Colors.grey),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              if (_misurazioni.isNotEmpty) ...[
                const Text(
                  'Analisi Corporea',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                _buildBodyCompositionCharts(),
              ],
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Storico Malattie', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color:  Color(0xFFFF8C42).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_malattie.length} malattie',
                      style: const TextStyle(color:  Color(0xFFFF8C42), fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _malattie.isEmpty
                  ? Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Column(
                            children: const [
                              Icon(Icons.health_and_safety, size: 48, color: Colors.grey),
                              SizedBox(height: 8),
                              Text(
                                'Nessuna malattia registrata',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : Column(
                      children: _malattie.map((malattia) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: malattia.dataFine == null ? Colors.orange : Colors.green,
                            child: Icon(
                              malattia.dataFine == null ? Icons.healing : Icons.check,
                              color: Colors.white,
                            ),
                          ),
                          title: Text(
                            malattia.nome,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Inizio: ${malattia.dataInizio}'),
                              if (malattia.dataFine != null)
                                Text('Fine: ${malattia.dataFine}')
                              else
                                Text('In corso', style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.thermostat, size: 14, color:  Color(0xFFFF8C42)),
                                  const SizedBox(width: 4),
                                  Text('${malattia.misurazioni.length}', style: const TextStyle(fontSize: 11)),
                                  const SizedBox(width: 12),
                                  const Icon(Icons.medication, size: 14, color:  Color(0xFF6B3410)),
                                  const SizedBox(width: 4),
                                  Text('${malattia.somministrazioni.length}', style: const TextStyle(fontSize: 11)),
                                  const SizedBox(width: 12),
                                  _buildTendenzaFebbre(malattia),
                                ],
                              ),
                            ],
                          ),
                          trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => MalattiaDetailScreen(malattia: malattia),
                              ),
                            );
                            _loadData();
                          },
                        ),
                      )).toList(),
                    ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Fitness', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.settings, size: 20),
                        onPressed: _modificaPreferenzeAllenamento,
                        tooltip: 'Preferenze Allenamento',
                      ),
                      IconButton(
                        icon: const Icon(Icons.add, size: 20),
                        onPressed: _aggiungiFitness,
                        tooltip: 'Aggiungi Sport',
                      ),
                    ],
                  ),
                ],
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Preferenze Generali',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.fitness_center, size: 16, color: Colors.blueGrey),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Tipologia: ${(_personaAggiornata ?? widget.persona).preferenzaAllenamento ?? 'Non impostata'}',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.timer, size: 16, color: Colors.blueGrey),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Durata singola sessione: ${(_personaAggiornata ?? widget.persona).durataAllenamento ?? 'Non impostata'}',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if ((_personaAggiornata ?? widget.persona).attivitaSportive.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Column(
                        children: const [
                          Icon(Icons.directions_run, size: 48, color: Colors.grey),
                          SizedBox(height: 8),
                          Text('Nessuno sport registrato', style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    ),
                  ),
                )
              else
                ...(_personaAggiornata ?? widget.persona).attivitaSportive.asMap().entries.map((entry) {
                  int idx = entry.key;
                  var attivita = entry.value;
                  return Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Colors.blue,
                        child: Icon(Icons.directions_run, color: Colors.white),
                      ),
                      title: Text(attivita.sport, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Frequenza: ${attivita.kmOreSettimanali}'),
                          Text('Obiettivo: ${attivita.obiettivi}'),
                        ],
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _rimuoviFitness(idx),
                      ),
                    ),
                  );
                }).toList(),
              const SizedBox(height: 24),
              const Text(
                'Analisi e Consigli AI',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_analisiAi == null && !_isCaricamentoAi)
                        Column(
                          children: [
                            const Icon(Icons.psychology, size: 48, color: Colors.blue),
                            const SizedBox(height: 12),
                            const Text(
                              'Ricevi consigli personalizzati sulla base dei tuoi dati e misurazioni.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: _analizzaConAi,
                              icon: const Icon(Icons.auto_awesome),
                              label: const Text('Genera Analisi AI'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ],
                        )
                      else if (_isCaricamentoAi)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Column(
                              children: [
                                CircularProgressIndicator(),
                                SizedBox(height: 16),
                                Text('Gemini sta analizzando i tuoi dati...'),
                              ],
                            ),
                          ),
                        )
                      else if (_analisiAi != null)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Risposta di Gemini:', style: TextStyle(fontWeight: FontWeight.bold)),
                                IconButton(
                                  icon: const Icon(Icons.refresh, size: 20),
                                  onPressed: _analizzaConAi,
                                  tooltip: 'Rigenera analisi',
                                ),
                              ],
                            ),
                            const Divider(),
                            MarkdownBody(
                              data: _analisiAi!,
                              selectable: true,
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBodyCompositionCharts() {
    final persona = _personaAggiornata ?? widget.persona;
    final age = HealthRangeService.calculateAge(persona.dataNascita);
    final sex = persona.sesso ?? 'M';
    final height = _misurazioni.isNotEmpty ? _misurazioni.last.altezza ?? 0.0 : 0.0;
    final weight = _misurazioni.isNotEmpty ? _misurazioni.last.peso ?? 0.0 : 0.0;

    final date = _misurazioni.map((m) => m.data).toList();

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.4,
      children: [
        GraficoSaluteWidget(
          titolo: 'Peso',
          valori: _misurazioni.map((m) => m.peso ?? 0.0).toList(),
          date: date,
          isCompact: true,
          colore: Colors.blue,
        ),
        GraficoSaluteWidget(
          titolo: 'Grasso (BF)',
          valori: _misurazioni.map((m) => m.grassoCorporeo ?? 0.0).toList(),
          date: date,
          rangeOttimale: HealthRangeService.getBodyFatRange(age, sex),
          isCompact: true,
          colore: Colors.orange,
        ),
        GraficoSaluteWidget(
          titolo: 'Acqua (TBW)',
          valori: _misurazioni.map((m) => m.acquaCorporea ?? 0.0).toList(),
          date: date,
          rangeOttimale: HealthRangeService.getBodyWaterRange(sex),
          isCompact: true,
          colore: Colors.cyan,
        ),
        GraficoSaluteWidget(
          titolo: 'Muscolo (MM)',
          valori: _misurazioni.map((m) => m.massaMuscolare ?? 0.0).toList(),
          date: date,
          rangeOttimale: HealthRangeService.getMuscleMassRange(sex, height),
          isCompact: true,
          colore: Colors.purple,
        ),
        GraficoSaluteWidget(
          titolo: 'Ossa (BM)',
          valori: _misurazioni.map((m) => m.massaOssea ?? 0.0).toList(),
          date: date,
          rangeOttimale: HealthRangeService.getBoneMassRange(sex, weight),
          isCompact: true,
          colore: Colors.blueGrey,
        ),
        GraficoSaluteWidget(
          titolo: 'BMI',
          valori: _misurazioni.map((m) => m.bmi ?? 0.0).toList(),
          date: date,
          rangeOttimale: HealthRangeService.getBmiRange(),
          isCompact: true,
          colore: Colors.green,
        ),
      ],
    );
  }
}
