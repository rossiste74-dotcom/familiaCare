class MisurazioneCrescita {
  final int? id;
  final int personaId;
  final DateTime data;
  final double? peso; // in kg
  final double? altezza; // in cm

  MisurazioneCrescita({
    this.id,
    required this.personaId,
    required this.data,
    this.peso,
    this.altezza,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'personaId': personaId,
      'data': data.toIso8601String(),
      'peso': peso,
      'altezza': altezza,
    };
  }

  factory MisurazioneCrescita.fromMap(Map<String, dynamic> map) {
    return MisurazioneCrescita(
      id: map['id'],
      personaId: map['personaId'],
      data: DateTime.parse(map['data']),
      peso: map['peso']?.toDouble(),
      altezza: map['altezza']?.toDouble(),
    );
  }

  MisurazioneCrescita copyWith({
    int? id,
    int? personaId,
    DateTime? data,
    double? peso,
    double? altezza,
  }) {
    return MisurazioneCrescita(
      id: id ?? this.id,
      personaId: personaId ?? this.personaId,
      data: data ?? this.data,
      peso: peso ?? this.peso,
      altezza: altezza ?? this.altezza,
    );
  }
}
