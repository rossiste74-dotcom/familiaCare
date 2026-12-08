import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../../core/utils/app_dates.dart';
import '../models/misurazione_crescita.dart';
import '../models/persona.dart';
import '../models/referto_file_input.dart';
import '../models/referto_medico.dart';
import 'ai_report_parser.dart';
import 'referto_parser.dart';

typedef RefertoAnalyzer = Future<RefertoMedico> Function(
  List<RefertoFileInput> files,
  int personaId,
);

class AiService {
  // Carica la chiave API tramite --dart-define-from-file=.env.local
  static const String _apiKey = String.fromEnvironment('GEMINI_API_KEY', defaultValue: '');

  // Gerarchia modelli richiesta dall'utente
  final List<String> _modelNames = [
    'gemini-2.5-flash',
    'gemini-2.5-pro',
    'gemini-2.0-flash',
  ];

  final RefertoAnalyzer? _refertoAnalyzerOverride;

  AiService({RefertoAnalyzer? refertoAnalyzer})
      : _refertoAnalyzerOverride = refertoAnalyzer;

  Future<GenerateContentResponse> _generateWithFallback(List<Content> content) async {
    Object? lastError;

    for (final modelName in _modelNames) {
      try {
        final model = GenerativeModel(model: modelName, apiKey: _apiKey);
        final response = await model.generateContent(content);
        return response;
      } catch (e) {
        lastError = e;
        debugPrint('Fallback: Modello $modelName fallito, provo il successivo. Errore: $e');
        continue;
      }
    }

    throw lastError ?? Exception('Impossibile generare contenuto con i modelli disponibili.');
  }

