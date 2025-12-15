class Medicinale {
  final int? id;
  final String nome;
  final String descrizione;
  final String frequenza;

  Medicinale({
    this.id,
    required this.nome,
    required this.descrizione,
    required this.frequenza,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nome': nome,
      'descrizione': descrizione,
      'frequenza': frequenza,
    };
  }

  factory Medicinale.fromMap(Map<String, dynamic> map) {
    return Medicinale(
      id: map['id'],
      nome: map['nome'],
      descrizione: map['descrizione'],
      frequenza: map['frequenza'],
    );
  }
}
