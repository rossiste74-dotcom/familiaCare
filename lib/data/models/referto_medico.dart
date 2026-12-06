import '../../core/utils/app_dates.dart';
import '../../core/utils/health.dart';

enum StatoValoreReferto {
  normale,
  basso,
  alto,
  anomalo,
  nonSpecificato;

  Severity get severity => switch (this) {
        StatoValoreReferto.normale => Severity.ok,
        StatoValoreReferto.basso ||
        StatoValoreReferto.alto ||
        StatoValoreReferto.anomalo =>
          Severity.warning,
        StatoValoreReferto.nonSpecificato => Severity.info,
      };

  String get label => switch (this) {
        StatoValoreReferto.normale => 'Normale',
        StatoValoreReferto.basso => 'Basso',
        StatoValoreReferto.alto => 'Alto',
        StatoValoreReferto.anomalo => 'Anomalo',
        StatoValoreReferto.nonSpecificato => 'N/D',
      };

  bool get isFuoriRange =>
      this == StatoValoreReferto.basso ||
      this == StatoValoreReferto.alto ||
      this == StatoValoreReferto.anomalo;

  static StatoValoreReferto fromString(String? raw) {
    final v = (raw ?? '').trim().toLowerCase();
    return switch (v) {
      'normale' || 'normal' || 'ok' || 'nella norma' => StatoValoreReferto.normale,
      'basso' || 'low' || 'ridotto' => StatoValoreReferto.basso,
      'alto' || 'high' || 'elevato' => StatoValoreReferto.alto,
      'anomalo' || 'abnormal' || 'positivo' || 'alterato' => StatoValoreReferto.anomalo,
      _ => StatoValoreReferto.nonSpecificato,
    };
  }
}

class ValoreReferto {
  final String nome;
  final String chiave;
  final double? valoreNumerico;
  final String valoreTesto;
  final String unita;
  final double? rangeMin;
  final double? rangeMax;
  final String? rangeTesto;
  final String categoria;
  final StatoValoreReferto stato;

  static const List<String> categorie = [
    'Emocromo',
    'Metabolismo',
    'Lipidi',
    'Fegato',
    'Reni',
    'Tiroide',
    'Vitamine',
    'Infiammazione',
    'Elettroliti',
    'Urine',
    'Altro',
  ];

  ValoreReferto({
    required this.nome,
    String? chiave,
    this.valoreNumerico,
    required this.valoreTesto,
    this.unita = '',
    this.rangeMin,
    this.rangeMax,
    this.rangeTesto,
    this.categoria = 'Altro',
    this.stato = StatoValoreReferto.nonSpecificato,
  }) : chiave = (chiave != null && chiave.trim().isNotEmpty) ? chiave.trim() : normalizeKey(nome);

  static const Map<String, String> _sinonimi = {
    'glucosio': 'glicemia',
    'glicemia': 'glicemia',
    'glicemia basale': 'glicemia',
    'colesterolo tot': 'colesterolo_totale',
    'colesterolo totale': 'colesterolo_totale',
    'hdl': 'colesterolo_hdl',
    'colesterolo hdl': 'colesterolo_hdl',
    'ldl': 'colesterolo_ldl',
    'colesterolo ldl': 'colesterolo_ldl',
    'trigliceridi': 'trigliceridi',
    'hb': 'emoglobina',
    'hgb': 'emoglobina',
    'emoglobina': 'emoglobina',
    'hct': 'ematocrito',
    'ematocrito': 'ematocrito',
    'rbc': 'globuli_rossi',
    'eritrociti': 'globuli_rossi',
    'globuli rossi': 'globuli_rossi',
    'wbc': 'globuli_bianchi',
    'leucociti': 'globuli_bianchi',
    'globuli bianchi': 'globuli_bianchi',
    'plt': 'piastrine',
    'piastrine': 'piastrine',
    'ast': 'ast_got',
    'got': 'ast_got',
    'ast got': 'ast_got',
    'alt': 'alt_gpt',
    'gpt': 'alt_gpt',
    'alt gpt': 'alt_gpt',
    'ggt': 'gamma_gt',
    'gamma gt': 'gamma_gt',
    'creatinina': 'creatinina',
    'creatininemia': 'creatinina',
    'urea': 'azotemia',
    'azotemia': 'azotemia',
    'acido urico': 'acido_urico',
    'uricemia': 'acido_urico',
    'ferro': 'sideremia',
    'sideremia': 'sideremia',
    'ferritina': 'ferritina',
    'tsh': 'tsh',
    'tsh riflesso': 'tsh',
    'ft3': 'ft3',
    'ft4': 'ft4',
    'vitamina d': 'vitamina_d',
    '25 oh vitamina d': 'vitamina_d',
    '25 oh d': 'vitamina_d',
    'vitamina b12': 'vitamina_b12',
    'pcr': 'pcr',
    'proteina c reattiva': 'pcr',
    'ves': 'ves',
    'hba1c': 'hba1c',
    'emoglobina glicata': 'hba1c',
  };

