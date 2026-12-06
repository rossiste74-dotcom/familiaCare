import 'package:familia_app_flu/data/models/malattia.dart';
import 'package:familia_app_flu/data/models/medicinale.dart';
import 'package:familia_app_flu/data/models/misurazione_crescita.dart';
import 'package:familia_app_flu/data/models/persona.dart';
import 'package:familia_app_flu/data/services/health_range_service.dart';
import 'package:familia_app_flu/data/services/percentile_service.dart';
import 'package:familia_app_flu/data/services/rules_service.dart';
import 'package:familia_app_flu/data/services/therapy_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Model backward compatibility', () {
    test('Persona.fromMap migrates legacy sport fields and parses dd/MM/yyyy date', () {
      final persona = Persona.fromMap({
        'id': 7,
        'nome': 'Marco',
        'dataNascita': '14/06/2018',
        'sesso': 'M',
        'sportPraticati': 'Nuoto',
        'kmOreSettimanali': '3 ore',
        'obiettiviSportivi': 'Resistenza',
        'preferenzaAllenamento': 'Corpo libero',
        'durataAllenamento': '45 min',
      });

      expect(persona.dataNascita, DateTime(2018, 6, 14));
      expect(persona.attivitaSportive.length, 1);
      expect(persona.attivitaSportive.first.sport, 'Nuoto');
      expect(persona.preferenzaAllenamento, 'Corpo libero');

      final roundTrip = Persona.fromMap(persona.toMap());
      expect(roundTrip.dataNascita, DateTime(2018, 6, 14));
      expect(roundTrip.toMap()['dataNascita'], '14/06/2018');
    });

    test('Malattia.fromMap round-trips historical date strings cleanly', () {
      final original = Malattia(
        id: 2,
        nome: 'Otite',
        dataInizio: DateTime(2026, 1, 10),
        personaId: 1,
        misurazioni: [
          MisurazioneFebbre(id: 1, malattiaId: 2, ora: DateTime(2026, 1, 10, 21, 15), valore: 38.4),
        ],
        somministrazioni: [
          SomministrazioneMedicina(
            id: 1,
            malattiaId: 2,
            ora: DateTime(2026, 1, 10, 21, 30),
            medicinaleId: 5,
            dose: '5 ml',
            frequenzaOre: 8,
          ),
        ],
      );

      final map = original.toMap();
      expect(map['dataInizio'], '10/01/2026');
      expect(map['dataFine'], isNull);

      final decoded = Malattia.fromMap(map);
      expect(decoded.inCorso, isTrue);
      expect(decoded.dataInizio, DateTime(2026, 1, 10));
      expect(decoded.misurazioni.first.ora, DateTime(2026, 1, 10, 21, 15));
      expect(decoded.somministrazioni.first.ora, DateTime(2026, 1, 10, 21, 30));
    });

    test('Medicinale.getDosePerEta selects matching age band', () {
      final med = Medicinale(
        id: 1,
        nome: 'Tachipirina',
        descrizione: 'Antipiretico',
        categoria: 'Antipiretico',
        fasceDose: [
          DoseFasciaEta(etaMin: 0, etaMax: 5, dose: '5 ml', frequenzaOre: 6),
          DoseFasciaEta(etaMin: 6, etaMax: 12, dose: '10 ml', frequenzaOre: 6),
        ],
      );
      expect(med.getDosePerEta(3)?.dose, '5 ml');
      expect(med.getDosePerEta(10)?.dose, '10 ml');
      expect(med.getDosePerEta(30), isNull);
    });
  });

  group('TherapyParser.parseWithRules', () {
    test('extracts dosage, frequency, duration, timing, interaction and schedule', () {
      final rules = RulesService.defaultRules;
      final analysis = TherapyParser.parseWithRules(
        'Tachipirina 500mg ogni 6 ore per 3 giorni dopo i pasti',
        rules,
        medicineName: 'Tachipirina',
      );

      expect(analysis.parsedInfo.any((p) => p.key == 'dosaggio' && p.value == 500 && p.unit == 'mg'), isTrue);
      expect(analysis.parsedInfo.any((p) => p.key == 'frequenza' && p.value == 'ogni 6 ore'), isTrue);
      expect(analysis.parsedInfo.any((p) => p.key == 'durata' && p.value == 3), isTrue);
      expect(analysis.parsedInfo.any((p) => p.key == 'timing'), isTrue);
      expect(analysis.warnings.isNotEmpty, isTrue);
      expect(analysis.schedules.length, 1);
      expect(analysis.schedules.first.intervalHours, 6);
      expect(analysis.schedules.first.dailyCount, 4);
    });

    test('parses conditional temperature rule and warns on short interval', () {
      final rules = RulesService.defaultRules;
      final analysis = TherapyParser.parseWithRules(
        'Antibiotico 250 mg ogni 3 ore se temperatura > 38.5',
        rules,
        medicineName: 'Antibiotico',
      );

      expect(analysis.parsedInfo.any((p) => p.key == 'condizione'), isTrue);
      expect(analysis.warnings.any((w) => w.contains('Intervallo molto breve')), isTrue);
    });
  });

  group('PercentileService & HealthRangeService', () {
    test('computes WHO percentiles within 0-216 months and returns null for adults', () {
      final p50 = PercentileService.calcolaPercentile(
        etaMesi: 24,
        valore: 12.4,
        tipo: PercentileType.peso,
        sesso: Sesso.maschio,
      );
      expect(p50, isNotNull);
      expect(p50!, inInclusiveRange(49, 51));

      final adult = PercentileService.calcolaPercentile(
        etaMesi: 300,
        valore: 70,
        tipo: PercentileType.peso,
        sesso: Sesso.maschio,
      );
      expect(adult, isNull);
    });

    test('HealthRangeService returns expected ranges and age calculation', () {
      expect(HealthRangeService.getBmiRange().min, 18.5);
      expect(HealthRangeService.getBodyWaterRange('M').max, 65);
      expect(HealthRangeService.getBodyFatRange(30, 'F').min, 21);
      final m = MisurazioneCrescita(personaId: 1, data: DateTime.now(), massaMuscolare: 36);
      expect(m.massaMuscolare, 36);
    });
  });
}
