import 'misurazione_crescita.dart';

class Persona {
  final int? id;
  final String nome;
  final String dataNascita;
  final List<MisurazioneCrescita> misurazioniCrescita;

  Persona({
    this.id,
    required this.nome,
    required this.dataNascita,
    this.misurazioniCrescita = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nome': nome,
      'dataNascita': dataNascita,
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
      misurazioniCrescita: misurazioni,
    );
  }
}