  /// Normalizza il nome di un parametro per aggregare referti di laboratori diversi.
  static String normalizeKey(String nome) {
    var s = nome.trim().toLowerCase();
    const accents = {
      'à': 'a',
      'á': 'a',
      'è': 'e',
      'é': 'e',
      'ì': 'i',
      'í': 'i',
      'ò': 'o',
      'ó': 'o',
      'ù': 'u',
      'ú': 'u',
    };
    accents.forEach((k, v) => s = s.replaceAll(k, v));
    s = s.replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim().replaceAll(RegExp(r'\s+'), ' ');
    if (s.isEmpty) return 'parametro';
    return _sinonimi[s] ?? s.replaceAll(' ', '_');
  }

  /// Calcola lo stato confrontando il valore numerico con min/max di riferimento.
  static StatoValoreReferto computeStato({
    double? valore,
    double? min,
    double? max,
    StatoValoreReferto? fallback,
  }) {
    if (valore != null && (min != null || max != null)) {
      if (min != null && valore < min) return StatoValoreReferto.basso;
      if (max != null && valore > max) return StatoValoreReferto.alto;
      return StatoValoreReferto.normale;
    }
    return fallback ?? StatoValoreReferto.nonSpecificato;
  }

  static String _fmtNum(double n) => n == n.roundToDouble() ? n.toInt().toString() : n.toString();

  String get displayRange {
    if (rangeTesto != null && rangeTesto!.trim().isNotEmpty) return rangeTesto!.trim();
    if (rangeMin != null && rangeMax != null) return '${_fmtNum(rangeMin!)} - ${_fmtNum(rangeMax!)}';
    if (rangeMin != null) return '≥ ${_fmtNum(rangeMin!)}';
    if (rangeMax != null) return '≤ ${_fmtNum(rangeMax!)}';
    return '';
  }

  String get displayValore {
    final v = valoreTesto.trim().isNotEmpty
        ? valoreTesto.trim()
        : (valoreNumerico != null ? _fmtNum(valoreNumerico!) : '-');
    return unita.trim().isNotEmpty ? '$v ${unita.trim()}' : v;
  }

  Map<String, dynamic> toMap() => {
        'nome': nome,
        'chiave': chiave,
        'valoreNumerico': valoreNumerico,
        'valoreTesto': valoreTesto,
        'unita': unita,
        'rangeMin': rangeMin,
        'rangeMax': rangeMax,
        'rangeTesto': rangeTesto,
        'categoria': categoria,
        'stato': stato.name,
      };

  factory ValoreReferto.fromMap(Map<String, dynamic> map) {
    final nome = (map['nome'] ?? '').toString();
    final valNum = (map['valoreNumerico'] as num?)?.toDouble();
    final min = (map['rangeMin'] as num?)?.toDouble();
    final max = (map['rangeMax'] as num?)?.toDouble();
    final parsedStato = StatoValoreReferto.fromString(map['stato']?.toString());
    final catRaw = (map['categoria'] ?? 'Altro').toString();

    return ValoreReferto(
      nome: nome,
      chiave: map['chiave']?.toString(),
      valoreNumerico: valNum,
      valoreTesto: (map['valoreTesto'] ?? (valNum != null ? _fmtNum(valNum) : '')).toString(),
      unita: (map['unita'] ?? '').toString(),
      rangeMin: min,
      rangeMax: max,
      rangeTesto: map['rangeTesto']?.toString(),
      categoria: categorie.contains(catRaw) ? catRaw : 'Altro',
      stato: computeStato(valore: valNum, min: min, max: max, fallback: parsedStato),
    );
  }

  ValoreReferto copyWith({
    String? nome,
    String? chiave,
    double? valoreNumerico,
    bool clearValoreNumerico = false,
    String? valoreTesto,
    String? unita,
    double? rangeMin,
    bool clearRangeMin = false,
    double? rangeMax,
    bool clearRangeMax = false,
    String? rangeTesto,
    bool clearRangeTesto = false,
    String? categoria,
    StatoValoreReferto? stato,
  }) {
    final nextNome = nome ?? this.nome;
    return ValoreReferto(
      nome: nextNome,
      chiave: chiave ?? (nome != null ? normalizeKey(nextNome) : this.chiave),
      valoreNumerico: clearValoreNumerico ? null : (valoreNumerico ?? this.valoreNumerico),
      valoreTesto: valoreTesto ?? this.valoreTesto,
      unita: unita ?? this.unita,
      rangeMin: clearRangeMin ? null : (rangeMin ?? this.rangeMin),
      rangeMax: clearRangeMax ? null : (rangeMax ?? this.rangeMax),
      rangeTesto: clearRangeTesto ? null : (rangeTesto ?? this.rangeTesto),
      categoria: categoria ?? this.categoria,
      stato: stato ?? this.stato,
    );
  }
}

