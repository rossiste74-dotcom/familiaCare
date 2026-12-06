import 'package:familia_app_flu/core/utils/app_dates.dart';
import 'package:familia_app_flu/core/utils/health.dart';
import 'package:familia_app_flu/data/models/malattia.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('it', null);
  });

  group('AppDates', () {
    test('parses dd/MM/yyyy, dd/MM/yyyy HH:mm and ISO-8601', () {
      expect(AppDates.tryParse('15/03/2020'), DateTime(2020, 3, 15));
      expect(AppDates.tryParse('15/03/2020 14:30'), DateTime(2020, 3, 15, 14, 30));
      expect(AppDates.tryParse('2020-03-15T14:30:00.000'), DateTime(2020, 3, 15, 14, 30));
      expect(AppDates.tryParse(''), isNull);
      expect(AppDates.tryParse(null), isNull);
      expect(AppDates.tryParse('not-a-date'), isNull);
    });

    test('serializes back to historical storage format', () {
      final d = DateTime(2024, 11, 5, 9, 7);
      expect(AppDates.toStorageDate(d), '05/11/2024');
      expect(AppDates.toStorageDateTime(d), '05/11/2024 09:07');
    });

    test('calculates age in years, months and readable label', () {
      final birth = DateTime(2020, 5, 20);
      expect(AppDates.ageYears(birth, at: DateTime(2025, 5, 19)), 4);
      expect(AppDates.ageYears(birth, at: DateTime(2025, 5, 20)), 5);
      expect(AppDates.ageMonths(birth, at: DateTime(2021, 1, 20)), 8);
      expect(AppDates.ageLabel(DateTime(2024, 1, 1), at: DateTime(2024, 9, 1)), '8 mesi');
      expect(AppDates.ageLabel(birth, at: DateTime(2025, 6, 1)), '5 anni');
    });

    test('formats relative future and past durations', () {
      final now = DateTime(2026, 4, 1, 12, 0);
      expect(AppDates.relative(now.add(const Duration(hours: 2, minutes: 15)), now: now), 'tra 2h 15m');
      expect(AppDates.relative(now.add(const Duration(minutes: 25)), now: now), 'tra 25m');
      expect(AppDates.relative(now.subtract(const Duration(hours: 1, minutes: 10)), now: now), '1h 10m fa');
    });
  });

  group('Fever & MalattiaHealthX', () {
    test('maps fever thresholds to Severity and labels', () {
      expect(Fever.severityOf(null), Severity.info);
      expect(Fever.severityOf(36.8), Severity.ok);
      expect(Fever.severityOf(37.5), Severity.warning);
      expect(Fever.severityOf(38.0), Severity.warning);
      expect(Fever.severityOf(38.5), Severity.critical);
      expect(Fever.isHigh(37.9), isFalse);
      expect(Fever.isHigh(38.0), isTrue);
      expect(Fever.label(38.6), 'Febbre alta');
      expect(Fever.label(38.1), 'Febbre');
      expect(Fever.label(37.6), 'Febbricola');
      expect(Fever.label(36.6), 'Normale');
    });

    test('sorts measurements and computes trend, max and duration', () {
      final m = Malattia(
        id: 1,
        nome: 'Influenza',
        dataInizio: DateTime(2026, 2, 1),
        dataFine: DateTime(2026, 2, 3),
        personaId: 10,
        misurazioni: [
          MisurazioneFebbre(malattiaId: 1, ora: DateTime(2026, 2, 1, 18, 0), valore: 38.8),
          MisurazioneFebbre(malattiaId: 1, ora: DateTime(2026, 2, 1, 10, 0), valore: 37.9),
          MisurazioneFebbre(malattiaId: 1, ora: DateTime(2026, 2, 2, 8, 0), valore: 37.4),
        ],
      );

      expect(m.inCorso, isFalse);
      expect(m.durataGiorni, 3);
      expect(m.ultimaTemperatura, 37.4);
      expect(m.temperaturaMassima, 38.8);
      expect(m.trend, Trend.down);
    });
  });
}
