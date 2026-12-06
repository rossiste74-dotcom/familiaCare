import '../../core/utils/app_dates.dart';

class NotaDescrizione {
  final String testo;
  final DateTime data;

  NotaDescrizione({required this.testo, required this.data});

  Map<String, dynamic> toMap() {
    return {
      'testo': testo,
      'data': data.toIso8601String(),
    };
  }

  factory NotaDescrizione.fromMap(Map<String, dynamic> map) {
    return NotaDescrizione(
      testo: map['testo'],
      data: DateTime.parse(map['data']),
    );
  }
}

class NotaTerapia {
  final String testo;
  final DateTime data;

  NotaTerapia({required this.testo, required this.data});

  Map<String, dynamic> toMap() {
    return {
      'testo': testo,
      'data': data.toIso8601String(),
    };
  }

  factory NotaTerapia.fromMap(Map<String, dynamic> map) {
    return NotaTerapia(
      testo: map['testo'],
      data: DateTime.parse(map['data']),
    );
  }
}

class Malattia {
  final int? id;
  final String nome;
  final DateTime dataInizio;
  final DateTime? dataFine;
  final int personaId;
  final List<NotaDescrizione> descrizioni;
  final List<NotaTerapia> terapie;
  final List<MisurazioneFebbre> misurazioni;
  final List<SomministrazioneMedicina> somministrazioni;

  Malattia({
    this.id,
    required this.nome,
    required this.dataInizio,
    this.dataFine,
    required this.personaId,
    List<NotaDescrizione>? descrizioni,
    List<NotaTerapia>? terapie,
    List<MisurazioneFebbre>? misurazioni,
    List<SomministrazioneMedicina>? somministrazioni,
  }) : descrizioni = descrizioni ?? [],
       terapie = terapie ?? [],
       misurazioni = misurazioni ?? [],
       somministrazioni = somministrazioni ?? [];

  /// Vero se la malattia non è ancora terminata.
  bool get inCorso => dataFine == null;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nome': nome,
      'dataInizio': AppDates.toStorageDate(dataInizio),
      'dataFine': dataFine == null ? null : AppDates.toStorageDate(dataFine!),
      'personaId': personaId,
      'descrizioni': descrizioni.map((d) => d.toMap()).toList(),
      'terapie': terapie.map((t) => t.toMap()).toList(),
      'misurazioni': misurazioni.map((m) => m.toMap()).toList(),
      'somministrazioni': somministrazioni.map((s) => s.toMap()).toList(),
    };
  }

  factory Malattia.fromMap(Map<String, dynamic> map) {
    return Malattia(
      id: map['id'],
      nome: map['nome'] ?? '',
      dataInizio: AppDates.parse(map['dataInizio'], fallback: DateTime.now()),
      dataFine: AppDates.tryParse(map['dataFine']),
      personaId: map['personaId'] is int ? map['personaId'] : int.tryParse('${map['personaId']}') ?? 0,
      descrizioni: map['descrizioni'] != null
          ? (map['descrizioni'] as List).map((d) => NotaDescrizione.fromMap(d)).toList()
          : [],
      terapie: map['terapie'] != null
          ? (map['terapie'] as List).map((t) => NotaTerapia.fromMap(t)).toList()
          : [],
      misurazioni: map['misurazioni'] != null
          ? (map['misurazioni'] as List).map((m) => MisurazioneFebbre.fromMap(m)).toList()
          : [],
      somministrazioni: map['somministrazioni'] != null
          ? (map['somministrazioni'] as List).map((s) => SomministrazioneMedicina.fromMap(s)).toList()
          : [],
    );
  }

  Malattia copyWith({
    int? id,
    String? nome,
    DateTime? dataInizio,
    DateTime? dataFine,
    bool clearDataFine = false,
    int? personaId,
    List<NotaDescrizione>? descrizioni,
    List<NotaTerapia>? terapie,
    List<MisurazioneFebbre>? misurazioni,
    List<SomministrazioneMedicina>? somministrazioni,
  }) {
    return Malattia(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      dataInizio: dataInizio ?? this.dataInizio,
      dataFine: clearDataFine ? null : (dataFine ?? this.dataFine),
      personaId: personaId ?? this.personaId,
      descrizioni: descrizioni ?? this.descrizioni,
      terapie: terapie ?? this.terapie,
      misurazioni: misurazioni ?? this.misurazioni,
      somministrazioni: somministrazioni ?? this.somministrazioni,
    );
  }
}

class MisurazioneFebbre {
  final int? id;
  final int malattiaId;
  final DateTime ora;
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
      'ora': AppDates.toStorageDateTime(ora),
      'valore': valore,
    };
  }

  factory MisurazioneFebbre.fromMap(Map<String, dynamic> map) {
    return MisurazioneFebbre(
      id: map['id'],
      malattiaId: map['malattiaId'] is int ? map['malattiaId'] : int.tryParse('${map['malattiaId']}') ?? 0,
      ora: AppDates.parse(map['ora'], fallback: DateTime.now()),
      valore: (map['valore'] as num).toDouble(),
    );
  }
}

class SomministrazioneMedicina {
  final int? id;
  final int malattiaId;
  final DateTime ora;
  final int medicinaleId;
  final String dose;
  final int frequenzaOre;

  SomministrazioneMedicina({
    this.id,
    required this.malattiaId,
    required this.ora,
    required this.medicinaleId,
    required this.dose,
    required this.frequenzaOre,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'malattiaId': malattiaId,
      'ora': AppDates.toStorageDateTime(ora),
      'medicinaleId': medicinaleId,
      'dose': dose,
      'frequenzaOre': frequenzaOre,
    };
  }

  factory SomministrazioneMedicina.fromMap(Map<String, dynamic> map) {
    return SomministrazioneMedicina(
      id: map['id'] is int ? map['id'] : (map['id'] != null ? int.tryParse(map['id'].toString()) : null),
      malattiaId: map['malattiaId'] is int ? map['malattiaId'] : int.parse(map['malattiaId'].toString()),
      ora: AppDates.parse(map['ora'], fallback: DateTime.now()),
      medicinaleId: map['medicinaleId'] is int ? map['medicinaleId'] : int.parse(map['medicinaleId'].toString()),
      dose: map['dose']?.toString() ?? '',
      frequenzaOre: map['frequenzaOre'] is int ? map['frequenzaOre'] : (map['frequenzaOre'] != null ? int.parse(map['frequenzaOre'].toString()) : 8),
    );
  }
}
