class Persona {
  final int? id;
  final String nome;
  final String dataNascita;

  Persona({
    this.id,
    required this.nome,
    required this.dataNascita,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nome': nome,
      'dataNascita': dataNascita,
    };
  }

  factory Persona.fromMap(Map<String, dynamic> map) {
    return Persona(
      id: map['id'],
      nome: map['nome'],
      dataNascita: map['dataNascita'],
    );
  }
}
