import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../../core/utils/app_dates.dart';
import '../models/misurazione_crescita.dart';
import '../models/persona.dart';
import '../models/referto_medico.dart';
import 'referto_parser.dart';

class AiService {
  // Carica la chiave API tramite --dart-define-from-file=.env.local
  static const String _apiKey = String.fromEnvironment('GEMINI_API_KEY', defaultValue: '');

  // Gerarchia modelli richiesta dall'utente
  final List<String> _modelNames = [
    'gemini-2.5-flash',
    'gemini-2.5-pro',
    'gemini-2.0-flash',
  ];

  AiService();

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
      return 'Errore: Chiave API Gemini non trovata. Assicurati di aver configurato il file .env.local e di avviare l\'app con: flutter run --dart-define-from-file=.env.local';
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
Analizza i dati sulla salute di questa persona e fornisci consigli personalizzati per uno stile di vita sano, dieta e attività fisica.
Considera anche eventuali allergie e intolleranze.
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

Fornisci la risposta in formato testuale Markdown, divisa nettamente in due macro-sezioni:

### 1. Analisi Attuale dello Stato Fisico
In questa sezione analizza i parametri corporei (peso, BMI, massa grassa/muscolare/ossea), gli eventuali risultati dei referti medici (in particolare i valori fuori range) e fornisci consigli legati alla dieta (tenendo in considerazione allergie e intolleranze) e al benessere generale.

### 2. Analisi dell'Allenamento
In questa sezione valuta le attività sportive attualmente praticate (e i relativi obiettivi). Fornisci una proposta tecnica di allenamento basata specificamente sulla "Preferenza Allenamento" (palestra con pesi, corpo libero, ecc.) e strutturata per rientrare nel "Tempo a disposizione (singolo allenamento)".

Assicurati di rispondere rispettando fedelmente queste due suddivisioni.
''';

    try {
      final response = await _generateWithFallback([Content.text(prompt)]);
      return response.text ?? 'Nessuna risposta ricevuta dal modello.';
    } catch (e) {
      return 'Errore durante l\'analisi AI: $e';
    }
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

  /// Estrae i singoli valori strutturati da una o più foto di un referto medico.
  Future<RefertoMedico> analizzaReferto(
    List<Uint8List> pagesBytes, {
    required int personaId,
  }) async {
    if (_apiKey.isEmpty) {
      throw StateError(
        'Chiave API Gemini non trovata. Avvia o compila con --dart-define-from-file=.env.local.',
      );
    }
    if (pagesBytes.isEmpty) {
      throw ArgumentError('Seleziona almeno una immagine del referto.');
    }

    final prompt = '''
Analizza con precisione le immagini di questo referto medico o analisi di laboratorio (possono essere più pagine dello stesso documento) ed estrai TUTTI i singoli parametri/esami presenti.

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
- Mantieni l'ordine di lettura del referto e non inventare valori non presenti nell'immagine.
''';

    final content = [
      Content.multi([
        TextPart(prompt),
        ...pagesBytes.map((b) => DataPart('image/jpeg', b)),
      ]),
    ];

    final response = await _generateWithFallback(content);
    final rawText = response.text;
    if (rawText == null || rawText.trim().isEmpty) {
      throw const FormatException('Nessuna risposta ricevuta da Gemini.');
    }
    return RefertoParser.parseAiJson(rawText, personaId: personaId);
  }
}
