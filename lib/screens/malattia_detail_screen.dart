// ignore_for_file: library_private_types_in_public_api
import 'package:flutter/material.dart';
import '../models/malattia.dart';
import '../models/medicinale.dart';
import '../models/persona.dart';
import '../services/database_service.dart';
import '../services/therapy_parser.dart';
import '../services/reminder_service.dart';
import '../models/therapy_rule.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:image_picker/image_picker.dart';
import '../services/ai_service.dart';

class MalattiaDetailScreen extends StatefulWidget {
  final Malattia malattia;

  const MalattiaDetailScreen({super.key, required this.malattia});

  @override
  _MalattiaDetailScreenState createState() => _MalattiaDetailScreenState();
}

class _MalattiaDetailScreenState extends State<MalattiaDetailScreen> {
  final DatabaseService _dbService = DatabaseService();
  final ReminderService _reminderService = ReminderService();
  final AiService _aiService = AiService();
  final ImagePicker _picker = ImagePicker();
  late Malattia _malattiaCorrente;
  List<MisurazioneFebbre> _misurazioni = [];
  List<SomministrazioneMedicina> _somministrazioni = [];
  List<Medicinale> _medicinali = [];
  Persona? _persona;

  @override
  void initState() {
    super.initState();
    _malattiaCorrente = widget.malattia;
    _loadData();
  }

  Future<void> _loadData() async {
    List<MisurazioneFebbre> misurazioni = await _dbService.getMisurazioniByMalattia(_malattiaCorrente.id!);
    List<SomministrazioneMedicina> somministrazioni = await _dbService.getSomministrazioniByMalattia(_malattiaCorrente.id!);
    List<Medicinale> medicinali = await _dbService.getMedicinali();
    Persona? persona = await _dbService.getPersonaById(_malattiaCorrente.personaId);
    if (!mounted) return;
    setState(() {
      _misurazioni = misurazioni;
      _somministrazioni = somministrazioni;
      _medicinali = medicinali;
      _persona = persona;
    });
  }

  List<NotaDescrizione> _getDescrizioniOrdinate() {
    List<NotaDescrizione> lista = List.from(_malattiaCorrente.descrizioni);
    lista.sort((a, b) => b.data.compareTo(a.data)); // Più recenti prima
    return lista;
  }

  List<NotaTerapia> _getTerapieOrdinate() {
    List<NotaTerapia> lista = List.from(_malattiaCorrente.terapie);
    lista.sort((a, b) => b.data.compareTo(a.data)); // Più recenti prima
    return lista;
  }

  Future<void> _terminaMalattia() async {
    DateTime? selectedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateFormat('dd/MM/yyyy').parse(_malattiaCorrente.dataInizio),
      lastDate: DateTime.now().add(Duration(days: 365)),
      locale: const Locale('it', 'IT'),
    );