  Future<String> analizzaSalute(
    Persona persona,
    List<MisurazioneCrescita> misurazioni, {
    List<RefertoMedico> referti = const [],
  }) async {
    if (_apiKey.isEmpty) {
      throw StateError(
        'Chiave API Gemini non trovata. Avvia o compila con --dart-define-from-file=.env.local.',
      );
    }

    final ordinate = [...misurazioni]..sort((a, b) => a.data.compareTo(b.data));
    final ultimaMisurazione = ordinate.isNotEmpty ? ordinate.last : null;

    final attivitaString = persona.attivitaSportive.isEmpty
        ? 'Nessuna attività registrata'
        : persona.attivitaSportive
            .map((a) => '- ${a.sport} (${a.kmOreSettimanali}): Obiettivo ${a.obiettivi}')
            .join('\n');

    final parametri = aggregaParametri(referti).take(25).toList();
    final refertiString = parametri.isEmpty
        ? 'Nessun referto medico registrato'
        : parametri.map((p) {
            final u = p.ultimo;
            final rng = u.valore.displayRange;
            final rngTxt = rng.isNotEmpty ? ' [rif. $rng]' : '';
            final stato = u.valore.stato != StatoValoreReferto.nonSpecificato
                ? ' (${u.valore.stato.label})'
                : '';
            return '- ${p.nome}: ${u.valore.displayValore}$rngTxt$stato del ${AppDates.date(u.data)}';
          }).join('\n');

    final prompt = '''
Analizza i dati sulla salute e fitness di questa persona e fornisci un report personalizzato su stato fisico, referti, nutrizione (considerando allergie e intolleranze) e scheda di allenamento.
Data Odierna: ${AppDates.date(DateTime.now())}

Dati Persona:
- Nome: ${persona.nome}
- Data di Nascita: ${AppDates.date(persona.dataNascita)} (${persona.etaLabel})
- Sesso: ${persona.sesso ?? 'Non specificato'}
- Allergie: ${persona.allergie ?? 'Nessuna'}
- Intolleranze: ${persona.intolleranze ?? 'Nessuna'}
- Preferenza Allenamento: ${persona.preferenzaAllenamento ?? 'Non specificata'}
- Tempo a disposizione (singolo allenamento): ${persona.durataAllenamento ?? 'Non specificato'}

Attività Sportive (Fitness):
$attivitaString

Ultima Misurazione Corporea:
${ultimaMisurazione != null ? '''
- Peso: ${ultimaMisurazione.peso} kg
- Altezza: ${ultimaMisurazione.altezza} cm
- BMI: ${ultimaMisurazione.bmi ?? 'Nessuno'}
- % Grasso: ${ultimaMisurazione.grassoCorporeo ?? 'Nessuno'}%
- % Acqua: ${ultimaMisurazione.acquaCorporea ?? 'Nessuno'}%
- % Massa Muscolare: ${ultimaMisurazione.massaMuscolare ?? 'Nessuna'}%
- Massa Ossea: ${ultimaMisurazione.massaOssea ?? 'Nessuna'} kg
''' : 'Nessuna misurazione disponibile'}

Ultimi Valori da Referti Medici / Analisi di Laboratorio:
$refertiString

Rispondi ESCLUSIVAMENTE con un oggetto JSON valido in italiano (nessun testo prima o dopo, nessun blocco markdown), rispettando esattamente questo schema:
{
  "score": 82,
  "titoloStato": "Titolo breve 2-4 parole (es. Stato forma solido)",
  "sintesi": "Sintesi chiara in massimo 2 frasi sullo stato generale e sulle priorità.",
  "priorita": [
    { "label": "Tag breve max 3-4 parole", "severity": "ok|info|warning|critical" }
  ],
  "metricheCorpo": [
    { "label": "BMI", "valore": "24.4", "statoLabel": "Normopeso", "severity": "ok|info|warning|critical" }
  ],
  "refertiAlert": [
    {
      "parametro": "Vitamina D",
      "valore": "22 ng/mL",
      "riferimento": "30 - 100 ng/mL",
      "stato": "Basso|Alto|Anomalo|Normale",
      "nota": "Breve indicazione pratica",
      "severity": "warning|critical|ok|info"
    }
  ],
  "osservazioniCorpo": [
    "Punto chiaro e pratico su composizione corporea, referti e benessere generale."
  ],
  "nutrizione": {
    "vincoliLabel": "Eventuali allergie o intolleranze da rispettare, altrimenti null",
    "daPrivilegiare": [
      "Alimento o abitudine consigliata"
    ],
    "daLimitare": [
      "Alimento o abitudine da limitare"
    ],
    "idratazioneTiming": "Indicazione pratica su acqua giornaliera e timing dei pasti/spuntini."
  },
  "allenamento": {
    "titolo": "Titolo breve in linea con Preferenza e Tempo (es. Palestra con pesi · 45 min)",
    "sottotitolo": "Riepilogo frequenza settimanale e integrazione con sport praticati",
    "valutazioneAttivita": "Breve valutazione delle attività sportive attuali e degli obiettivi dichiarati.",
    "blocchi": [
      {
        "fase": "1. Riscaldamento",
        "durata": "8 min",
        "descrizione": "Attivazione mirata",
        "esercizi": [
          { "nome": "Nome esercizio", "serieRip": "3x10", "recupero": "90s", "note": "Nota tecnica breve" }
        ]
      }
    ]
  }
}

Regole importanti:
- "score" deve essere un intero tra 0 e 100.
- Inserisci al massimo 4 elementi in "priorita" e 2-3 KPI chiave in "metricheCorpo" (oppure [] se mancano misurazioni).
- In "refertiAlert" dai precedenza ai valori fuori range realmente presenti sopra (oppure [] se non ci sono referti).
- Adatta i blocchi di "allenamento" (es. Riscaldamento, Parte centrale, Defaticamento) alla "Preferenza Allenamento" e al "Tempo a disposizione".
- Non inventare misurazioni o valori di referti non presenti nei dati.
''';

    final response = await _generateWithFallback([Content.text(prompt)]);
    final rawText = response.text?.trim();
    if (rawText == null || rawText.isEmpty) {
      throw const FormatException('Nessuna risposta ricevuta da Gemini.');
    }

    final parsed = AiReportParser.parseAiJson(rawText, generatedAt: DateTime.now());
    return parsed.isLegacyMarkdown ? rawText : parsed.toStorageJson();
  }

  Future<String> analizzaRicetta(List<int> imageBytes) async {
    if (_apiKey.isEmpty) {
      return 'Errore: Chiave API Gemini non trovata.';
    }

    const prompt = '''
Analizza questa immagine di una ricetta medica o prescrizione e estrai le seguenti informazioni in formato testuale strutturato:
1. Nome del medicinale
2. Dosaggio (es. 500mg, 1 compressa)
3. Frequenza (es. ogni 8 ore, 2 volte al giorno)
4. Durata della terapia (es. per 5 giorni, fino a guarigione)
5. Eventuali note o avvertenze (es. a stomaco pieno)

Rispondi in modo conciso, ideale per essere salvato come nota di terapia.
Esempio di output:
"Tachipirina 500mg, 1 compressa ogni 8 ore per 3 giorni, dopo i pasti."
''';

    try {
      final content = [
        Content.multi([
          TextPart(prompt),
          DataPart('image/jpeg', Uint8List.fromList(imageBytes)),
        ])
      ];

      final response = await _generateWithFallback(content);
      return response.text ?? 'Impossibile estrarre informazioni dalla ricetta.';
    } catch (e) {
      return 'Errore durante l\'analisi della ricetta: $e';
    }
  }

