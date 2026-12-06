import 'dart:convert';
import '../../core/utils/app_dates.dart';
import '../../core/utils/health.dart';

/// Tag sintetico mostrato nella strip delle priorità della Coach Dashboard.
class AiPriorityTag {
  final String label;
  final Severity severity;

  const AiPriorityTag({
    required this.label,
    this.severity = Severity.info,
  });

  Map<String, dynamic> toMap() => {
        'label': label,
        'severity': severity.name,
      };
}

/// Metrica corporea compatta mostrata nella griglia KPI (BMI, Grasso %, Muscolo %, ...).
class AiBodyMetric {
  final String label;
  final String valore;
  final String statoLabel;
  final Severity severity;

  const AiBodyMetric({
    required this.label,
    required this.valore,
    required this.statoLabel,
    this.severity = Severity.ok,
  });

  Map<String, dynamic> toMap() => {
        'label': label,
        'valore': valore,
        'statoLabel': statoLabel,
        'severity': severity.name,
      };
}

/// Callout clinico per valori dei referti medici (in particolare quelli fuori range).
class AiLabAlert {
  final String parametro;
  final String valore;
  final String riferimento;
  final String stato;
  final String nota;
  final Severity severity;

  const AiLabAlert({
    required this.parametro,
    required this.valore,
    this.riferimento = '',
    this.stato = '',
    this.nota = '',
    this.severity = Severity.warning,
  });

  Map<String, dynamic> toMap() => {
        'parametro': parametro,
        'valore': valore,
        'riferimento': riferimento,
        'stato': stato,
        'nota': nota,
        'severity': severity.name,
      };
}

/// Indicazioni nutrizionali personalizzate (allergie, intolleranze, cibi e timing).
class AiNutritionPlan {
  final String? vincoliLabel;
  final List<String> daPrivilegiare;
  final List<String> daLimitare;
  final String? idratazioneTiming;

  const AiNutritionPlan({
    this.vincoliLabel,
    this.daPrivilegiare = const [],
    this.daLimitare = const [],
    this.idratazioneTiming,
  });

  bool get isEmpty =>
      (vincoliLabel == null || vincoliLabel!.trim().isEmpty) &&
      daPrivilegiare.isEmpty &&
      daLimitare.isEmpty &&
      (idratazioneTiming == null || idratazioneTiming!.trim().isEmpty);

  Map<String, dynamic> toMap() => {
        'vincoliLabel': vincoliLabel,
        'daPrivilegiare': daPrivilegiare,
        'daLimitare': daLimitare,
        'idratazioneTiming': idratazioneTiming,
      };
}

/// Singolo esercizio all'interno di un blocco di allenamento.
class AiExercise {
  final String nome;
  final String serieRip;
  final String recupero;
  final String? note;

  const AiExercise({
    required this.nome,
    this.serieRip = '',
    this.recupero = '',
    this.note,
  });

  Map<String, dynamic> toMap() => {
        'nome': nome,
        'serieRip': serieRip,
        'recupero': recupero,
        'note': note,
      };
}

/// Blocco temporale dell'allenamento (es. Riscaldamento, Forza, Defaticamento).
class AiWorkoutBlock {
  final String fase;
  final String durata;
  final String? descrizione;
  final List<AiExercise> esercizi;

  const AiWorkoutBlock({
    required this.fase,
    this.durata = '',
    this.descrizione,
    this.esercizi = const [],
  });

  Map<String, dynamic> toMap() => {
        'fase': fase,
        'durata': durata,
        'descrizione': descrizione,
        'esercizi': esercizi.map((e) => e.toMap()).toList(),
      };
}

/// Proposta di allenamento su misura basata su preferenze, durata e sport praticati.
class AiWorkoutPlan {
  final String? titolo;
  final String? sottotitolo;
  final String? valutazioneAttivita;
  final List<AiWorkoutBlock> blocchi;

  const AiWorkoutPlan({
    this.titolo,
    this.sottotitolo,
    this.valutazioneAttivita,
    this.blocchi = const [],
  });

  bool get isEmpty =>
      (titolo == null || titolo!.trim().isEmpty) &&
      (sottotitolo == null || sottotitolo!.trim().isEmpty) &&
      (valutazioneAttivita == null || valutazioneAttivita!.trim().isEmpty) &&
      blocchi.isEmpty;

  Map<String, dynamic> toMap() => {
        'titolo': titolo,
        'sottotitolo': sottotitolo,
        'valutazioneAttivita': valutazioneAttivita,
        'blocchi': blocchi.map((b) => b.toMap()).toList(),
      };
}

/// Modello completo dell'analisi AI Gemini per la Coach Dashboard (Variante A),
/// con supporto retrocompatibile per i report Markdown storici.
class AiHealthReport {
  final int schemaVersion;
  final DateTime? generatedAt;
  final int? score;
  final String titoloStato;
  final String sintesi;
  final List<AiPriorityTag> priorita;
  final List<AiBodyMetric> metricheCorpo;
  final List<AiLabAlert> refertiAlert;
  final List<String> osservazioniCorpo;
  final AiNutritionPlan nutrizione;
  final AiWorkoutPlan allenamento;
  final bool isLegacyMarkdown;
  final bool isError;
  final String? legacyCorpoMarkdown;
  final String? legacyAllenamentoMarkdown;
  final String? rawText;

