import 'package:familia_app_flu/core/theme/app_theme.dart';
import 'package:familia_app_flu/core/utils/health.dart';
import 'package:familia_app_flu/data/models/misurazione_crescita.dart';
import 'package:familia_app_flu/data/models/persona.dart';
import 'package:familia_app_flu/data/models/referto_medico.dart';
import 'package:familia_app_flu/data/services/ai_report_parser.dart';
import 'package:familia_app_flu/features/family/persona_detail/widgets/ai_coach_dashboard.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('it', null);
  });

  const sampleStructuredJson = r'''
```json
{
  "score": 82,
  "titoloStato": "Stato forma solido",
  "sintesi": "Buon tono muscolare e base aerobica. Priorità su Vitamina D, LDL e forza gambe.",
  "priorita": [
    { "label": "Vitamina D bassa", "severity": "warning" },
    { "label": "No lattosio", "severity": "critical" },
    { "label": "Focus forza gambe", "severity": "info" }
  ],
  "metricheCorpo": [
    { "label": "BMI", "valore": "24.4", "statoLabel": "Normopeso", "severity": "ottimo" },
    { "label": "Grasso", "valore": "18.2%", "statoLabel": "Ottimale", "severity": "ok" },
    { "label": "Muscolo", "valore": "42.5%", "statoLabel": "Alto", "severity": "info" }
  ],
  "refertiAlert": [
    {
      "parametro": "Vitamina D",
      "valore": "22 ng/mL",
      "riferimento": "30 - 100 ng/mL",
      "stato": "Basso",
      "nota": "Valutare integrazione con il medico.",
      "severity": "basso"
    },
    {
      "parametro": "Colesterolo LDL",
      "valore": "138 mg/dL",
      "riferimento": "< 115 mg/dL",
      "stato": "Alto",
      "nota": "Aumentare fibre solubili e omega-3.",
      "severity": "alto"
    }
  ],
  "osservazioniCorpo": [
    "Composizione corporea equilibrata per sostenere 25 km/sett di corsa."
  ],
  "nutrizione": {
    "vincoliLabel": "Intolleranza al lattosio",
    "daPrivilegiare": [
      "Pesce azzurro 3x/sett",
      "Avena, legumi e olio EVO"
    ],
    "daLimitare": [
      "Latte vaccino e formaggi stagionati"
    ],
    "idratazioneTiming": "Almeno 2,4 L acqua al giorno."
  },
  "allenamento": {
    "titolo": "Palestra con pesi · 45 min",
    "sottotitolo": "2-3 sedute forza + 25 km corsa",
    "valutazioneAttivita": "Buon volume settimanale di corsa.",
    "blocchi": [
      {
        "fase": "1. Riscaldamento",
        "durata": "8 min",
        "descrizione": "Mobilità anche/caviglie + 4 min vogatore leggero.",
        "esercizi": []
      },
      {
        "fase": "2. Forza Gambe",
        "durata": "30 min",
        "descrizione": "Carichi controllati",
        "esercizi": [
          { "nome": "Goblet Squat manubrio", "serieRip": "3×10", "recupero": "90\"", "note": "Discesa controllata" }
        ]
      }
    ]
  }
}
```
''';

  const legacyMarkdown = '''
### 1. Analisi Attuale dello Stato Fisico
Il peso e la composizione corporea sono ben bilanciati per l'attività svolta.
- **Dieta**: preferire pesce azzurro, verdure e alimenti senza lattosio.

### 2. Analisi dell'Allenamento
Sessione da 45 minuti in palestra:
- Squat manubrio 3x10
- Stacco rumeno 3x8
''';

  group('AiReportParser', () {
    test('parses fenced JSON, normalizes severity, round-trips storage JSON and builds plain text', () {
      final report = AiReportParser.parseAiJson(
        sampleStructuredJson,
        generatedAt: DateTime(2026, 12, 6, 10, 30),
      );

      expect(report.isLegacyMarkdown, isFalse);
      expect(report.isError, isFalse);
      expect(report.score, 82);
      expect(report.titoloStato, 'Stato forma solido');
      expect(report.generatedAt, DateTime(2026, 12, 6, 10, 30));
      expect(report.priorita.length, 3);
      expect(report.metricheCorpo.first.severity, Severity.ok);
      expect(report.refertiAlert[0].severity, Severity.warning);
      expect(report.refertiAlert[1].severity, Severity.critical);
      expect(report.allenamento.blocchi.length, 2);
      expect(report.allenamento.blocchi[1].esercizi.first.serieRip, '3×10');

      final encoded = report.toStorageJson();
      final decoded = AiReportParser.tryParse(encoded);
      expect(decoded, isNotNull);
      expect(decoded!.score, 82);
      expect(decoded.nutrizione.daPrivilegiare, contains('Pesce azzurro 3x/sett'));

      final plain = decoded.toPlainText();
      expect(plain, contains('Indice forma: 82/100'));
      expect(plain, contains('Goblet Squat manubrio'));
    });

    test('clamps out-of-bounds score to 0..100', () {
      final high = AiReportParser.tryParse('{"score": 145, "titoloStato": "Top", "sintesi": "Ok"}');
      final low = AiReportParser.tryParse('{"score": -10, "titoloStato": "Basso", "sintesi": "Ok"}');
      expect(high!.score, 100);
      expect(low!.score, 0);
    });

    test('falls back cleanly to legacy Markdown report and error messages', () {
      expect(AiReportParser.tryParse(null), isNull);
      expect(AiReportParser.tryParse('   '), isNull);

      final err = AiReportParser.tryParse('Errore: Chiave API Gemini non trovata.');
      expect(err, isNotNull);
      expect(err!.isError, isTrue);

      final legacy = AiReportParser.tryParse(legacyMarkdown);
      expect(legacy, isNotNull);
      expect(legacy!.isLegacyMarkdown, isTrue);
      expect(legacy.isError, isFalse);
      expect(legacy.sintesi, contains('composizione corporea'));
      expect(legacy.legacyCorpoMarkdown, contains('Analisi Attuale dello Stato Fisico'));
      expect(legacy.legacyAllenamentoMarkdown, contains('Squat manubrio'));
      expect(legacy.toPlainText(), contains('Squat manubrio'));
    });
  });

  group('AiCoachDashboard widget', () {
    Persona makePersona({String? analisi}) => Persona(
          id: 1,
          nome: 'Marco',
          dataNascita: DateTime(1984, 5, 10),
          sesso: 'M',
          intolleranze: 'Lattosio',
          preferenzaAllenamento: 'Palestra con pesi',
          durataAllenamento: '45 min',
          ultimaAnalisiAi: analisi,
          misurazioniCrescita: [
            MisurazioneCrescita(
              personaId: 1,
              data: DateTime(2026, 12, 1),
              peso: 76,
              altezza: 176,
              bmi: 24.4,
              grassoCorporeo: 18.2,
              massaMuscolare: 42.5,
            ),
          ],
        );

    final referti = [
      RefertoMedico(
        id: 10,
        personaId: 1,
        data: DateTime(2026, 12, 2),
        titolo: 'Esami sangue',
        valori: [
          ValoreReferto(
            nome: 'Vitamina D',
            valoreNumerico: 22,
            valoreTesto: '22',
            unita: 'ng/mL',
            rangeMin: 30,
            rangeMax: 100,
            stato: StatoValoreReferto.basso,
          ),
        ],
      ),
    ];

    Future<void> pumpDashboard(
      WidgetTester tester, {
      required Persona persona,
      required VoidCallback onGenerate,
      ThemeData? theme,
      String? errorMessage,
    }) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: theme ?? AppTheme.dark(),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: AiCoachDashboard(
                persona: persona,
                referti: referti,
                loading: false,
                errorMessage: errorMessage,
                onGenerate: onGenerate,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows empty state and triggers onGenerate', (tester) async {
      var calls = 0;
      await pumpDashboard(
        tester,
        persona: makePersona(),
        onGenerate: () => calls++,
      );

      expect(find.text('Coach Dashboard AI'), findsOneWidget);
      await tester.tap(find.text('Genera analisi AI'));
      await tester.pump();
      expect(calls, 1);
    });

    testWidgets('renders Coach Dashboard in Dark mode and switches across all 3 tabs without overflow',
        (tester) async {
      final storage = AiReportParser.parseAiJson(
        sampleStructuredJson,
        generatedAt: DateTime(2026, 12, 6),
      ).toStorageJson();

      await pumpDashboard(
        tester,
        persona: makePersona(analisi: storage),
        onGenerate: () {},
        theme: AppTheme.dark(),
      );

      expect(find.text('82'), findsOneWidget);
      expect(find.text('Vitamina D bassa'), findsOneWidget);
      expect(find.text('24.4'), findsOneWidget);
      expect(find.text('Referti da monitorare'), findsOneWidget);
      expect(find.text('Vitamina D · 22 ng/mL'), findsOneWidget);

      await tester.tap(find.text('Nutrizione'));
      await tester.pumpAndSettle();
      expect(find.text('Da privilegiare'), findsOneWidget);
      expect(find.text('Da limitare'), findsOneWidget);
      expect(find.text('Idratazione & Timing'), findsOneWidget);

      await tester.tap(find.text('Allenamento'));
      await tester.pumpAndSettle();
      expect(find.text('Palestra con pesi · 45 min'), findsOneWidget);
      expect(find.text('2. Forza Gambe'), findsOneWidget);
      expect(find.text('Goblet Squat manubrio'), findsOneWidget);
      expect(find.text('3×10'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders Coach Dashboard in Light mode and handles legacy Markdown safely',
        (tester) async {
      await pumpDashboard(
        tester,
        persona: makePersona(analisi: legacyMarkdown),
        onGenerate: () {},
        theme: AppTheme.light(),
      );

      expect(find.text('REPORT TESTUALE'), findsNothing);
      expect(find.text('Report testuale'), findsOneWidget);
      expect(find.text('Referti da monitorare'), findsOneWidget);

      await tester.tap(find.text('Nutrizione'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Rigenera'), findsWidgets);

      await tester.tap(find.text('Allenamento'));
      await tester.pumpAndSettle();
      expect(find.text('Struttura'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