class RefertoMedico {
  final int? id;
  final int personaId;
  final DateTime data;
  final String titolo;
  final String? laboratorio;
  final String? note;
  final List<ValoreReferto> valori;

  RefertoMedico({
    this.id,
    required this.personaId,
    required this.data,
    required this.titolo,
    this.laboratorio,
    this.note,
    List<ValoreReferto>? valori,
  }) : valori = valori ?? const [];

  int get fuoriRangeCount => valori.where((v) => v.stato.isFuoriRange).length;

  Map<String, dynamic> toMap() => {
        'id': id,
        'personaId': personaId,
        'data': AppDates.toStorageDate(data),
        'titolo': titolo,
        'laboratorio': laboratorio,
        'note': note,
        'valori': valori.map((v) => v.toMap()).toList(),
      };

  factory RefertoMedico.fromMap(Map<String, dynamic> map) {
    return RefertoMedico(
      id: map['id'] is int ? map['id'] as int : int.tryParse('${map['id']}'),
      personaId: map['personaId'] is int ? map['personaId'] as int : int.tryParse('${map['personaId']}') ?? 0,
      data: AppDates.parse(map['data'], fallback: DateTime.now()),
      titolo: (map['titolo'] ?? 'Referto medico').toString(),
      laboratorio: map['laboratorio']?.toString(),
      note: map['note']?.toString(),
      valori: map['valori'] is List
          ? (map['valori'] as List)
              .whereType<Map>()
              .map((v) => ValoreReferto.fromMap(Map<String, dynamic>.from(v)))
              .toList()
          : const [],
    );
  }

  RefertoMedico copyWith({
    int? id,
    int? personaId,
    DateTime? data,
    String? titolo,
    String? laboratorio,
    bool clearLaboratorio = false,
    String? note,
    bool clearNote = false,
    List<ValoreReferto>? valori,
  }) {
    return RefertoMedico(
      id: id ?? this.id,
      personaId: personaId ?? this.personaId,
      data: data ?? this.data,
      titolo: titolo ?? this.titolo,
      laboratorio: clearLaboratorio ? null : (laboratorio ?? this.laboratorio),
      note: clearNote ? null : (note ?? this.note),
      valori: valori ?? this.valori,
    );
  }
}

class ParametroStoricoPoint {
  final int? refertoId;
  final String refertoTitolo;
  final DateTime data;
  final ValoreReferto valore;

  const ParametroStoricoPoint({
    required this.refertoId,
    required this.refertoTitolo,
    required this.data,
    required this.valore,
  });
}

class ParametroStorico {
  final String chiave;
  final String nome;
  final String categoria;
  final List<ParametroStoricoPoint> punti;

  const ParametroStorico({
    required this.chiave,
    required this.nome,
    required this.categoria,
    required this.punti,
  });

  ParametroStoricoPoint get ultimo => punti.last;

  List<ParametroStoricoPoint> get puntiNumerici =>
      punti.where((p) => p.valore.valoreNumerico != null).toList();

  Trend get trend {
    final nums = puntiNumerici;
    if (nums.length < 2) return Trend.none;
    final prev = nums[nums.length - 2].valore.valoreNumerico!;
    final curr = nums.last.valore.valoreNumerico!;
    final diff = curr - prev;
    if (diff.abs() < 1e-6) return Trend.stable;
    return diff > 0 ? Trend.up : Trend.down;
  }
}

/// Aggrega tutti i parametri dei [referti] per chiave normalizzata,
/// ordinando i punti cronologicamente e dando priorità ai valori fuori range.
List<ParametroStorico> aggregaParametri(List<RefertoMedico> referti) {
  final grouped = <String, List<ParametroStoricoPoint>>{};

  for (final referto in referti) {
    for (final v in referto.valori) {
      final k = v.chiave.isNotEmpty ? v.chiave : ValoreReferto.normalizeKey(v.nome);
      grouped.putIfAbsent(k, () => []).add(
            ParametroStoricoPoint(
              refertoId: referto.id,
              refertoTitolo: referto.titolo,
              data: referto.data,
              valore: v,
            ),
          );
    }
  }

  final out = <ParametroStorico>[];
  for (final entry in grouped.entries) {
    final pts = [...entry.value]..sort((a, b) => a.data.compareTo(b.data));
    final latest = pts.last.valore;
    out.add(ParametroStorico(
      chiave: entry.key,
      nome: latest.nome,
      categoria: latest.categoria,
      punti: pts,
    ));
  }

  out.sort((a, b) {
    final aOut = a.ultimo.valore.stato.isFuoriRange;
    final bOut = b.ultimo.valore.stato.isFuoriRange;
    if (aOut != bOut) return aOut ? -1 : 1;
    return a.nome.toLowerCase().compareTo(b.nome.toLowerCase());
  });

  return out;
}
