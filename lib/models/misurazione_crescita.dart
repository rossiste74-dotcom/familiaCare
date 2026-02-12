class MisurazioneCrescita {
  final int? id;
  final int personaId;
  final DateTime data;
  final double? peso; // in kg
  final double? altezza; // in cm
  final double? grassoCorporeo; // %
  final double? acquaCorporea; // %
  final double? massaMuscolare; // kg
  final double? massaOssea; // kg
  final double? bmi;

  MisurazioneCrescita({
    this.id,
    required this.personaId,
    required this.data,
    this.peso,
    this.altezza,
    this.grassoCorporeo,
    this.acquaCorporea,
    this.massaMuscolare,
    this.massaOssea,
    this.bmi,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'personaId': personaId,
      'data': data.toIso8601String(),
      'peso': peso,
      'altezza': altezza,
      'grassoCorporeo': grassoCorporeo,
      'acquaCorporea': acquaCorporea,
      'massaMuscolare': massaMuscolare,
      'massaOssea': massaOssea,
      'bmi': bmi,
    };
  }

  factory MisurazioneCrescita.fromMap(Map<String, dynamic> map) {
    return MisurazioneCrescita(
      id: map['id'],
      personaId: map['personaId'],
      data: DateTime.parse(map['data']),
      peso: map['peso']?.toDouble(),
      altezza: map['altezza']?.toDouble(),
      grassoCorporeo: map['grassoCorporeo']?.toDouble(),
      acquaCorporea: map['acquaCorporea']?.toDouble(),
      massaMuscolare: map['massaMuscolare']?.toDouble(),
      massaOssea: map['massaOssea']?.toDouble(),
      bmi: map['bmi']?.toDouble(),
    );
  }

  MisurazioneCrescita copyWith({
    int? id,
    int? personaId,
    DateTime? data,
    double? peso,
    double? altezza,
    double? grassoCorporeo,
    double? acquaCorporea,
    double? massaMuscolare,
    double? massaOssea,
    double? bmi,
  }) {
    return MisurazioneCrescita(
      id: id ?? this.id,
      personaId: personaId ?? this.personaId,
      data: data ?? this.data,
      peso: peso ?? this.peso,
      altezza: altezza ?? this.altezza,
      grassoCorporeo: grassoCorporeo ?? this.grassoCorporeo,
      acquaCorporea: acquaCorporea ?? this.acquaCorporea,
      massaMuscolare: massaMuscolare ?? this.massaMuscolare,
      massaOssea: massaOssea ?? this.massaOssea,
      bmi: bmi ?? this.bmi,
    );
  }
}
