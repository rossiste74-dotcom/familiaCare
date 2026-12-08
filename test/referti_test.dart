import 'dart:typed_data';
import 'package:familia_app_flu/core/theme/app_theme.dart';
import 'package:familia_app_flu/core/utils/health.dart';
import 'package:familia_app_flu/data/app_store.dart';
import 'package:familia_app_flu/data/models/referto_file_input.dart';
import 'package:familia_app_flu/data/models/referto_medico.dart';
import 'package:familia_app_flu/data/services/ai_service.dart';
import 'package:familia_app_flu/data/services/referto_parser.dart';
import 'package:familia_app_flu/features/reports/referto_scan_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'app_store_test.dart' show InMemoryDatabaseService, StubReminderService;

void main() {
  group('ValoreReferto', () {
    test('normalizes Italian lab synonyms and fallback slugs', () {
      expect(ValoreReferto.normalizeKey('Glucosio'), 'glicemia');
      expect(ValoreReferto.normalizeKey('Glicemia basale'), 'glicemia');
      expect(ValoreReferto.normalizeKey('Colesterolo Tot.'), 'colesterolo_totale');
      expect(ValoreReferto.normalizeKey('AST (GOT)'), 'ast_got');
      expect(ValoreReferto.normalizeKey('25-OH Vitamina D'), 'vitamina_d');
      expect(ValoreReferto.normalizeKey('Bilirubina Diretta'), 'bilirubina_diretta');
    });

    test('computes status against min/max bounds and qualitative fallback', () {
      expect(
        ValoreReferto.computeStato(valore: 85, min: 70, max: 100),
        StatoValoreReferto.normale,
      );
      expect(
        ValoreReferto.computeStato(valore: 65, min: 70, max: 100),
        StatoValoreReferto.basso,
      );
      expect(
        ValoreReferto.computeStato(valore: 215, max: 200),
        StatoValoreReferto.alto,
      );
      expect(
        ValoreReferto.computeStato(
          valore: null,
          fallback: StatoValoreReferto.anomalo,
        ),
        StatoValoreReferto.anomalo,
      );
    });
  });

  group('RefertoParser.parseAiJson', () {
    test('parses fenced markdown JSON, comma decimals and rangeTesto', () {
      const raw = '''
```json
{
  "titolo": "Esami del sangue",
  "data": "14/10/2026",
  "laboratorio": "Centro Analisi Roma",
  "note": "Prelievo a digiuno",
  "valori": [
    {
      "nome": "Glucosio",
      "valoreNumerico": "92,5",
      "valoreTesto": "92,5",
      "unita": "mg/dL",
      "rangeTesto": "70,0 - 100,0",
      "categoria": "Metabolismo",
      "stato": "normale"
    },
    {
      "nome": "Colesterolo Totale",
      "valoreNumerico": 225,
      "unita": "mg/dL",
      "rangeTesto": "< 200",
      "categoria": "Lipidi"
    },
    {
      "nome": "Proteine urine",
      "valoreNumerico": null,
      "valoreTesto": "Assenti",
      "categoria": "Urine",
      "stato": "normale"
    }
  ]
}
```
''';

      final referto = RefertoParser.parseAiJson(raw, personaId: 3);
      expect(referto.personaId, 3);
      expect(referto.titolo, 'Esami del sangue');
      expect(referto.data, DateTime(2026, 10, 14));
      expect(referto.laboratorio, 'Centro Analisi Roma');
      expect(referto.valori.length, 3);

      final glicemia = referto.valori[0];
      expect(glicemia.chiave, 'glicemia');
      expect(glicemia.valoreNumerico, 92.5);
      expect(glicemia.rangeMin, 70.0);
      expect(glicemia.rangeMax, 100.0);
      expect(glicemia.stato, StatoValoreReferto.normale);

      final col = referto.valori[1];
      expect(col.chiave, 'colesterolo_totale');
      expect(col.rangeMax, 200.0);
      expect(col.stato, StatoValoreReferto.alto);

      final prot = referto.valori[2];
      expect(prot.valoreNumerico, isNull);
      expect(prot.valoreTesto, 'Assenti');
      expect(prot.stato, StatoValoreReferto.normale);
    });

    test('parses ISO dates and throws FormatException on invalid JSON', () {
      const isoJson = '{"titolo": "Checkup", "data": "2026-05-01", "valori": []}';
      final r = RefertoParser.parseAiJson(isoJson, personaId: 1);
      expect(r.data, DateTime(2026, 5, 1));

      expect(
        () => RefertoParser.parseAiJson('Nessun json qui', personaId: 1),
        throwsFormatException,
      );
    });
  });

  group('aggregaParametri', () {
    test('merges synonyms chronologically, computes trend and sorts out-of-range first', () {
      final rOld = RefertoMedico(
        id: 1,
        personaId: 1,
        data: DateTime(2026, 1, 10),
        titolo: 'Controllo Gennaio',
        valori: [
          ValoreReferto(
            nome: 'Glucosio',
            valoreNumerico: 88,
            valoreTesto: '88',
            unita: 'mg/dL',
            rangeMin: 70,
            rangeMax: 100,
            categoria: 'Metabolismo',
            stato: StatoValoreReferto.normale,
          ),
          ValoreReferto(
            nome: 'TSH',
            valoreNumerico: 4.8,
            valoreTesto: '4.8',
            unita: 'mUI/L',
            rangeMin: 0.4,
            rangeMax: 4.0,
            categoria: 'Tiroide',
            stato: StatoValoreReferto.alto,
          ),
        ],
      );

      final rNew = RefertoMedico(
        id: 2,
        personaId: 1,
        data: DateTime(2026, 6, 15),
        titolo: 'Controllo Giugno',
        valori: [
          ValoreReferto(
            nome: 'Glicemia basale',
            valoreNumerico: 96,
            valoreTesto: '96',
            unita: 'mg/dL',
            rangeMin: 70,
            rangeMax: 100,
            categoria: 'Metabolismo',
            stato: StatoValoreReferto.normale,
          ),
        ],
      );

      final params = aggregaParametri([rNew, rOld]);
      expect(params.length, 2);

      // Fuori range prima (TSH alto)
      expect(params.first.chiave, 'tsh');
      expect(params.first.trend, Trend.none);

      // Glicemia aggregata da Glucosio + Glicemia basale
      final glic = params[1];
      expect(glic.chiave, 'glicemia');
      expect(glic.nome, 'Glicemia basale');
      expect(glic.punti.length, 2);
      expect(glic.punti.first.data, DateTime(2026, 1, 10));
      expect(glic.punti.last.data, DateTime(2026, 6, 15));
      expect(glic.trend, Trend.up);
    });
  });

  group('RefertoFileInput', () {
    test('detects MIME types from extensions and magic bytes', () {
      final pdfByExt = RefertoFileInput(
        nome: 'analisi_2026.PDF',
        bytes: Uint8List.fromList([1, 2, 3, 4]),
      );
      expect(pdfByExt.mimeType, 'application/pdf');
      expect(pdfByExt.isPdf, isTrue);
      expect(pdfByExt.isImage, isFalse);

      final pngByExt = RefertoFileInput(
        nome: 'pagina1.png',
        bytes: Uint8List.fromList([1, 2, 3, 4]),
      );
      expect(pngByExt.mimeType, 'image/png');
      expect(pngByExt.isImage, isTrue);

      final pdfByMagic = RefertoFileInput(
        nome: 'documento_senza_estensione',
        bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D]),
      );
      expect(pdfByMagic.mimeType, 'application/pdf');

      final pngByMagic = RefertoFileInput(
        nome: 'scan',
        bytes: Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D]),
      );
      expect(pngByMagic.mimeType, 'image/png');

      final fallbackJpeg = RefertoFileInput(
        nome: 'sconosciuto',
        bytes: Uint8List.fromList([0x00, 0x01, 0x02, 0x03]),
      );
      expect(fallbackJpeg.mimeType, 'image/jpeg');
    });
  });

  group('AiService.analizzaRefertiBatch', () {
    test('processes mixed PDF and image files, isolates errors and respects cancellation', () async {
      final started = <String>[];
      final done = <String>[];

      final ai = AiService(
        refertoAnalyzer: (files, personaId) async {
          final f = files.single;
          if (f.nome.contains('corrotto')) {
            throw const FormatException('PDF illeggibile');
          }
          return RefertoMedico(
            personaId: personaId,
            data: DateTime(2026, 5, 10),
            titolo: 'Referto ${f.nome}',
            valori: [
              ValoreReferto(
                nome: 'Glicemia',
                valoreNumerico: 90,
                valoreTesto: '90',
                unita: 'mg/dL',
                stato: StatoValoreReferto.normale,
              ),
            ],
          );
        },
      );

      final files = [
        RefertoFileInput(nome: 'sangue.pdf', bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46])),
        RefertoFileInput(nome: 'corrotto.pdf', bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46])),
        RefertoFileInput(nome: 'urine.png', bytes: Uint8List.fromList([0x89, 0x50, 0x4E, 0x47])),
      ];

      final results = await ai.analizzaRefertiBatch(
        files,
        personaId: 7,
        onItemStart: (_, f) => started.add(f.nome),
        onItemDone: (r) => done.add('${r.file.nome}:${r.isSuccess}'),
      );

      expect(started, ['sangue.pdf', 'corrotto.pdf', 'urine.png']);
      expect(done, ['sangue.pdf:true', 'corrotto.pdf:false', 'urine.png:true']);
      expect(results.length, 3);
      expect(results[0].isSuccess, isTrue);
      expect(results[0].referto!.titolo, 'Referto sangue.pdf');
      expect(results[1].isSuccess, isFalse);
      expect(results[1].error, isA<FormatException>());
      expect(results[2].isSuccess, isTrue);

      // Verifica cancellazione anticipata
      var processedCount = 0;
      final partial = await ai.analizzaRefertiBatch(
        files,
        personaId: 7,
        onItemDone: (_) => processedCount++,
        isCancelled: () => processedCount >= 1,
      );
      expect(partial.length, 1);
    });
  });

  group('RefertoScanScreen batch flow', () {
    testWidgets('selects multiple PDF/image files, runs batch AI with retry, and saves all', (tester) async {
      final db = InMemoryDatabaseService();
      final store = AppStore(db: db, reminders: StubReminderService());
      await store.load();

      var secondFileAttempts = 0;
      final fakeAi = AiService(
        refertoAnalyzer: (files, personaId) async {
          final f = files.single;
          if (f.nome == 'tiroide.png') {
            secondFileAttempts++;
            if (secondFileAttempts == 1) {
              throw Exception('Timeout temporaneo');
            }
          }
          return RefertoMedico(
            personaId: personaId,
            data: DateTime(2026, 6, 1),
            titolo: f.isPdf ? 'Esami Sangue PDF' : 'Pannello Tiroide',
            valori: [
              ValoreReferto(
                nome: f.isPdf ? 'Glicemia' : 'TSH',
                valoreNumerico: f.isPdf ? 92 : 2.1,
                valoreTesto: f.isPdf ? '92' : '2.1',
                unita: f.isPdf ? 'mg/dL' : 'mUI/L',
                stato: StatoValoreReferto.normale,
              ),
            ],
          );
        },
      );

      final validPng1x1 = Uint8List.fromList([
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
        0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
        0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
        0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
        0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
        0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
        0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
        0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
        0x42, 0x60, 0x82,
      ]);

      final pickedFiles = [
        RefertoFileInput(
          nome: 'esami_sangue.pdf',
          bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D]),
        ),
        RefertoFileInput(
          nome: 'tiroide.png',
          bytes: validPng1x1,
        ),
      ];

      await tester.pumpWidget(
        ChangeNotifierProvider<AppStore>.value(
          value: store,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: RefertoScanScreen(
              personaId: 1,
              aiService: fakeAi,
              onPickFiles: () async => pickedFiles,
            ),
          ),
        ),
      );

      // Seleziona più file (PDF + immagine)
      await tester.tap(find.text('Seleziona file (Immagini o PDF)'));
      await tester.pumpAndSettle();

      // Passa automaticamente alla modalità Batch
      expect(find.text('Batch (1 per file)'), findsOneWidget);
      expect(find.text('Elabora batch con AI (2 file)'), findsOneWidget);
      expect(find.text('Coda batch AI'), findsOneWidget);

      // Avvia elaborazione batch
      await tester.tap(find.text('Elabora batch con AI (2 file)'));
      await tester.pumpAndSettle();

      // Primo completato, secondo in errore
      expect(find.text('Esami Sangue PDF'), findsOneWidget);
      expect(find.text('Errore'), findsOneWidget);
      expect(find.text('Salva tutti i referti (1)'), findsOneWidget);

      // Riprova il file fallito
      await tester.ensureVisible(find.byTooltip('Riprova analisi'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Riprova analisi'));
      await tester.pumpAndSettle();

      expect(find.text('Pannello Tiroide'), findsOneWidget);
      expect(find.text('Salva tutti i referti (2)'), findsOneWidget);

      // Salva tutti i referti nel batch
      await tester.ensureVisible(find.text('Salva tutti i referti (2)'));
      await tester.tap(find.text('Salva tutti i referti (2)'));
      await tester.pumpAndSettle();

      final saved = store.refertiDi(1);
      expect(saved.length, 2);
      expect(saved.map((r) => r.titolo), containsAll(['Esami Sangue PDF', 'Pannello Tiroide']));
    });
  });
}
