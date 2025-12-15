import 'package:flutter/material.dart';
import '../models/malattia.dart';
import '../models/medicinale.dart';
import '../services/database_service.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

class MalattiaDetailScreen extends StatefulWidget {
  final Malattia malattia;

  MalattiaDetailScreen({required this.malattia});

  @override
  _MalattiaDetailScreenState createState() => _MalattiaDetailScreenState();
}

class _MalattiaDetailScreenState extends State<MalattiaDetailScreen> {
  final DatabaseService _dbService = DatabaseService();
  List<MisurazioneFebbre> _misurazioni = [];
  List<SomministrazioneMedicina> _somministrazioni = [];
  List<Medicinale> _medicinali = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    List<MisurazioneFebbre> misurazioni = await _dbService.getMisurazioniByMalattia(widget.malattia.id!);
    List<SomministrazioneMedicina> somministrazioni = await _dbService.getSomministrazioniByMalattia(widget.malattia.id!);
    List<Medicinale> medicinali = await _dbService.getMedicinali();
    
    setState(() {
      _misurazioni = misurazioni;
      _somministrazioni = somministrazioni;
      _medicinali = medicinali;
    });
  }

  List<NotaDescrizione> _getDescrizioniOrdinate() {
    List<NotaDescrizione> lista = List.from(widget.malattia.descrizioni);
    lista.sort((a, b) => b.data.compareTo(a.data)); // Più recenti prima
    return lista;
  }

  List<NotaTerapia> _getTerapieOrdinate() {
    List<NotaTerapia> lista = List.from(widget.malattia.terapie);
    lista.sort((a, b) => b.data.compareTo(a.data)); // Più recenti prima
    return lista;
  }

  Future<void> _showAddDescrizioneDialog() async {
    final TextEditingController testoController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Aggiungi Sintomi'),
        content: TextField(
          controller: testoController,
          decoration: InputDecoration(labelText: 'Descrizione sintomi'),
          maxLines: 3,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (testoController.text.isNotEmpty) {
                widget.malattia.descrizioni.add(NotaDescrizione(
                  testo: testoController.text,
                  data: DateTime.now(),
                ));
                await _dbService.updateMalattia(widget.malattia);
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

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Aggiungi Terapia'),
        content: TextField(
          controller: testoController,
          decoration: InputDecoration(labelText: 'Descrizione terapia'),
          maxLines: 3,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Annulla'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (testoController.text.isNotEmpty) {
                widget.malattia.terapie.add(NotaTerapia(
                  testo: testoController.text,
                  data: DateTime.now(),
                ));
                await _dbService.updateMalattia(widget.malattia);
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
                  String dataOra = DateFormat('dd/MM/yyyy').format(selectedDate) + 
                    ' ${selectedTime.hour}:${selectedTime.minute.toString().padLeft(2, '0')}';
                  
                  await _dbService.insertMisurazioneFebbre(MisurazioneFebbre(
                    malattiaId: widget.malattia.id!,
                    ora: dataOra,
                    valore: double.parse(valoreController.text),
                  ));
                  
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

    DateTime selectedDate = DateTime.now();
    TimeOfDay selectedTime = TimeOfDay.now();
    Medicinale? selectedMedicinale = _medicinali.first;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Aggiungi somministrazione'),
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
                  });
                },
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
                if (selectedMedicinale != null) {
                  String dataOra = DateFormat('dd/MM/yyyy').format(selectedDate) + 
                    ' ${selectedTime.hour}:${selectedTime.minute.toString().padLeft(2, '0')}';
                  
                  await _dbService.insertSomministrazione(SomministrazioneMedicina(
                    malattiaId: widget.malattia.id!,
                    ora: dataOra,
                    medicinaleId: selectedMedicinale!.id!,
                  ));
                  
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

  String _getMedicinaleNome(int id) {
    try {
      return _medicinali.firstWhere((m) => m.id == id).nome;
    } catch (e) {
      return 'Sconosciuto';
    }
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
            return 'Prossima: ${ore}h ${minuti}m';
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

  Widget _buildGraficoFebbre() {
    if (_misurazioni.isEmpty) {
      return SizedBox.shrink();
    }

    // Ordina le misurazioni per data/ora
    List<MisurazioneFebbre> misurazioniOrdinate = List.from(_misurazioni);
    
    // Crea i punti per il grafico
    List<FlSpot> spots = [];
    for (int i = 0; i < misurazioniOrdinate.length; i++) {
      spots.add(FlSpot(i.toDouble(), misurazioniOrdinate[i].valore));
    }

    double minY = misurazioniOrdinate.map((m) => m.valore).reduce((a, b) => a < b ? a : b) - 0.5;
    double maxY = misurazioniOrdinate.map((m) => m.valore).reduce((a, b) => a > b ? a : b) + 0.5;

    return Container(
      height: 200,
      padding: EdgeInsets.only(right: 16, top: 16),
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
              color:  Color(0xFFFF8C42),
              barWidth: 3,
              dotData: FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color:  Color(0xFFFF8C42).withOpacity(0.1),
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
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Informazioni', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      SizedBox(height: 8),
                      Text('Data inizio: ${widget.malattia.dataInizio}'),
                      Text('Data fine: ${widget.malattia.dataFine ?? "In corso"}'),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 20),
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
                        padding: EdgeInsets.all(16),
                        child: Text('Nessun sintomo annotato'),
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
                  Text('Terapie', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(
                    icon: Icon(Icons.add_circle, color: Colors.purple),
                    onPressed: () => _showAddTerapiaDialog(),
                  ),
                ],
              ),
              widget.malattia.terapie.isEmpty
                  ? Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Nessuna terapia annotata'),
                      ),
                    )
                  : Column(
                      children: _getTerapieOrdinate().map((t) => Card(
                        child: ListTile(
                          leading: Icon(Icons.medical_services, color: Colors.purple),
                          title: Text(t.testo),
                          subtitle: Text(DateFormat('dd/MM/yyyy HH:mm').format(t.data)),
                        ),
                      )).toList(),
                    ),
              SizedBox(height: 20),
              if (_misurazioni.isNotEmpty) ...[
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Andamento Febbre', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        SizedBox(height: 8),
                        _buildGraficoFebbre(),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 20),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Misurazioni Febbre', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(
                    icon: Icon(Icons.add_circle, color:  Color(0xFFFF8C42)),
                    onPressed: _showAddMisurazioneDialog,
                  ),
                ],
              ),
              _misurazioni.isEmpty
                  ? Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Nessuna misurazione inserita'),
                      ),
                    )
                  : Column(
                      children: _misurazioni.map((m) => Card(
                        child: ListTile(
                          leading: Icon(Icons.thermostat, color: m.valore > 37.5 ? Colors.red : Colors.green),
                          title: Text('${m.valore}°C', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                          subtitle: Text(m.ora),
                        ),
                      )).toList(),
                    ),
              SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Somministrazioni', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(
                    icon: Icon(Icons.add_circle, color:  Color(0xFF6B3410)),
                    onPressed: _showAddSomministrazioneDialog,
                  ),
                ],
              ),
              _somministrazioni.isEmpty
                  ? Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Nessuna somministrazione inserita'),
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
                              Row(
                                children: [
                                  Icon(Icons.timer, size: 14, color: Colors.grey),
                                  SizedBox(width: 4),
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
