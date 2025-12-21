class DoseFasciaEta {
  final int etaMin;
  final int etaMax;
  final String dose;
  final int frequenzaOre;

  DoseFasciaEta({
    required this.etaMin,
    required this.etaMax,
    required this.dose,
    required this.frequenzaOre,
  });

  Map<String, dynamic> toMap() {
    return {
      'etaMin': etaMin,
      'etaMax': etaMax,
      'dose': dose,
      'frequenzaOre': frequenzaOre,
    };
  }

  factory DoseFasciaEta.fromMap(Map<String, dynamic> map) {
    return DoseFasciaEta(
      etaMin: map['etaMin'] is int ? map['etaMin'] : int.parse(map['etaMin'].toString()),
      etaMax: map['etaMax'] is int ? map['etaMax'] : int.parse(map['etaMax'].toString()),
      dose: map['dose'].toString(),
      frequenzaOre: map['frequenzaOre'] is int ? map['frequenzaOre'] : int.parse(map['frequenzaOre'].toString()),
    );
  }
}

class Medicinale {
  final int? id;
  final String nome;
  final String descrizione;
  final List<DoseFasciaEta> fasceDose;
  final String categoria; // Categoria della medicina (Antipiretico, Antibiotico, etc.)
  
  // Campo legacy per retrocompatibilità
  final String? frequenza;

  Medicinale({
    this.id,
    required this.nome,
    required this.descrizione,
    List<DoseFasciaEta>? fasceDose,
    this.categoria = 'Altro',
    this.frequenza,
  }) : fasceDose = fasceDose ?? [];

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nome': nome,
      'descrizione': descrizione,
      'fasceDose': fasceDose.map((f) => f.toMap()).toList(),
      'categoria': categoria,
      'frequenza': frequenza,
    };
  }

  factory Medicinale.fromMap(Map<String, dynamic> map) {
    return Medicinale(
      id: map['id'],
      nome: map['nome'] ?? '',
      descrizione: map['descrizione'] ?? '',
      fasceDose: map['fasceDose'] != null
          ? (map['fasceDose'] as List).map((f) => DoseFasciaEta.fromMap(f)).toList()
          : [],
      categoria: map['categoria'] ?? 'Altro',
      frequenza: map['frequenza'],
    );
  }

  // Trova la dose e frequenza corretta per un'età specifica
  DoseFasciaEta? getDosePerEta(int eta) {
    for (var fascia in fasceDose) {
      if (eta >= fascia.etaMin && eta <= fascia.etaMax) {
        return fascia;
      }
    }
    return null;
  }
}
