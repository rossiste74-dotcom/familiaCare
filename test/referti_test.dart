import 'package:familia_app_flu/core/utils/health.dart';
import 'package:familia_app_flu/data/models/referto_medico.dart';
import 'package:familia_app_flu/data/services/referto_parser.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
