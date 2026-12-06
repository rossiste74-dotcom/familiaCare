class AttivitaSportiva {
  final String sport;
  final String kmOreSettimanali;
  final String obiettivi;

  AttivitaSportiva({
    required this.sport,
    required this.kmOreSettimanali,
    required this.obiettivi,
  });

  Map<String, dynamic> toMap() {
    return {
      'sport': sport,
      'kmOreSettimanali': kmOreSettimanali,
      'obiettivi': obiettivi,
    };
  }

  factory AttivitaSportiva.fromMap(Map<String, dynamic> map) {
    return AttivitaSportiva(
      sport: map['sport'] ?? '',
      kmOreSettimanali: map['kmOreSettimanali'] ?? '',
      obiettivi: map['obiettivi'] ?? '',
    );
  }
}
