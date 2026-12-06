import '../../core/utils/app_dates.dart';
import 'misurazione_crescita.dart';
import 'attivita_sportiva.dart';

class Persona {
  final int? id;
  final String nome;
  final DateTime dataNascita;
  final String? sesso; // 'M' or 'F'
  final String? allergie;
  final String? intolleranze;
  final String? ultimaAnalisiAi;
  final List<MisurazioneCrescita> misurazioniCrescita;
  final List<AttivitaSportiva> attivitaSportive;
  final String? preferenzaAllenamento;
  final String? durataAllenamento;

  Persona({
    this.id,
    required this.nome,
    required this.dataNascita,
    this.sesso,
    this.allergie,
    this.intolleranze,
    this.ultimaAnalisiAi,
    this.misurazioniCrescita = const [],
    this.attivitaSportive = const [],
    this.preferenzaAllenamento,
    this.durataAllenamento,
  });

  int get etaAnni => AppDates.ageYears(dataNascita);
  int get etaMesi => AppDates.ageMonths(dataNascita);
  String get etaLabel => AppDates.ageLabel(dataNascita);
  bool get isMinore => etaAnni < 18;
  String get iniziale => nome.isEmpty ? '?' : nome.trim()[0].toUpperCase();

  /// Misurazioni di crescita ordinate cronologicamente.
  List<MisurazioneCrescita> get misurazioniOrdinate =>
      [...misurazioniCrescita]..sort((a, b) => a.data.compareTo(b.data));

  MisurazioneCrescita? get ultimaMisurazione =>
      misurazioniCrescita.isEmpty ? null : misurazioniOrdinate.last;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nome': nome,
      'dataNascita': AppDates.toStorageDate(dataNascita),
      'sesso': sesso,
      'allergie': allergie,
      'intolleranze': intolleranze,
      'ultimaAnalisiAi': ultimaAnalisiAi,
      'misurazioniCrescita': misurazioniCrescita.map((m) => m.toMap()).toList(),
      'attivitaSportive': attivitaSportive.map((a) => a.toMap()).toList(),
      'preferenzaAllenamento': preferenzaAllenamento,
      'durataAllenamento': durataAllenamento,
    };
  }

  factory Persona.fromMap(Map<String, dynamic> map) {
    List<MisurazioneCrescita> misurazioni = [];
    if (map['misurazioniCrescita'] != null) {
      misurazioni = (map['misurazioniCrescita'] as List)
          .map((m) => MisurazioneCrescita.fromMap(m))
          .toList();
    }
    
    List<AttivitaSportiva> attivita = [];
    if (map['attivitaSportive'] != null) {
      attivita = (map['attivitaSportive'] as List).map((a) => AttivitaSportiva.fromMap(a as Map<String, dynamic>)).toList();
    } else if (map['sportPraticati'] != null) {
      attivita.add(AttivitaSportiva(
        sport: map['sportPraticati'] ?? '',
        kmOreSettimanali: map['kmOreSettimanali'] ?? '',
        obiettivi: map['obiettiviSportivi'] ?? '',
      ));
    }
    
    return Persona(
      id: map['id'],
      nome: map['nome'] ?? '',
      dataNascita: AppDates.parse(map['dataNascita']),
      sesso: map['sesso'],
      allergie: map['allergie'],
      intolleranze: map['intolleranze'],
      ultimaAnalisiAi: map['ultimaAnalisiAi'],
      misurazioniCrescita: misurazioni,
      attivitaSportive: attivita,
      preferenzaAllenamento: map['preferenzaAllenamento'],
      durataAllenamento: map['durataAllenamento'],
    );
  }

  Persona copyWith({
    int? id,
    String? nome,
    DateTime? dataNascita,
    String? sesso,
    String? allergie,
    String? intolleranze,
    String? ultimaAnalisiAi,
    List<MisurazioneCrescita>? misurazioniCrescita,
    List<AttivitaSportiva>? attivitaSportive,
    String? preferenzaAllenamento,
    String? durataAllenamento,
  }) {
    return Persona(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      dataNascita: dataNascita ?? this.dataNascita,
      sesso: sesso ?? this.sesso,
      allergie: allergie ?? this.allergie,
      intolleranze: intolleranze ?? this.intolleranze,
      ultimaAnalisiAi: ultimaAnalisiAi ?? this.ultimaAnalisiAi,
      misurazioniCrescita: misurazioniCrescita ?? this.misurazioniCrescita,
      attivitaSportive: attivitaSportive ?? this.attivitaSportive,
      preferenzaAllenamento: preferenzaAllenamento ?? this.preferenzaAllenamento,
      durataAllenamento: durataAllenamento ?? this.durataAllenamento,
    );
  }
}