  /// Estrae i singoli valori strutturati da uno o più file (immagini o PDF)
  /// appartenenti allo stesso referto medico.
  Future<RefertoMedico> analizzaReferto(
    List<RefertoFileInput> files, {
    required int personaId,
  }) async {
    if (files.isEmpty) {
      throw ArgumentError('Seleziona almeno un file (immagine o PDF) del referto.');
    }
    if (_refertoAnalyzerOverride != null) {
      return _refertoAnalyzerOverride!(files, personaId);
    }
    if (_apiKey.isEmpty) {
      throw StateError(
        'Chiave API Gemini non trovata. Avvia o compila con --dart-define-from-file=.env.local.',
      );
    }

    final prompt = '''
Analizza con precisione i documenti allegati (immagini o file PDF) di questo referto medico o analisi di laboratorio (possono essere più pagine dello stesso documento) ed estrai TUTTI i singoli parametri/esami presenti.

Rispondi ESCLUSIVAMENTE con un oggetto JSON valido (nessun testo prima o dopo, nessun blocco markdown), rispettando esattamente questo schema:
{
  "titolo": "Titolo breve del referto in italiano (es. Esami del sangue, Pannello lipidico, Esame urine)",
  "data": "dd/MM/yyyy (data del referto/prelievo se leggibile, altrimenti stringa vuota)",
  "laboratorio": "Nome laboratorio o struttura se leggibile, altrimenti null",
  "note": "Eventuale sintesi o osservazione medica rilevante, altrimenti null",
  "valori": [
    {
      "nome": "Nome parametro in italiano standard (es. Glicemia, Emoglobina, Colesterolo Totale, TSH)",
      "valoreNumerico": 92.5,
      "valoreTesto": "92.5",
      "unita": "mg/dL",
      "rangeMin": 70.0,
      "rangeMax": 100.0,
      "rangeTesto": "70 - 100",
      "categoria": "Una tra: ${ValoreReferto.categorie.join(', ')}",
      "stato": "Uno tra: normale, basso, alto, anomalo, nonSpecificato"
    }
  ]
}

Regole importanti:
- Se un valore è qualitativo (es. "Assenti", "Negativo", "Positivo", "Limpido"), imposta "valoreNumerico": null e metti il testo esatto in "valoreTesto".
- Se il range di riferimento ha solo un limite superiore (es. "< 200"), imposta "rangeMin": null e "rangeMax": 200.0 (e "rangeTesto": "< 200").
- Usa sempre il punto per i decimali nel JSON (es. 92.5, non 92,5).
- Mantieni l'ordine di lettura del referto e non inventare valori non presenti nel documento.
''';

    final content = [
      Content.multi([
        TextPart(prompt),
        ...files.map((f) => DataPart(f.mimeType, f.bytes)),
      ]),
    ];

    final response = await _generateWithFallback(content);
    final rawText = response.text;
    if (rawText == null || rawText.trim().isEmpty) {
      throw const FormatException('Nessuna risposta ricevuta da Gemini.');
    }
    return RefertoParser.parseAiJson(rawText, personaId: personaId);
  }

  /// Elabora una lista di file (immagini o PDF) in modalità batch:
  /// ogni file viene analizzato singolarmente dall'AI senza bloccare la coda
  /// in caso di errore su un singolo elemento.
  Future<List<RefertoBatchResult>> analizzaRefertiBatch(
    List<RefertoFileInput> files, {
    required int personaId,
    void Function(int index, RefertoFileInput file)? onItemStart,
    void Function(RefertoBatchResult result)? onItemDone,
    bool Function()? isCancelled,
  }) async {
    if (files.isEmpty) {
      throw ArgumentError('Seleziona almeno un file (immagine o PDF) da elaborare.');
    }
    final results = <RefertoBatchResult>[];
    for (var i = 0; i < files.length; i++) {
      if (isCancelled?.call() == true) break;
      final file = files[i];
      onItemStart?.call(i, file);
      try {
        final referto = await analizzaReferto([file], personaId: personaId);
        final res = RefertoBatchResult(index: i, file: file, referto: referto);
        results.add(res);
        onItemDone?.call(res);
      } catch (e) {
        final res = RefertoBatchResult(index: i, file: file, error: e);
        results.add(res);
        onItemDone?.call(res);
      }
    }
    return results;
  }
}
