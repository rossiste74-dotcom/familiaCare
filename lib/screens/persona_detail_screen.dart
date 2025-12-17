// ignore_for_file: library_private_types_in_public_api
import 'package:flutter/material.dart';
import '../models/persona.dart';
import '../models/malattia.dart';
import '../services/database_service.dart';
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

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    List<Malattia> tutteMalattie = await _dbService.getMalattie();
    setState(() {
      _malattie = tutteMalattie.where((m) => m.personaId == widget.persona.id).toList();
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
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 40,
                            backgroundColor:  Color(0xFFFF8C42),
                            child: Text(
                              widget.persona.nome[0].toUpperCase(),
                              style: TextStyle(fontSize: 32, color: Colors.white),
                            ),
                          ),
                          SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.persona.nome,
                                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                                ),
                                SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(Icons.cake, size: 16, color: Colors.grey),
                                    SizedBox(width: 4),
                                    Text(widget.persona.dataNascita),
                                  ],
                                ),
                                SizedBox(height: 2),
                                Row(
                                  children: [
                                    Icon(Icons.timeline, size: 16, color: Colors.grey),
                                    SizedBox(width: 4),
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
              SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Storico Malattie', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color:  Color(0xFFFF8C42).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_malattie.length} malattie',
                      style: TextStyle(color:  Color(0xFFFF8C42), fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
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
                        margin: EdgeInsets.only(bottom: 8),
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
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Inizio: ${malattia.dataInizio}'),
                              if (malattia.dataFine != null)
                                Text('Fine: ${malattia.dataFine}')
                              else
                                Text('In corso', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                              SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(Icons.thermostat, size: 14, color:  Color(0xFFFF8C42)),
                                  SizedBox(width: 4),
                                  Text('${malattia.misurazioni.length}', style: TextStyle(fontSize: 11)),
                                  SizedBox(width: 12),
                                  Icon(Icons.medication, size: 14, color:  Color(0xFF6B3410)),
                                  SizedBox(width: 4),
                                  Text('${malattia.somministrazioni.length}', style: TextStyle(fontSize: 11)),
                                  SizedBox(width: 12),
                                  _buildTendenzaFebbre(malattia),
                                ],
                              ),
                            ],
                          ),
                          trailing: Icon(Icons.arrow_forward_ios, size: 16),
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
