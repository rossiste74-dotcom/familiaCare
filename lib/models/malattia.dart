class Malattia {
  final int? id;
  final String nome;
  final String dataInizio;
  final String? dataFine;
  final int personaId;
  final List<MisurazioneFebbre> misurazioni;
  final List<SomministrazioneMedicina> somministrazioni;

  Malattia({
    this.id,
    required this.nome,
    required this.dataInizio,
    this.dataFine,
    required this.personaId,
    List<MisurazioneFebbre>? misurazioni,
    List<SomministrazioneMedicina>? somministrazioni,
  }) : misurazioni = misurazioni ?? [],
       somministrazioni = somministrazioni ?? [];

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nome': nome,
      'dataInizio': dataInizio,
      'dataFine': dataFine,
      'personaId': personaId,
      'misurazioni': misurazioni.map((m) => m.toMap()).toList(),
      'somministrazioni': somministrazioni.map((s) => s.toMap()).toList(),
    };
  }

  factory Malattia.fromMap(Map<String, dynamic> map) {
    return Malattia(
      id: map['id'],
      nome: map['nome'],
      dataInizio: map['dataInizio'],
      dataFine: map['dataFine'],
      personaId: map['personaId'],
      misurazioni: map['misurazioni'] != null
          ? (map['misurazioni'] as List).map((m) => MisurazioneFebbre.fromMap(m)).toList()
          : [],
      somministrazioni: map['somministrazioni'] != null
          ? (map['somministrazioni'] as List).map((s) => SomministrazioneMedicina.fromMap(s)).toList()
          : [],
    );
  }
}

class MisurazioneFebbre {
  final int? id;
  final int malattiaId;
  final String ora;
  final double valore;

  MisurazioneFebbre({
    this.id,
    required this.malattiaId,
    required this.ora,
    required this.valore,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'malattiaId': malattiaId,
      'ora': ora,
      'valore': valore,
    };
  }

  factory MisurazioneFebbre.fromMap(Map<String, dynamic> map) {
    return MisurazioneFebbre(
      id: map['id'],
      malattiaId: map['malattiaId'],
      ora: map['ora'],
      valore: map['valore'],
    );
  }
}

class SomministrazioneMedicina {
  final int? id;
  final int malattiaId;
  final String ora;
  final int medicinaleId;

  SomministrazioneMedicina({
    this.id,
    required this.malattiaId,
    required this.ora,
    required this.medicinaleId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'malattiaId': malattiaId,
      'ora': ora,
      'medicinaleId': medicinaleId,
    };
  }

  factory SomministrazioneMedicina.fromMap(Map<String, dynamic> map) {
    return SomministrazioneMedicina(
      id: map['id'],
      malattiaId: map['malattiaId'],
      ora: map['ora'],
      medicinaleId: map['medicinaleId'],
    );
  }
}