  const AiHealthReport({
    this.schemaVersion = 1,
    this.generatedAt,
    this.score,
    this.titoloStato = 'Analisi AI Gemini',
    this.sintesi = '',
    this.priorita = const [],
    this.metricheCorpo = const [],
    this.refertiAlert = const [],
    this.osservazioniCorpo = const [],
    this.nutrizione = const AiNutritionPlan(),
    this.allenamento = const AiWorkoutPlan(),
    this.isLegacyMarkdown = false,
    this.isError = false,
    this.legacyCorpoMarkdown,
    this.legacyAllenamentoMarkdown,
    this.rawText,
  });

  Map<String, dynamic> toMap() => {
        'schemaVersion': schemaVersion,
        'generatedAt': generatedAt != null ? AppDates.toStorageDateTime(generatedAt!) : null,
        'score': score,
        'titoloStato': titoloStato,
        'sintesi': sintesi,
        'priorita': priorita.map((p) => p.toMap()).toList(),
        'metricheCorpo': metricheCorpo.map((m) => m.toMap()).toList(),
        'refertiAlert': refertiAlert.map((r) => r.toMap()).toList(),
        'osservazioniCorpo': osservazioniCorpo,
        'nutrizione': nutrizione.toMap(),
        'allenamento': allenamento.toMap(),
      };

  /// Serializza il report strutturato in JSON per la persistenza su `Persona.ultimaAnalisiAi`.
  String toStorageJson() => jsonEncode(toMap());

  /// Produce una versione testuale pulita del report per condivisione o copia negli appunti.
  String toPlainText() {
    if (isLegacyMarkdown && rawText != null && rawText!.trim().isNotEmpty) {
      return rawText!.trim();
    }

    final buf = StringBuffer();
    buf.writeln('ANALISI AI GEMINI — $titoloStato');
    if (generatedAt != null) {
      buf.writeln('Aggiornata: ${AppDates.date(generatedAt!)}');
    }
    if (score != null) {
      buf.writeln('Indice forma: $score/100');
    }
    if (sintesi.trim().isNotEmpty) {
      buf.writeln('\n$sintesi');
    }

    if (priorita.isNotEmpty) {
      buf.writeln('\nPriorità: ${priorita.map((p) => p.label).join(' · ')}');
    }

    if (metricheCorpo.isNotEmpty) {
      buf.writeln('\n--- CORPO ---');
      for (final m in metricheCorpo) {
        buf.writeln('- ${m.label}: ${m.valore} (${m.statoLabel})');
      }
    }

    if (refertiAlert.isNotEmpty) {
      buf.writeln('\n--- REFERTI ---');
      for (final r in refertiAlert) {
        final ref = r.riferimento.isNotEmpty ? ' [rif. ${r.riferimento}]' : '';
        final st = r.stato.isNotEmpty ? ' (${r.stato})' : '';
        buf.writeln('- ${r.parametro}: ${r.valore}$ref$st');
        if (r.nota.isNotEmpty) buf.writeln('  ${r.nota}');
      }
    }

    if (osservazioniCorpo.isNotEmpty) {
      buf.writeln('\n--- OSSERVAZIONI ---');
      for (final o in osservazioniCorpo) {
        buf.writeln('- $o');
      }
    }

    if (!nutrizione.isEmpty) {
      buf.writeln('\n--- NUTRIZIONE ---');
      if (nutrizione.vincoliLabel != null && nutrizione.vincoliLabel!.isNotEmpty) {
        buf.writeln('Vincoli: ${nutrizione.vincoliLabel}');
      }
      if (nutrizione.daPrivilegiare.isNotEmpty) {
        buf.writeln('Da privilegiare:');
        for (final item in nutrizione.daPrivilegiare) {
          buf.writeln('- $item');
        }
      }
      if (nutrizione.daLimitare.isNotEmpty) {
        buf.writeln('Da limitare:');
        for (final item in nutrizione.daLimitare) {
          buf.writeln('- $item');
        }
      }
      if (nutrizione.idratazioneTiming != null && nutrizione.idratazioneTiming!.isNotEmpty) {
        buf.writeln('Idratazione & timing: ${nutrizione.idratazioneTiming}');
      }
    }

    if (!allenamento.isEmpty) {
      buf.writeln('\n--- ALLENAMENTO ---');
      if (allenamento.titolo != null && allenamento.titolo!.isNotEmpty) {
        buf.writeln(allenamento.titolo);
      }
      if (allenamento.sottotitolo != null && allenamento.sottotitolo!.isNotEmpty) {
        buf.writeln(allenamento.sottotitolo);
      }
      if (allenamento.valutazioneAttivita != null && allenamento.valutazioneAttivita!.isNotEmpty) {
        buf.writeln(allenamento.valutazioneAttivita);
      }
      for (final b in allenamento.blocchi) {
        final dur = b.durata.isNotEmpty ? ' (${b.durata})' : '';
        buf.writeln('\n${b.fase}$dur');
        if (b.descrizione != null && b.descrizione!.isNotEmpty) {
          buf.writeln(b.descrizione);
        }
        for (final ex in b.esercizi) {
          final sr = ex.serieRip.isNotEmpty ? ' · ${ex.serieRip}' : '';
          final rec = ex.recupero.isNotEmpty ? ' · rec. ${ex.recupero}' : '';
          buf.writeln('- ${ex.nome}$sr$rec');
          if (ex.note != null && ex.note!.isNotEmpty) {
            buf.writeln('  ${ex.note}');
          }
        }
      }
    }

    return buf.toString().trim();
  }
}
