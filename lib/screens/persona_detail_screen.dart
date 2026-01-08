// ignore_for_file: library_private_types_in_public_api
import 'package:flutter/material.dart';
import '../models/persona.dart';
import '../models/malattia.dart';
import '../models/misurazione_crescita.dart';
import '../services/database_service.dart';
import '../widgets/aggiungi_misurazione_dialog.dart';
import '../widgets/grafico_crescita_widget.dart';
import 'malattia_detail_screen.dart';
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
                if (_misurazioni.length > 1 && _getDataNascita() != null)
                  GraficoCrescitaWidget(
                    misurazioni: _misurazioni,
                    dataNascita: _getDataNascita()!,
                    isMinore: _isMinore(),
                  ),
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
            ],
          ),
        ),
      ),
    );
  }
}
