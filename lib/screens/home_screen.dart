// ignore_for_file: library_private_types_in_public_api
import 'package:flutter/material.dart';
import '../models/persona.dart';
import '../models/malattia.dart';
import '../models/medicinale.dart';
import '../models/scheduled_reminder.dart';
import '../services/database_service.dart';
import '../services/reminder_service.dart';
import '../widgets/fitness_summary_widget.dart';
import 'package:intl/intl.dart';
import 'malattia_detail_screen.dart';
import 'reminders_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final DatabaseService _dbService = DatabaseService();
  final ReminderService _reminderService = ReminderService();
  List<Persona> _persone = [];
  List<Malattia> _malattie = [];
  List<Medicinale> _medicinali = [];
  List<ScheduledReminder> _upcomingReminders = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });
    
    List<Persona> persone = await _dbService.getPersone();
    List<Malattia> malattie = await _dbService.getMalattie();
    List<Medicinale> medicinali = await _dbService.getMedicinali();
    List<ScheduledReminder> reminders = await _reminderService.getUpcomingReminders(limit: 5);
    
    setState(() {
      _persone = persone;
      _malattie = malattie;
      _medicinali = medicinali;
      _upcomingReminders = reminders;
      _isLoading = false;
    });
  }

  List<Malattia> _getMalattieInCorso() {
    return _malattie.where((m) => m.dataFine == null || m.dataFine!.isEmpty).toList();
  }

  List<Map<String, dynamic>> _getProssimeSomministrazioni() {
    List<Map<String, dynamic>> prossime = [];
    
    print('=== DEBUG: Calcolo prossime somministrazioni ===');
    print('Numero malattie in corso: ${_getMalattieInCorso().length}');
    print('Numero medicinali caricati: ${_medicinali.length}');
    for (var med in _medicinali) {
      print('  - Medicinale: id=${med.id}, nome=${med.nome}, frequenza=${med.frequenza}');
    }
    
    for (var malattia in _getMalattieInCorso()) {
      print('Malattia: ${malattia.nome}, Somministrazioni: ${malattia.somministrazioni.length}');
      
      for (var somm in malattia.somministrazioni) {
        print('  - Somministrazione: ora=${somm.ora}, medicinaleId=${somm.medicinaleId} (type: ${somm.medicinaleId.runtimeType})');
        
        try {
          DateFormat format = DateFormat('dd/MM/yyyy HH:mm');
          DateTime dataSomm = format.parse(somm.ora);
          print('    Data parsed: $dataSomm');
          
          // Trova il medicinale
          Medicinale? med = _medicinali.firstWhere(
            (m) {
              print('      Confronto: m.id=${m.id} (type: ${m.id.runtimeType}) vs somm.medicinaleId=${somm.medicinaleId} (type: ${somm.medicinaleId.runtimeType})');
              return m.id == somm.medicinaleId;
            },
            orElse: () => Medicinale(nome: 'Sconosciuto', descrizione: '', frequenza: ''),
          );
          print('    Medicinale trovato: ${med.nome}, frequenza: ${med.frequenza}');
          
          // Calcola prossima somministrazione
          DateTime prossima = dataSomm.add(Duration(hours: somm.frequenzaOre));
          print('    Prossima somministrazione: $prossima');
          print('    Ora attuale: ${DateTime.now()}');
          print('    È nel futuro? ${prossima.isAfter(DateTime.now())}');
          print('    È entro 6 ore? ${prossima.isBefore(DateTime.now().add(Duration(hours: 6)))}');
          
          // Se è nelle prossime 6 ore
          if (prossima.isAfter(DateTime.now()) && 
              prossima.isBefore(DateTime.now().add(Duration(hours: 6)))) {
            prossime.add({
              'malattia': malattia,
              'medicinale': med,
              'ora': prossima,
              'personaId': malattia.personaId,
              'dose': somm.dose,
            });
            print('    ✓ AGGIUNTA alle prossime!');
          } else {
            print('    ✗ NON aggiunta (fuori finestra 6 ore)');
          }
        } catch (e) {
          // Log dell'errore per debugging
          print('Errore parsing somministrazione: $e');
        }
      }
    }
    
    print('Totale prossime somministrazioni trovate: ${prossime.length}');
    
    // Ordina per ora
    prossime.sort((a, b) => (a['ora'] as DateTime).compareTo(b['ora'] as DateTime));
    return prossime.take(3).toList();
  }

  List<Malattia> _getMalattieConFebbreAlta() {
    return _getMalattieInCorso().where((malattia) {
      if (malattia.misurazioni.isEmpty) return false;
      var ultimaMisurazione = malattia.misurazioni.last;
      return ultimaMisurazione.valore >= 38.0;
    }).toList();
  }

  String _getPersonaNome(int id) {
    print('DEBUG _getPersonaNome: cercando id=$id (type: ${id.runtimeType})');
    print('  Persone disponibili:');
    for (var p in _persone) {
      print('    - id=${p.id} (type: ${p.id.runtimeType}), nome=${p.nome}');
    }
    try {
      var persona = _persone.firstWhere((p) => p.id == id);
      print('  ✓ Trovata: ${persona.nome}');
      return persona.nome;
    } catch (e) {
      print('  ✗ NON trovata! Errore: $e');
      return 'Sconosciuto';
    }
  }

  Color _getStatoPersonaColor(int personaId) {
    var malattiePersona = _getMalattieInCorso().where((m) => m.personaId == personaId).toList();
    
    if (malattiePersona.isEmpty) return Colors.green;
    
    // Controlla se ha febbre alta
    for (var malattia in malattiePersona) {
      if (malattia.misurazioni.isNotEmpty) {
        var ultimaMisurazione = malattia.misurazioni.last;
        if (ultimaMisurazione.valore >= 38.5) return Colors.red;
        if (ultimaMisurazione.valore >= 37.5) return Colors.orange;
      }
    }
    
    return Colors.yellow;
  }

  IconData _getStatoPersonaIcon(int personaId) {
    var malattiePersona = _getMalattieInCorso().where((m) => m.personaId == personaId).toList();
    
    if (malattiePersona.isEmpty) return Icons.check_circle;
    
    for (var malattia in malattiePersona) {
      if (malattia.misurazioni.isNotEmpty) {
        var ultimaMisurazione = malattia.misurazioni.last;
        if (ultimaMisurazione.valore >= 38.0) return Icons.local_fire_department;
      }
    }
    
    return Icons.sick;
  }

  String _getUltimaMisurazione(int personaId) {
    print('DEBUG _getUltimaMisurazione: cercando personaId=$personaId');
    var malattiePersona = _getMalattieInCorso().where((m) {
      print('  Malattia: ${m.nome}, m.personaId=${m.personaId} (type: ${m.personaId.runtimeType})');
      return m.personaId == personaId;
    }).toList();
    
    print('  Malattie trovate per questa persona: ${malattiePersona.length}');
    
    for (var malattia in malattiePersona) {
      print('    Malattia ${malattia.nome}: misurazioni=${malattia.misurazioni.length}');
      if (malattia.misurazioni.isNotEmpty) {
        var ultimaMisurazione = malattia.misurazioni.last;
        print('    ✓ Ultima misurazione: ${ultimaMisurazione.valore}°C');
        return '${ultimaMisurazione.valore}°C';
      }
    }
    
    print('  ✗ Nessuna misurazione trovata');
    return 'Nessuna misurazione';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    List<Malattia> malattieInCorso = _getMalattieInCorso();
    List<Malattia> febbreAlta = _getMalattieConFebbreAlta();
    List<Map<String, dynamic>> prossimeSomm = _getProssimeSomministrazioni();

    return RefreshIndicator(
      onRefresh: _loadData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Barra rapida Reminder
              if (_upcomingReminders.isNotEmpty)
                Card(
                  color: const Color(0xFFFF8C42).withOpacity(0.1),
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => RemindersScreen()),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          const Icon(Icons.notifications_active, color: Color(0xFFFF8C42), size: 32),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${_upcomingReminders.length} Reminder programmati',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _upcomingReminders.first.medicineName,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey[700],
                                  ),
                                ),
                                Text(
                                  'Prossimo: ${DateFormat('HH:mm').format(_upcomingReminders.first.scheduledTime)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFFFF8C42),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, color: Color(0xFF6B3410)),
                        ],
                      ),
                    ),
                  ),
                ),
              
              const SizedBox(height: 16),
              
              // Alert e Priorità
              if (febbreAlta.isNotEmpty || prossimeSomm.isNotEmpty) ...[
                Text(
                  'Alert e Priorità',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                
                // Febbre alta
                if (febbreAlta.isNotEmpty)
                  Card(
                    color: Colors.red[50],
                    child: ListTile(
                      leading: const Icon(Icons.local_fire_department, color: Colors.red, size: 32),
                      title: Text(
                        'Febbre alta rilevata',
                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red[900]),
                      ),
                      subtitle: Text(
                        '${febbreAlta.length} ${febbreAlta.length == 1 ? 'persona' : 'persone'} con febbre ≥ 38°C',
                      ),
                    ),
                  ),
                
                // Prossime somministrazioni
                if (prossimeSomm.isNotEmpty)
                  Card(
                    color: Colors.orange[50],
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.access_time, color: Colors.orange, size: 32),
                          title: Text(
                            'Prossime somministrazioni',
                            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange[900]),
                          ),
                        ),
                        ...prossimeSomm.map((somm) {
                          DateTime ora = somm['ora'] as DateTime;
                          Duration diff = ora.difference(DateTime.now());
                          String timeStr = diff.inHours > 0 
                            ? 'tra ${diff.inHours}h ${diff.inMinutes % 60}m'
                            : 'tra ${diff.inMinutes}m';
                          
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            child: Row(
                              children: [
                                Icon(Icons.medication, size: 16, color: Colors.orange[700]),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${_getPersonaNome(somm['personaId'])} - ${(somm['medicinale'] as Medicinale).nome}',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                                Text(
                                  timeStr,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.orange[700],
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                
                const SizedBox(height: 20),
              ],

              // Panoramica Famiglia
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Panoramica Famiglia',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  Chip(
                    label: Text(
                      '${malattieInCorso.length} in corso',
                      style: const TextStyle(fontSize: 12),
                    ),
                    backgroundColor: malattieInCorso.isEmpty ? Colors.green[100] : Colors.orange[100],
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Card Persone
              _persone.isEmpty
                  ? Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Column(
                            children: [
                              const Icon(Icons.people_outline, size: 48, color: Colors.grey),
                              const SizedBox(height: 8),
                              Text(
                                'Nessuna persona inserita',
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 1.2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      itemCount: _persone.length,
                      itemBuilder: (context, index) {
                        final persona = _persone[index];
                        Color statusColor = _getStatoPersonaColor(persona.id!);
                        IconData statusIcon = _getStatoPersonaIcon(persona.id!);
                        String temperatura = _getUltimaMisurazione(persona.id!);
                        
                        return Card(
                          elevation: 2,
                          child: InkWell(
                            onTap: () {
                              // Trova malattie in corso per questa persona
                              var malattiePersona = malattieInCorso
                                  .where((m) => m.personaId == persona.id!)
                                  .toList();
                              if (malattiePersona.isNotEmpty) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => MalattiaDetailScreen(
                                      malattia: malattiePersona.first,
                                    ),
                                  ),
                                ).then((_) => _loadData());
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Stack(
                                    children: [
                                      CircleAvatar(
                                        radius: 30,
                                        backgroundColor:   const Color(0xFF6B3410),
                                        child: Text(
                                          persona.nome[0].toUpperCase(),
                                          style: const TextStyle(
                                            fontSize: 28,
                                            fontWeight: FontWeight.bold,
                                            color:  Color(0xFFFF8C42),
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        right: 0,
                                        bottom: 0,
                                        child: Container(
                                          padding: const EdgeInsets.all(4),
                                          decoration: BoxDecoration(
                                            color: statusColor,
                                            shape: BoxShape.circle,
                                            border: Border.all(color: Colors.white, width: 2),
                                          ),
                                          child: Icon(
                                            statusIcon,
                                            size: 16,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    persona.nome,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    temperatura,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),

              const SizedBox(height: 20),

              // Forma Fisica Famiglia
              if (_persone.any((p) => p.misurazioniCrescita.isNotEmpty)) ...[
                Text(
                  'Forma Fisica Famiglia',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 380, // Adeguato al FitnessSummaryWidget
                  child: PageView(
                    controller: PageController(viewportFraction: 0.95),
                    padEnds: false,
                    children: _persone
                        .where((p) => p.misurazioniCrescita.isNotEmpty)
                        .map((p) => FitnessSummaryWidget(persona: p))
                        .toList(),
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Malattie in corso
              if (malattieInCorso.isNotEmpty) ...[
                Text(
                  'Malattie in corso',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                ...malattieInCorso.take(5).map((malattia) {
                  String nomePersona = _getPersonaNome(malattia.personaId);
                  String temperatura = malattia.misurazioni.isNotEmpty
                      ? '${malattia.misurazioni.last.valore}°C'
                      : 'N/A';
                  
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor:  const Color(0xFFFF8C42),
                        child: Text(nomePersona[0].toUpperCase()),
                      ),
                      title: Text(malattia.nome),
                      subtitle: Text('$nomePersona • Dal ${malattia.dataInizio}'),
                      trailing: malattia.misurazioni.isNotEmpty
                          ? Chip(
                              label: Text(temperatura, style: const TextStyle(fontSize: 12)),
                              backgroundColor: malattia.misurazioni.last.valore >= 38
                                  ? Colors.red[100]
                                  : Colors.green[100],
                            )
                          : null,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => MalattiaDetailScreen(malattia: malattia),
                          ),
                        ).then((_) => _loadData());
                      },
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
