import 'package:flutter/material.dart';
import '../models/malattia.dart';
import '../models/persona.dart';
import '../models/medicinale.dart';
import '../services/database_service.dart';
import 'package:intl/intl.dart';
import 'malattia_detail_screen.dart';
import 'package:fl_chart/fl_chart.dart';

class MalattiaScreen extends StatefulWidget {
  @override
  _MalattiaScreenState createState() => _MalattiaScreenState();
}

class _MalattiaScreenState extends State<MalattiaScreen> {
  final DatabaseService _dbService = DatabaseService();
  List<Malattia> _malattie = [];
  List<Persona> _persone = [];
  List<Medicinale> _medicinali = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    List<Malattia> malattie = await _dbService.getMalattie();
    List<Persona> persone = await _dbService.getPersone();
    List<Medicinale> medicinali = await _dbService.getMedicinali();
    setState(() {
      _malattie = malattie;
      _persone = persone;
      _medicinali = medicinali;
    });
  }

  Future<void> _showAddMalattiaDialog() async {
    if (_persone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Aggiungi prima almeno una persona!')),
      );
      return;
    }

    final TextEditingController nomeController = TextEditingController();
    final TextEditingController dataInizioController = TextEditingController();
    final TextEditingController dataFineController = TextEditingController();
    
    Persona? selectedPersona = _persone.first;
    DateTime dataInizio = DateTime.now();
    dataInizioController.text = DateFormat('dd/MM/yyyy').format(dataInizio);

    List<Map<String, dynamic>> misurazioni = [];
    List<Map<String, dynamic>> somministrazioni = [];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Aggiungi malattia'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<Persona>(
                  value: selectedPersona,
                  decoration: InputDecoration(labelText: 'Persona'),
                  items: _persone.map((p) => DropdownMenuItem(
                    value: p,
                    child: Text(p.nome),
                  )).toList(),
                  onChanged: (value) {
                    selectedPersona = value;
                  },
                ),
                TextField(
                  controller: nomeController,
                  decoration: InputDecoration(labelText: 'Nome malattia'),
                ),
                TextField(
                  controller: dataInizioController,
                  decoration: InputDecoration(labelText: 'Data inizio'),
                  readOnly: true,
                  onTap: () async {
                    final DateTime? picked = await showDatePicker(
                      context: context,
                      initialDate: dataInizio,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      dataInizio = picked;
                      dataInizioController.text = DateFormat('dd/MM/yyyy').format(picked);
                    }
                  },
                ),
                TextField(
                  controller: dataFineController,
                  decoration: InputDecoration(labelText: 'Data fine (opzionale)'),
                  readOnly: true,
                  onTap: () async {
                    final DateTime? picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      dataFineController.text = DateFormat('dd/MM/yyyy').format(picked);
                    }
                  },
                ),
                SizedBox(height: 20),
                Text('Misurazioni febbre', style: TextStyle(fontWeight: FontWeight.bold)),
                ...misurazioni.map((m) => Text('${m['ora']} - ${m['valore']}°C')).toList(),
                ElevatedButton(
                  onPressed: () async {
                    final TimeOfDay? time = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.now(),
                    );
                    if (time != null) {
                      final TextEditingController valoreController = TextEditingController();
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text('Valore febbre'),
                          content: TextField(
                            controller: valoreController,
                            decoration: InputDecoration(labelText: 'Temperatura (°C)'),
                            keyboardType: TextInputType.number,
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: Text('Annulla'),
                            ),
                            ElevatedButton(
                              onPressed: () {
                                if (valoreController.text.isNotEmpty) {
                                  setDialogState(() {
                                    misurazioni.add({
                                      'ora': '${time.hour}:${time.minute.toString().padLeft(2, '0')}',
                                      'valore': double.parse(valoreController.text),
                                    });
                                  });
                                  Navigator.pop(ctx);
                                }
                              },
                              child: Text('OK'),
                            ),
                          ],
                        ),
                      );
                    }
                  },
                  child: Text('Aggiungi misurazione'),
                ),
                SizedBox(height: 20),
                Text('Somministrazioni medicine', style: TextStyle(fontWeight: FontWeight.bold)),
                ...somministrazioni.map((s) => Text('${s['ora']} - ${s['medicinale']}')).toList(),
                ElevatedButton(
                  onPressed: () async {
                    if (_medicinali.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Aggiungi prima almeno un medicinale!')),
                      );
                      return;
                    }
                    final TimeOfDay? time = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.now(),
                    );
                    if (time != null) {
                      Medicinale? selectedMed = _medicinali.first;
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text('Seleziona medicinale'),
                          content: DropdownButton<Medicinale>(
                            value: selectedMed,
                            items: _medicinali.map((m) => DropdownMenuItem(
                              value: m,
                              child: Text(m.nome),
                            )).toList(),
                            onChanged: (value) {
                              selectedMed = value;
                            },
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: Text('Annulla'),
                            ),
                            ElevatedButton(
                              onPressed: () {
                                setDialogState(() {
                                  somministrazioni.add({
                                    'ora': '${time.hour}:${time.minute.toString().padLeft(2, '0')}',
                                    'medicinale': selectedMed!.nome,
                                    'medicinaleId': selectedMed!.id,
                                  });
                                });
                                Navigator.pop(ctx);
                              },
                              child: Text('OK'),
                            ),
                          ],
                        ),
                      );
                    }
                  },
                  child: Text('Aggiungi somministrazione'),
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
                if (nomeController.text.isNotEmpty && selectedPersona != null) {
                  int malattiaId = await _dbService.insertMalattia(Malattia(
                    nome: nomeController.text,
                    dataInizio: dataInizioController.text,
                    dataFine: dataFineController.text.isEmpty ? null : dataFineController.text,
                    personaId: selectedPersona!.id!,
                  ));

                  for (var m in misurazioni) {
                    await _dbService.insertMisurazioneFebbre(MisurazioneFebbre(
                      malattiaId: malattiaId,
                      ora: m['ora'],
                      valore: m['valore'],
                    ));
                  }

                  for (var s in somministrazioni) {
                    await _dbService.insertSomministrazione(SomministrazioneMedicina(
                      malattiaId: malattiaId,
                      ora: s['ora'],
                      medicinaleId: s['medicinaleId'],
                    ));
                  }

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

  String _getOreProssimaAssunzione(SomministrazioneMedicina somministrazione) {
    try {
      Medicinale medicinale = _medicinali.firstWhere((m) => m.id == somministrazione.medicinaleId);
      // Estrae le ore dalla frequenza (es. "Ogni 6 ore" -> 6)
      RegExp regex = RegExp(r'\d+');
      Match? match = regex.firstMatch(medicinale.frequenza);
      if (match != null) {
        int oreFrequenza = int.parse(match.group(0)!);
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
            return '${ore}h ${minuti}m';
          }
        } catch (e) {
          return '-';
        }
      }
      return '-';
    } catch (e) {
      return '-';
    }
  }

  String _getMedicinaleNome(int id) {
    try {
      return _medicinali.firstWhere((m) => m.id == id).nome;
    } catch (e) {
      return 'Sconosciuto';
    }
  }

  String _getPersonaNome(int id) {
    try {
      return _persone.firstWhere((p) => p.id == id).nome;
    } catch (e) {
      return 'Sconosciuto';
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
          Icon(Icons.thermostat, size: 18, color: Colors.orange),
          SizedBox(width: 4),
          Text('${ultimaMisurazione.valore}°C', style: TextStyle(fontWeight: FontWeight.bold)),
        ],
      );
    }
    
    MisurazioneFebbre penultimaMisurazione = malattia.misurazioni[malattia.misurazioni.length - 2];
    bool aumentata = ultimaMisurazione.valore > penultimaMisurazione.valore;
    
    return Row(
      children: [
        Icon(Icons.thermostat, size: 18, color: Colors.orange),
        SizedBox(width: 4),
        Text('${ultimaMisurazione.valore}°C', style: TextStyle(fontWeight: FontWeight.bold)),
        SizedBox(width: 4),
        Icon(
          aumentata ? Icons.arrow_upward : Icons.arrow_downward,
          size: 18,
          color: aumentata ? Colors.red : Colors.green,
        ),
      ],
    );
  }

  Widget _buildUltimoMedicinale(Malattia malattia) {
    if (malattia.somministrazioni.isEmpty) {
      return SizedBox.shrink();
    }
    
    SomministrazioneMedicina ultimaSomministrazione = malattia.somministrazioni.last;
    String nomeMediacinale = _getMedicinaleNome(ultimaSomministrazione.medicinaleId);
    String oreRimanenti = _getOreProssimaAssunzione(ultimaSomministrazione);
    
    return Row(
      children: [
        Icon(Icons.medication, size: 18, color:  Color(0xFF6B3410)),
        SizedBox(width: 4),
        Expanded(
          child: Text(
            '$nomeMediacinale - Prossima: $oreRimanenti',
            style: TextStyle(fontSize: 12),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildMiniGraficoFebbre(Malattia malattia) {
    if (malattia.misurazioni.isEmpty) {
      return SizedBox.shrink();
    }

    List<FlSpot> spots = [];
    List<MisurazioneFebbre> misurazioni = malattia.misurazioni.take(10).toList();
    
    for (int i = 0; i < misurazioni.length; i++) {
      spots.add(FlSpot(i.toDouble(), misurazioni[i].valore));
    }

    double minY = misurazioni.map((m) => m.valore).reduce((a, b) => a < b ? a : b) - 0.3;
    double maxY = misurazioni.map((m) => m.valore).reduce((a, b) => a > b ? a : b) + 0.3;

    return Container(
      height: 40,
      margin: EdgeInsets.only(top: 4),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(show: false),
          titlesData: FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          minY: minY,
          maxY: maxY,
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: Color(0xFFFF8C42),
              barWidth: 2,
              dotData: FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: Color(0xFFFF8C42).withOpacity(0.1),
              ),
            ),
          ],
          lineTouchData: LineTouchData(enabled: false),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _malattie.isEmpty
          ? Center(child: Text('Nessuna malattia inserita'))
          : ListView.builder(
              itemCount: _malattie.length,
              itemBuilder: (context, index) {
                final malattia = _malattie[index];
                String nomePersona = _getPersonaNome(malattia.personaId);
                return Card(
                  margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text(nomePersona.isNotEmpty ? nomePersona[0].toUpperCase() : '?'),
                      backgroundColor: Color(0xFFFF8C42),
                    ),
                    title: Row(
                      children: [
                        Expanded(child: Text(malattia.nome, style: TextStyle(fontWeight: FontWeight.bold))),
                        Text(nomePersona, style: TextStyle(fontSize: 14, color: Colors.grey[900])),
                      ],
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Inizio: ${malattia.dataInizio}'),
                        Text('Fine: ${malattia.dataFine ?? "In corso"}'),
                        SizedBox(height: 8),
                        _buildTendenzaFebbre(malattia),
                        _buildMiniGraficoFebbre(malattia),
                        SizedBox(height: 4),
                        _buildUltimoMedicinale(malattia),
                      ],
                    ),
                    trailing: Icon(Icons.arrow_forward_ios),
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
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddMalattiaDialog,
        child: Icon(Icons.add),
        backgroundColor: Color(0xFFFF8C42),
      ),
    );
  }
}
