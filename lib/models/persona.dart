import 'misurazione_crescita.dart';

class Persona {
  final int? id;
  final String nome;
  final String dataNascita;
  final String? sesso; // 'M' or 'F'
  final String? allergie;
  final String? intolleranze;
  final String? ultimaAnalisiAi;
  final List<MisurazioneCrescita> misurazioniCrescita;

  Persona({
    this.id,
    required this.nome,
    required this.dataNascita,
    this.sesso,
    this.allergie,
    this.intolleranze,
    this.ultimaAnalisiAi,
    this.misurazioniCrescita = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nome': nome,
      'dataNascita': dataNascita,
      'sesso': sesso,
      'allergie': allergie,
      'intolleranze': intolleranze,
      'ultimaAnalisiAi': ultimaAnalisiAi,
      'misurazioniCrescita': misurazioniCrescita.map((m) => m.toMap()).toList(),
    };
  }

  factory Persona.fromMap(Map<String, dynamic> map) {
    List<MisurazioneCrescita> misurazioni = [];
    if (map['misurazioniCrescita'] != null) {
      misurazioni = (map['misurazioniCrescita'] as List)
          .map((m) => MisurazioneCrescita.fromMap(m))
          .toList();
    }
    
    return Persona(
      id: map['id'],
      nome: map['nome'],
      dataNascita: map['dataNascita'],
      sesso: map['sesso'],
      allergie: map['allergie'],
      intolleranze: map['intolleranze'],
      ultimaAnalisiAi: map['ultimaAnalisiAi'],
      misurazioniCrescita: misurazioni,
    );
  }

  Persona copyWith({
    int? id,
    String? nome,
    String? dataNascita,
    String? sesso,
    String? allergie,
    String? intolleranze,
    String? ultimaAnalisiAi,
    List<MisurazioneCrescita>? misurazioniCrescita,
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
    );
  }
}
