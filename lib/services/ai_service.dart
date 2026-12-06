import 'dart:typed_data';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/persona.dart';
import '../models/misurazione_crescita.dart';
import 'package:intl/intl.dart';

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
        print('Fallback: Modello $modelName fallito, provo il successivo. Errore: $e');
        continue;
      }
    }
    
    throw lastError ?? Exception('Impossibile generare contenuto con i modelli disponibili.');
  }

  Future<String> analizzaSalute(Persona persona, List<MisurazioneCrescita> misurazioni) async {
    if (_apiKey.isEmpty) {
      return 'Errore: Chiave API Gemini non trovata. Assicurati di aver configurato il file .env.local e di avviare l\'app con: flutter run --dart-define-from-file=.env.local';
    }

    final ultimaMisurazione = misurazioni.isNotEmpty ? misurazioni.last : null;
    
    String attivitaString = persona.attivitaSportive.isEmpty 
        ? 'Nessuna attività registrata' 
        : persona.attivitaSportive.map((a) => "- ${a.sport} (${a.kmOreSettimanali}): Obiettivo ${a.obiettivi}").join('\n');
    
    String prompt = '''
Analizza i dati sulla salute di questa persona e fornisci consigli personalizzati per uno stile di vita sano, dieta e attività fisica.
Considera anche eventuali allergie e intolleranze.
Data Odierna: ${DateFormat('dd/MM/yyyy').format(DateTime.now())}

Dati Persona:
- Nome: ${persona.nome}
- Data di Nascita: ${persona.dataNascita}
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

Fornisci la risposta in formato testuale Markdown, divisa nettamente in due macro-sezioni:

### 1. Analisi Attuale dello Stato Fisico
In questa sezione analizza i parametri corporei (peso, BMI, massa grassa/muscolare/ossea) e fornisci consigli legati alla dieta (tenendo in considerazione allergie e intolleranze) e al benessere generale.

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

    final prompt = '''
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
}