    if (selectedDate != null) {
      if (!mounted) return;
      bool? confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Termina malattia'),
          content: Text(
            'Confermi di voler terminare questa malattia in data ${DateFormat('dd/MM/yyyy').format(selectedDate)}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('Annulla'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
              ),
              child: Text('Conferma'),
            ),
          ],
        ),
      );

      if (confirm == true) {
        final updatedMalattia = _malattiaCorrente.copyWith(
          dataFine: DateFormat('dd/MM/yyyy').format(selectedDate),
        );
        await _dbService.updateMalattia(updatedMalattia);
        setState(() {
          _malattiaCorrente = updatedMalattia;
        });
          if (!mounted) return;
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Malattia terminata'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  Future<void> _showAddDescrizioneDialog() async {
    final TextEditingController testoController = TextEditingController();

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Aggiungi Sintomi'),
        content: TextField(
          controller: testoController,
          decoration: const InputDecoration(labelText: 'Descrizione sintomi'),
          maxLines: 3,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (testoController.text.isNotEmpty) {
                widget.malattia.descrizioni.add(NotaDescrizione(
                  testo: testoController.text,
                  data: DateTime.now(),
                ));
                await _dbService.updateMalattia(widget.malattia);
                if (!mounted) return;
                Navigator.pop(context);
                setState(() {});
              }
            },
            child: Text('Salva'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddTerapiaDialog() async {
    final TextEditingController testoController = TextEditingController();
    TherapyAnalysis? currentAnalysis;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text('Aggiungi Terapia'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: testoController,
                  decoration: InputDecoration(
                      labelText: 'Descrizione terapia',
                      hintText: 'es. Tachipirina 500mg ogni 6 ore per 3 giorni',
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.camera_alt, color: Colors.purple),
                        tooltip: 'Scansiona ricetta',
                        onPressed: () async {
                          final XFile? image = await _picker.pickImage(
                            source: ImageSource.camera,
                            imageQuality: 70,
                          );
                          
                          if (image != null) {
                            showDialog(
                              context: context,
                              barrierDismissible: false,
                              builder: (context) => const Center(
                                child: Card(
                                  child: Padding(
                                    padding: EdgeInsets.all(20),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        CircularProgressIndicator(),
                                        SizedBox(height: 16),
                                        Text('Analisi ricetta con IA...'),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );

                            final bytes = await image.readAsBytes();
                            final result = await _aiService.analizzaRicetta(bytes);
                            
                            if (mounted) {
                              Navigator.pop(context); // Chiudi loading
                              setDialogState(() {
                                testoController.text = result;
                              });
                              // Trigger parsing manuale dopo inserimento AI
                              String medicineName = result.trim().split(' ').first;
                              final analysis = await TherapyParser.parseTherapy(result, medicineName: medicineName);
                              setDialogState(() {
                                currentAnalysis = analysis;
                              });
                            }
                          }
                        },
                      ),
                    ),
                    maxLines: 3,
                    autofocus: true,
                    onChanged: (text) async {
                        if (text.isNotEmpty) {
                          // Estrai il nome del medicinale (prima parola)
                          String medicineName = text.trim().split(' ').first;
                          final analysis = await TherapyParser.parseTherapy(text, medicineName: medicineName);
                          if (!mounted) return;
                          setDialogState(() {
                            currentAnalysis = analysis;
                          });
                        } else {
                          setDialogState(() {
                            currentAnalysis = null;
                          });
                        }
                    },
                  ),
                  SizedBox(height: 16),
                  // Mostra anteprima analisi
                  if (currentAnalysis != null && 
                      (currentAnalysis!.parsedInfo.isNotEmpty || 
                       currentAnalysis!.suggestions.isNotEmpty ||
                       currentAnalysis!.warnings.isNotEmpty))
                    Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8F0),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFF8C42).withOpacity(0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '📋 Analisi automatica:',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        const SizedBox(height: 8),
                          if (currentAnalysis!.parsedInfo.isNotEmpty)
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: currentAnalysis!.parsedInfo.map((info) {
                                return Chip(
                                  label: Text(
                                    '${info.key}: ${info.value}${info.unit ?? ''}',
                                    style: TextStyle(fontSize: 11),
                                  ),
                                backgroundColor: const Color(0xFFFF8C42).withOpacity(0.2),
                                  padding: EdgeInsets.zero,
                                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                );
                              }).toList(),
                            ),
                          if (currentAnalysis!.suggestions.isNotEmpty) ...[
                          const SizedBox(height: 8),
                            ...currentAnalysis!.suggestions.map((s) => 
                            Text(s, style: TextStyle(fontSize: 12, color: Colors.green[700]))),
                          ],
                          if (currentAnalysis!.warnings.isNotEmpty) ...[
                          const SizedBox(height: 8),
                            ...currentAnalysis!.warnings.map((w) => 
                            Text(w, style: TextStyle(fontSize: 12, color: Colors.orange[800], fontWeight: FontWeight.w500))),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Annulla'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (testoController.text.isNotEmpty) {
                    // Aggiungi terapia
                    widget.malattia.terapie.add(NotaTerapia(
                      testo: testoController.text,
                      data: DateTime.now(),
                    ));
                    await _dbService.updateMalattia(widget.malattia);
                    
                    // Crea reminder automatici
                    if (currentAnalysis != null && currentAnalysis!.schedules.isNotEmpty) {
                      try {
                        // Estrai nome medicinale dal testo o usa generico
                        String medicineName = 'Medicinale';
                        if (currentAnalysis!.parsedInfo.any((p) => p.key.toLowerCase().contains('farmaco'))) {
                          medicineName = currentAnalysis!.parsedInfo
                              .firstWhere((p) => p.key.toLowerCase().contains('farmaco'))
                              .value.toString();
                        } else {
                          // Prova a estrarre la prima parola (spesso è il nome del farmaco)
                          List<String> words = testoController.text.trim().split(' ');
                          if (words.isNotEmpty) {
                            medicineName = words[0];
                          }
                        }
                        
                        print('📅 Creazione reminder per: $medicineName');
                        print('📅 Schedules trovati: ${currentAnalysis!.schedules.length}');
                        
                        await _reminderService.createRemindersFromTherapy(
                          malattiaId: widget.malattia.id!.toString(),
                          terapiaText: testoController.text,
                          medicineName: medicineName,
                        );
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('✅ Terapia salvata e reminder programmati'),
                                backgroundColor: Colors.green,
                              ),
                            );
                      } catch (e) {
                        print('Errore creazione reminder: $e');
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('⚠️ Terapia salvata ma errore nei reminder'),
                            backgroundColor: Colors.orange,
                          ),
                        );
                      }
                    } else {
                      print('❌ Nessuno schedule trovato nell\'analisi');
                      if (currentAnalysis != null) {
                        print('📋 ParsedInfo: ${currentAnalysis!.parsedInfo.map((p) => '${p.key}=${p.value}').join(', ')}');
                      }
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('✅ Terapia salvata'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                    
                    Navigator.pop(context);
                    setState(() {});
                  }
                },
                child: Text('Salva'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showAddMisurazioneDialog() async {
    DateTime selectedDate = DateTime.now();
    TimeOfDay selectedTime = TimeOfDay.now();
    final TextEditingController valoreController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Aggiungi misurazione febbre'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text('Data'),
                subtitle: Text(DateFormat('dd/MM/yyyy').format(selectedDate)),
                trailing: Icon(Icons.calendar_today),
                onTap: () async {
                  final DateTime? picked = await showDatePicker(
                    context: context,
                    initialDate: selectedDate,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) {
                    setDialogState(() {
                      selectedDate = picked;
                    });
                  }
                },
              ),
              ListTile(
                title: Text('Ora'),
                subtitle: Text('${selectedTime.hour}:${selectedTime.minute.toString().padLeft(2, '0')}'),
                trailing: Icon(Icons.access_time),
                onTap: () async {
                  final TimeOfDay? picked = await showTimePicker(
                    context: context,
                    initialTime: selectedTime,
                  );
                  if (picked != null) {
                    setDialogState(() {
                      selectedTime = picked;
                    });
                  }
                },
              ),
              TextField(
                controller: valoreController,
                decoration: InputDecoration(labelText: 'Temperatura (°C)'),
                keyboardType: TextInputType.numberWithOptions(decimal: true),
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
                if (valoreController.text.isNotEmpty) {
                  String dataOra = '${DateFormat('dd/MM/yyyy').format(selectedDate)} ${selectedTime.hour}:${selectedTime.minute.toString().padLeft(2, '0')}';
                  
                  await _dbService.insertMisurazioneFebbre(MisurazioneFebbre(
                    malattiaId: widget.malattia.id!,
                    ora: dataOra,
                    valore: double.parse(valoreController.text),
                  ));
                  if (!mounted) return;
                  Navigator.pop(context);
                  _loadData();
                }
              },
              child: Text('Salva'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddSomministrazioneDialog() async {
    if (_medicinali.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Aggiungi prima almeno un medicinale!')),
      );
      return;
    }

    if (_persona == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossibile recuperare i dati della persona')),
      );
      return;
    }

    DateTime selectedDate = DateTime.now();
    TimeOfDay selectedTime = TimeOfDay.now();
    Medicinale? selectedMedicinale = _medicinali.first;
    DoseFasciaEta? doseSelezionata;
    
    // Calcola età della persona
    int etaAnni = _calcolaEta(_persona!.dataNascita);

    // Trova la dose appropriata per l'età
    if (selectedMedicinale != null) {
      doseSelezionata = selectedMedicinale.getDosePerEta(etaAnni);
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text('Aggiungi somministrazione'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Info persona
                  Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.person, color: Colors.blue),
                        SizedBox(width: 8),
                        Text(
                          '${_persona!.nome} - $etaAnni anni',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 16),
                  ListTile(
                    title: Text('Data'),
                    subtitle: Text(DateFormat('dd/MM/yyyy').format(selectedDate)),
                    trailing: Icon(Icons.calendar_today),
                    onTap: () async {
                      final DateTime? picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) {
                        setDialogState(() {
                          selectedDate = picked;
                        });
                      }
                    },
                  ),
                  ListTile(
                    title: Text('Ora'),
                    subtitle: Text('${selectedTime.hour}:${selectedTime.minute.toString().padLeft(2, '0')}'),
                    trailing: Icon(Icons.access_time),
                    onTap: () async {
                      final TimeOfDay? picked = await showTimePicker(
                        context: context,
                        initialTime: selectedTime,
                      );
                      if (picked != null) {
                        setDialogState(() {
                          selectedTime = picked;
                        });
                      }
                    },
                  ),
                  DropdownButtonFormField<Medicinale>(
                    value: selectedMedicinale,
                    decoration: InputDecoration(labelText: 'Medicinale'),
                    items: _medicinali.map((m) => DropdownMenuItem(
                      value: m,
                      child: Text(m.nome),
                    )).toList(),
                    onChanged: (value) {
                      setDialogState(() {
                        selectedMedicinale = value;
                        if (value != null) {
                          doseSelezionata = value.getDosePerEta(etaAnni);
                        }
                      });
                    },
                  ),
                  SizedBox(height: 16),
                  // Info dose calcolata
                  if (doseSelezionata != null)
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green.withOpacity(0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.check_circle, color: Colors.green, size: 20),
                              SizedBox(width: 8),
                              Text(
                                'Dose calcolata automaticamente',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green[700],
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 8),
                          Text('Fascia età: ${doseSelezionata!.etaMin}-${doseSelezionata!.etaMax} anni'),
                          Text('Dose: ${doseSelezionata!.dose}'),
                          Text('Frequenza: ogni ${doseSelezionata!.frequenzaOre} ore'),
                        ],
                      ),
                    )
                  else if (selectedMedicinale != null && selectedMedicinale!.fasceDose.isEmpty)
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.warning, color: Colors.orange, size: 20),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Nessuna fascia di età configurata per questo medicinale',
                              style: TextStyle(color: Colors.orange[800]),
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (doseSelezionata == null && selectedMedicinale != null)
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error, color: Colors.red, size: 20),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Nessuna fascia appropriata per età $etaAnni anni',
                              style: TextStyle(color: Colors.red[700]),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Annulla'),
              ),
              ElevatedButton(
                onPressed: doseSelezionata == null
                    ? null
                    : () async {
                        if (selectedMedicinale != null && doseSelezionata != null) {
                          String dataOra = '${DateFormat('dd/MM/yyyy').format(selectedDate)} ${selectedTime.hour}:${selectedTime.minute.toString().padLeft(2, '0')}';
                          
                          await _dbService.insertSomministrazione(SomministrazioneMedicina(
                            malattiaId: widget.malattia.id!,
                            ora: dataOra,
                            medicinaleId: selectedMedicinale!.id!,
                            dose: doseSelezionata!.dose,
                            frequenzaOre: doseSelezionata!.frequenzaOre,
                          ));
                          if (!mounted) return;
                          Navigator.pop(context);
                          _loadData();
                          
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('✅ Somministrazione aggiunta: ${doseSelezionata!.dose} ogni ${doseSelezionata!.frequenzaOre}h'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      },
                child: Text('Salva'),
              ),
            ],
          );
        },
      ),
    );
  }

  int _calcolaEta(String dataNascita) {
    try {
      DateFormat format = DateFormat('dd/MM/yyyy');
      DateTime dataNascitaDT = format.parse(dataNascita);
      DateTime oggi = DateTime.now();
      int eta = oggi.year - dataNascitaDT.year;
      if (oggi.month < dataNascitaDT.month || 
          (oggi.month == dataNascitaDT.month && oggi.day < dataNascitaDT.day)) {
        eta--;
      }
      return eta;
    } catch (e) {
      return 0;
    }
  }

  String _getMedicinaleNome(int id) {
    try {
      return _medicinali.firstWhere((m) => m.id == id).nome;
    } catch (e) {
      return 'Sconosciuto';
    }
  }

  String _getOreProssimaAssunzione(SomministrazioneMedicina somministrazione) {
    try {
      // Usa la frequenza salvata nella somministrazione
      int oreFrequenza = somministrazione.frequenzaOre;
      
      // Calcola le ore dalla somministrazione
      DateTime now = DateTime.now();
      // Parse dell'ora della somministrazione (formato: "dd/MM/yyyy HH:mm")
      try {
        DateFormat format = DateFormat('dd/MM/yyyy HH:mm');
        DateTime dataSomministrazione = format.parse(somministrazione.ora);
        DateTime prossimaSomministrazione = dataSomministrazione.add(Duration(hours: oreFrequenza));
        Duration differenza = prossimaSomministrazione.difference(now);
        
        if (differenza.isNegative) {
          return 'Scaduta';
        } else {
          int ore = differenza.inHours;
          int minuti = differenza.inMinutes % 60;
          return 'Prossima: ${ore}h ${minuti}m';
        }
      } catch (e) {
        return '-';
      }
    } catch (e) {
      return '-';
    }
  }

  // Mappa dei colori per le medicine
  static const List<Color> _coloriMedicine = [
    Color(0xFFE74C3C), // Rosso
    Color(0xFF3498DB), // Blu
    Color(0xFF2ECC71), // Verde
    Color(0xFFF39C12), // Arancione scuro
    Color(0xFF9B59B6), // Viola
    Color(0xFF1ABC9C), // Turchese
    Color(0xFFE67E22), // Arancione
    Color(0xFF34495E), // Grigio scuro
  ];

  Color _getColorMedicina(int medicinaleId, List<int> idMedicineUniche) {
    int index = idMedicineUniche.indexOf(medicinaleId);
    return _coloriMedicine[index % _coloriMedicine.length];
  }

  Widget _buildGraficoFebbre() {
    if (_misurazioni.isEmpty) {
      return SizedBox.shrink();
    }

    // Ordina le misurazioni per data/ora
    List<MisurazioneFebbre> misurazioniOrdinate = List.from(_misurazioni);
    
    // Estrai gli ID unici dei medicinali
    List<int> idMedicineUniche = [];
    for (var somm in _somministrazioni) {
      if (!idMedicineUniche.contains(somm.medicinaleId)) {
        idMedicineUniche.add(somm.medicinaleId);
      }
    }

    // Crea i punti per il grafico
    List<FlSpot> spots = [];
    for (int i = 0; i < misurazioniOrdinate.length; i++) {
      spots.add(FlSpot(i.toDouble(), misurazioniOrdinate[i].valore));
    }

    double minY = misurazioniOrdinate.map((m) => m.valore).reduce((a, b) => a < b ? a : b) - 0.5;
    double maxY = misurazioniOrdinate.map((m) => m.valore).reduce((a, b) => a > b ? a : b) + 0.5;

    // Crea i dati per visualizzare i marker delle somministrazioni
    // FILTRO: mostra solo antipiretici e antibiotici
    Map<int, List<int>> sommPerMedicine = {};
    for (var somm in _somministrazioni) {
      // Verifica la categoria della medicina
      Medicinale? med;
      try {
        med = _medicinali.firstWhere((m) => m.id == somm.medicinaleId);
      } catch (e) {
        continue;
      }
      
      // Mostra solo antipiretici e antibiotici
      if (med.categoria != 'Antipiretico' && med.categoria != 'Antibiotico') {
        continue;
      }
      
      if (!sommPerMedicine.containsKey(somm.medicinaleId)) {
        sommPerMedicine[somm.medicinaleId] = [];
      }
      
      try {
        DateFormat format = DateFormat('dd/MM/yyyy HH:mm');
        DateTime somiDateTime = format.parse(somm.ora);
        
        // Trova l'indice più vicino
        int indexPiuVicino = 0;
        Duration minDiff = Duration(hours: 24);
        
        for (int i = 0; i < misurazioniOrdinate.length; i++) {
          DateTime misDateTime = format.parse(misurazioniOrdinate[i].ora);
          Duration diff = somiDateTime.difference(misDateTime).abs();
          
          if (diff < minDiff) {
            minDiff = diff;
            indexPiuVicino = i;
          }
        }
        
        // Solo aggiungi se abbastanza vicino (entro 3 ore)
        if (minDiff.inHours <= 3) {
          sommPerMedicine[somm.medicinaleId]!.add(indexPiuVicino);
        }
      } catch (e) {
        print('Errore parsing somministrazione: $e');
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Legenda medicine
        if (idMedicineUniche.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              children: idMedicineUniche.map((idMed) {
                String nomeMed = _getMedicinaleNome(idMed);
                Color color = _getColorMedicina(idMed, idMedicineUniche);
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    SizedBox(width: 6),
                    Text(
                      nomeMed,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        // Grafico con overlay dei marker
        Container(
          height: 200,
          padding: EdgeInsets.only(right: 16, top: 8),
          child: LineChart(
            LineChartData(
              gridData: FlGridData(show: true),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 40,
                    getTitlesWidget: (value, meta) {
                      return Text('${value.toStringAsFixed(1)}°', style: TextStyle(fontSize: 10));
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    getTitlesWidget: (value, meta) {
                      int index = value.toInt();
                      if (index >= 0 && index < misurazioniOrdinate.length) {
                        return Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                            misurazioniOrdinate[index].ora.split(' ').last,
                            style: TextStyle(fontSize: 9),
                          ),
                        );
                      }
                      return Text('');
                    },
                  ),
                ),
                rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: true),
              minY: minY,
              maxY: maxY,
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  color: Color(0xFFFF8C42),
                  barWidth: 3,
                  dotData: FlDotData(
                    show: true,
                    getDotPainter: (spot, percent, barData, index) {
                      // Aggiungi un bordo colorato ai punti dove ci sono somministrazioni
                      for (var entry in sommPerMedicine.entries) {
                        int medicinaleId = entry.key;
                        List<int> indices = entry.value;
                        
                        if (indices.contains(index)) {
                          Color color = _getColorMedicina(medicinaleId, idMedicineUniche);
                          return FlDotCirclePainter(
                            radius: 5,
                            color: Colors.white,
                            strokeColor: color,
                            strokeWidth: 3,
                          );
                        }
                      }
                      // Punto normale senza medicine
                      return FlDotCirclePainter(
                        radius: 3.5,
                        color: Color(0xFFFF8C42),
                        strokeColor: Colors.white,
                        strokeWidth: 1,
                      );
                    },
                  ),
                  belowBarData: BarAreaData(
                    show: true,
                    color: Color(0xFFFF8C42).withOpacity(0.1),
                  ),
                ),
              ],
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipItems: (touchedSpots) {
                    return touchedSpots.map((spot) {
                      return LineTooltipItem(
                        '${spot.y.toStringAsFixed(1)}°C',
                        TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      );
                    }).toList();
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.malattia.nome),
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
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                            Text('Informazioni', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                            if (widget.malattia.dataFine == null)
                              ElevatedButton.icon(
                                onPressed: _terminaMalattia,
                                icon: const Icon(Icons.check_circle),
                                label: const Text('Termina'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.white,
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: 8),
                      Text('Data inizio: ${widget.malattia.dataInizio}'),
                      Row(
                        children: [
                            const Text('Data fine: '),
                          Text(
                            widget.malattia.dataFine ?? "In corso",
                              style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: widget.malattia.dataFine == null ? Colors.orange : Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Sintomi', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(
                    icon: Icon(Icons.add_circle, color: Colors.orange),
                    onPressed: () => _showAddDescrizioneDialog(),
                  ),
                ],
              ),
              widget.malattia.descrizioni.isEmpty
                  ? Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: const Text('Nessun sintomo annotato'),
                      ),
                    )
                  : Column(
                      children: _getDescrizioniOrdinate().map((d) => Card(
                        child: ListTile(
                          leading: Icon(Icons.sick, color: Colors.orange),
                          title: Text(d.testo),
                          subtitle: Text(DateFormat('dd/MM/yyyy HH:mm').format(d.data)),
                        ),
                      )).toList(),
                    ),
              SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Terapie', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(
                    icon: Icon(Icons.add_circle, color: Colors.purple),
                    onPressed: () => _showAddTerapiaDialog(),
                  ),
                ],
              ),
              widget.malattia.terapie.isEmpty
                  ? Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: const Text('Nessuna terapia annotata'),
                      ),
                    )
                  : Column(
                      children: _getTerapieOrdinate().map((t) {
                        return FutureBuilder<TherapyAnalysis>(
                          future: TherapyParser.parseTherapy(t.testo),
                          builder: (context, snapshot) {
                            TherapyAnalysis? analysis = snapshot.data;
                            
                            return Card(
                              child: Column(
                                children: [
                                  ListTile(
                                    leading: const Icon(Icons.medical_services, color: Color(0xFF6B3410)),
                                    title: Text(t.testo),
                                    subtitle: Text(DateFormat('dd/MM/yyyy HH:mm').format(t.data)),
                                  ),
                                  // Mostra analisi se disponibile
                                  if (analysis != null && 
                                      (analysis.parsedInfo.isNotEmpty || 
                                       analysis.suggestions.isNotEmpty || 
                                       analysis.warnings.isNotEmpty))
                                    Container(
                                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Divider(),
                                          // Info estratte
                                          if (analysis.parsedInfo.isNotEmpty) ...[
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 8,
                                              children: analysis.parsedInfo.map((info) {
                                                return Chip(
                                                  label: Text(
                                                    '${info.key}: ${info.value}${info.unit ?? ''}',
                                                    style: const TextStyle(fontSize: 12),
                                                  ),
                                                  backgroundColor: Color(0xFFFF8C42).withOpacity(0.2),
                                                );
                                              }).toList(),
                                            ),
                                              const SizedBox(height: 8),
                                          ],
                                          // Suggerimenti
                                          ...analysis.suggestions.map((s) => Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 2),
                                        child: Text(s, style: TextStyle(fontSize: 13, color: Colors.green[700])),
                                      )),
                                      // Warnings
                                      ...analysis.warnings.map((w) => Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 2),
                                        child: Text(w, style: TextStyle(fontSize: 13, color: Colors.orange[800], fontWeight: FontWeight.w500)),
                                      )),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        );
                          },
                        );
                      }).toList(),
                    ),
              const SizedBox(height: 20),
              if (_misurazioni.isNotEmpty) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Andamento Febbre', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        _buildGraficoFebbre(),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Misurazioni Febbre', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(
                    icon: Icon(Icons.add_circle, color:  Color(0xFFFF8C42)),
                    onPressed: _showAddMisurazioneDialog,
                  ),
                ],
              ),
              _misurazioni.isEmpty
                  ? Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: const Text('Nessuna misurazione inserita'),
                      ),
                    )
                  : Column(
                      children: _misurazioni.map((m) => Card(
                        child: ListTile(
                          leading: Icon(Icons.thermostat, color: m.valore > 37.5 ? Colors.red : Colors.green),
                          title: Text('${m.valore}°C', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                          subtitle: Text(m.ora),
                        ),
                      )).toList(),
                    ),
              SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Somministrazioni', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(
                    icon: Icon(Icons.add_circle, color:  Color(0xFF6B3410)),
                    onPressed: _showAddSomministrazioneDialog,
                  ),
                ],
              ),
              _somministrazioni.isEmpty
                  ? Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: const Text('Nessuna somministrazione inserita'),
                      ),
                    )
                  : Column(
                      children: _somministrazioni.map((s) => Card(
                        child: ListTile(
                          leading: Icon(Icons.medication, color:  Color(0xFF6B3410)),
                          title: Text(_getMedicinaleNome(s.medicinaleId)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.ora),
                              SizedBox(height: 4),
                              Text('Dose: ${s.dose}', style: TextStyle(fontWeight: FontWeight.w500)),
                              Text('Frequenza: ogni ${s.frequenzaOre} ore', style: TextStyle(fontSize: 12)),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.timer, size: 14, color: Colors.grey),
                                  const SizedBox(width: 4),
                                  Text(
                                    _getOreProssimaAssunzione(s),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: _getOreProssimaAssunzione(s) == 'Scaduta' 
                                        ? Colors.red 
                                        : Colors.green,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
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
