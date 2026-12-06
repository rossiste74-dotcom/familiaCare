import 'package:familia_app_flu/core/theme/theme_controller.dart';
import 'package:familia_app_flu/core/utils/health.dart';
import 'package:familia_app_flu/data/app_store.dart';
import 'package:familia_app_flu/data/models/attivita_sportiva.dart';
import 'package:familia_app_flu/data/models/malattia.dart';
import 'package:familia_app_flu/data/models/medicinale.dart';
import 'package:familia_app_flu/data/models/misurazione_crescita.dart';
import 'package:familia_app_flu/data/models/persona.dart';
import 'package:familia_app_flu/data/models/referto_medico.dart';
import 'package:familia_app_flu/features/reports/parametro_history_screen.dart';
import 'package:familia_app_flu/features/today/models/member_dashboard_stats.dart';
import 'package:familia_app_flu/features/today/today_screen.dart';
import 'package:familia_app_flu/features/today/widgets/family_kpi_strip.dart';
import 'package:familia_app_flu/features/today/widgets/family_member_card.dart';
import 'package:familia_app_flu/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_store_test.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('it', null);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('MemberDashboardStats & FamilyOverviewStats unit tests', () {
    test('Adulto con composizione, referti misti, sport/AI e malattie concluse', () {
      final now = DateTime(2026, 6, 15, 12, 0);
      final adulto = Persona(
        id: 1,
        nome: 'Marco',
        dataNascita: DateTime(1987, 3, 10),
        sesso: 'M',
        attivitaSportive: [
          AttivitaSportiva(sport: 'Corsa', kmOreSettimanali: '25 km/sett', obiettivi: 'Mezza'),
        ],
        preferenzaAllenamento: 'Corpo libero',
        durataAllenamento: '45 min',
        ultimaAnalisiAi: 'Buono stato di forma.',
        misurazioniCrescita: [
          MisurazioneCrescita(
            id: 1,
            personaId: 1,
            data: DateTime(2026, 5, 1),
            peso: 75.0,
            altezza: 178.0,
            bmi: 23.7,
          ),
          MisurazioneCrescita(
            id: 2,
            personaId: 1,
            data: DateTime(2026, 6, 1),
            peso: 74.2,
            altezza: 178.0,
            bmi: 23.4,
            grassoCorporeo: 15.0,
            acquaCorporea: 58.0,
            massaMuscolare: 40.0,
            massaOssea: 3.1,
          ),
        ],
      );

      final malattie = [
        Malattia(
          id: 10,
          nome: 'Influenza',
          dataInizio: DateTime(2026, 5, 25),
          dataFine: DateTime(2026, 5, 31),
          personaId: 1,
        ),
        Malattia(
          id: 11,
          nome: 'Raffreddore',
          dataInizio: DateTime(2026, 1, 10),
          dataFine: DateTime(2026, 1, 13),
          personaId: 1,
        ),
      ];

      final referti = [
        RefertoMedico(
          id: 20,
          personaId: 1,
          data: DateTime(2026, 6, 3),
          titolo: 'Esami completi',
          valori: [
            ValoreReferto(
              nome: 'Glicemia',
              valoreNumerico: 91,
              valoreTesto: '91',
              unita: 'mg/dL',
              rangeMin: 70,
              rangeMax: 100,
              categoria: 'Metabolismo',
              stato: StatoValoreReferto.normale,
            ),
            ValoreReferto(
              nome: 'Vitamina D',
              valoreNumerico: 18,
              valoreTesto: '18',
              unita: 'ng/mL',
              rangeMin: 30,
              rangeMax: 100,
              categoria: 'Vitamine',
              stato: StatoValoreReferto.basso,
            ),
          ],
        ),
      ];

      final stats = MemberDashboardStats.fromData(
        persona: adulto,
        malattie: malattie,
        referti: referti,
        prossimeDosi: const [],
        severity: Severity.ok,
        now: now,
      );

      expect(stats.isMinore, isFalse);
      expect(stats.deltaPeso, closeTo(-0.8, 0.001));
      expect(stats.bmiSeverity, Severity.ok);
      expect(stats.hasComposizione, isTrue);
      expect(stats.hasSegmentedComposition, isTrue);
      expect(stats.parametriFuoriRange.length, 1);
      expect(stats.parametriNellaNorma, 1);
      expect(stats.percentualeNorma, closeTo(0.5, 0.001));
      expect(stats.hasSport, isTrue);
      expect(stats.hasAiAnalysis, isTrue);
      expect(stats.giorniSano, 15);
      expect(stats.episodiUltimi12Mesi, 2);
      expect(stats.episodiPerMese.length, 12);
      expect(
        stats.episodiPerMese.fold<int>(0, (sum, b) => sum + b.count),
        2,
      );
      expect(stats.compactSparkline?.kind, CompactSparklineKind.peso);
      expect(stats.defaultExpandedTab, MemberChartTab.referti);
    });

    test('Minore con misure altezza/peso calcola percentili OMS e sparkline altezza', () {
      final now = DateTime(2026, 6, 15);
      final minore = Persona(
        id: 2,
        nome: 'Sofia',
        dataNascita: DateTime(2020, 6, 15),
        sesso: 'F',
        misurazioniCrescita: [
          MisurazioneCrescita(
            id: 3,
            personaId: 2,
            data: DateTime(2026, 1, 10),
            peso: 20.0,
            altezza: 114.0,
          ),
          MisurazioneCrescita(
            id: 4,
            personaId: 2,
            data: DateTime(2026, 6, 1),
            peso: 21.5,
            altezza: 118.0,
          ),
        ],
      );

      final stats = MemberDashboardStats.fromData(
        persona: minore,
        malattie: const [],
        referti: const [],
        prossimeDosi: const [],
        severity: Severity.ok,
        now: now,
      );

      expect(stats.isMinore, isTrue);
      expect(stats.percentileAltezza, isNotNull);
      expect(stats.percentilePeso, isNotNull);
      expect(stats.bmiSeverity, isNull);
      expect(stats.compactSparkline?.kind, CompactSparklineKind.altezza);
      expect(stats.deltaAltezza, closeTo(4.0, 0.001));
    });

    test('Malattia attiva con febbre alta e somministrazione prioritizza tab salute e sparkline febbre', () {
      final now = DateTime(2026, 6, 15, 16, 0);
      final persona = Persona(
        id: 3,
        nome: 'Leo',
        dataNascita: DateTime(2021, 2, 1),
        sesso: 'M',
      );
      final med = Medicinale(
        id: 5,
        nome: 'Tachipirina',
        descrizione: 'Sciroppo',
        categoria: 'Antipiretico',
      );
      final mal = Malattia(
        id: 6,
        nome: 'Otite',
        dataInizio: DateTime(2026, 6, 14),
        personaId: 3,
        misurazioni: [
          MisurazioneFebbre(id: 1, malattiaId: 6, ora: now.subtract(const Duration(hours: 4)), valore: 37.8),
          MisurazioneFebbre(id: 2, malattiaId: 6, ora: now.subtract(const Duration(hours: 1)), valore: 38.8),
        ],
      );
      final dose = ProssimaDose(
        malattia: mal,
        medicinale: med,
        ora: now.add(const Duration(hours: 2)),
        dose: '5 ml',
      );

      final stats = MemberDashboardStats.fromData(
        persona: persona,
        malattie: [mal],
        referti: const [],
        prossimeDosi: [dose],
        severity: Severity.critical,
        ultimaTemperatura: 38.8,
        now: now,
      );

      expect(stats.defaultExpandedTab, MemberChartTab.salute);
      expect(stats.prossimaDose, isNotNull);
      expect(stats.compactSparkline?.kind, CompactSparklineKind.febbre);
      expect(stats.serieFebbre.length, 2);
      expect(stats.giorniSano, isNull);
    });

    test('Persona vuota non genera errori e restituisce valori sicuri', () {
      final now = DateTime(2026, 6, 15);
      final vuota = Persona(
        id: 4,
        nome: 'Anna',
        dataNascita: DateTime(1992, 8, 20),
      );

      final stats = MemberDashboardStats.fromData(
        persona: vuota,
        malattie: const [],
        referti: const [],
        prossimeDosi: const [],
        severity: Severity.ok,
        now: now,
      );

      expect(stats.peso, isNull);
      expect(stats.bmi, isNull);
      expect(stats.referti, isEmpty);
      expect(stats.episodiPerMese.length, 12);
      expect(stats.compactSparkline, isNull);
      expect(stats.giorniSano, isNull);
      expect(stats.defaultExpandedTab, MemberChartTab.salute);
    });

    test('FamilyOverviewStats aggrega correttamente stato famiglia, referti e dosi', () async {
      final db = InMemoryDatabaseService();
      final reminders = StubReminderService();
      final store = AppStore(db: db, reminders: reminders);

      final p1 = await store.addPersona(
        Persona(nome: 'Marco', dataNascita: DateTime(1988, 1, 1), sesso: 'M'),
      );
      final p2 = await store.addPersona(
        Persona(nome: 'Sofia', dataNascita: DateTime(2020, 1, 1), sesso: 'F'),
      );
      final medId = await store.addMedicinale(
        Medicinale(nome: 'Nurofen', descrizione: 'Sciroppo', categoria: 'Antipiretico'),
      );
      final malId = await store.addMalattia(
        Malattia(nome: 'Febbre', dataInizio: DateTime.now(), personaId: p2),
      );
      await store.addMisurazioneFebbre(malId, 38.6);
      await store.addSomministrazione(
        SomministrazioneMedicina(
          malattiaId: malId,
          ora: DateTime.now().subtract(const Duration(hours: 4)),
          medicinaleId: medId,
          dose: '5 ml',
          frequenzaOre: 6,
        ),
      );
      await store.addReferto(
        RefertoMedico(
          personaId: p1,
          data: DateTime(2026, 5, 1),
          titolo: 'Analisi',
          valori: [
            ValoreReferto(
              nome: 'Ferro',
              valoreNumerico: 40,
              valoreTesto: '40',
              rangeMin: 60,
              rangeMax: 160,
              stato: StatoValoreReferto.basso,
            ),
          ],
        ),
      );
      await store.load();

      final overview = FamilyOverviewStats.fromStore(store);
      expect(overview.totalePersone, 2);
      expect(overview.personeInCura, 1);
      expect(overview.inSalute, 1);
      expect(overview.febbreAltaCount, 1);
      expect(overview.parametriFuoriRangeTotali, 1);
      expect(overview.refertiTotali, 1);
      expect(overview.prossimaDoseImminente, isNotNull);
    });
  });

  group('TodayScreen & FamilyMemberCard widget tests', () {
    Future<AppStore> buildSeededFamilyStore() async {
      final db = InMemoryDatabaseService();
      final reminders = StubReminderService();
      final store = AppStore(db: db, reminders: reminders);

      final marcoId = await store.addPersona(
        Persona(
          nome: 'Marco',
          dataNascita: DateTime(1987, 3, 10),
          sesso: 'M',
          allergie: 'Pollini',
          attivitaSportive: [
            AttivitaSportiva(sport: 'Corsa', kmOreSettimanali: '25 km/sett', obiettivi: '10k'),
          ],
          preferenzaAllenamento: 'Corpo libero',
          durataAllenamento: '45 min',
          ultimaAnalisiAi: 'Ottimo recupero.',
        ),
      );
      await store.addMisurazioneCrescita(
        MisurazioneCrescita(
          personaId: marcoId,
          data: DateTime(2026, 4, 1),
          peso: 75.0,
          altezza: 178.0,
          bmi: 23.7,
        ),
      );
      await store.addMisurazioneCrescita(
        MisurazioneCrescita(
          personaId: marcoId,
          data: DateTime(2026, 5, 10),
          peso: 74.2,
          altezza: 178.0,
          bmi: 23.4,
          grassoCorporeo: 15.0,
          acquaCorporea: 58.0,
          massaMuscolare: 40.0,
        ),
      );
      await store.addReferto(
        RefertoMedico(
          personaId: marcoId,
          data: DateTime(2026, 5, 20),
          titolo: 'Esami sangue',
          valori: [
            ValoreReferto(
              nome: 'Vitamina D',
              valoreNumerico: 18,
              valoreTesto: '18',
              unita: 'ng/mL',
              rangeMin: 30,
              rangeMax: 100,
              categoria: 'Vitamine',
              stato: StatoValoreReferto.basso,
            ),
            ValoreReferto(
              nome: 'Glicemia',
              valoreNumerico: 90,
              valoreTesto: '90',
              unita: 'mg/dL',
              rangeMin: 70,
              rangeMax: 100,
              categoria: 'Metabolismo',
              stato: StatoValoreReferto.normale,
            ),
          ],
        ),
      );

      final sofiaId = await store.addPersona(
        Persona(
          nome: 'Sofia',
          dataNascita: DateTime(2020, 4, 10),
          sesso: 'F',
        ),
      );
      await store.addMisurazioneCrescita(
        MisurazioneCrescita(
          personaId: sofiaId,
          data: DateTime(2026, 1, 15),
          peso: 19.5,
          altezza: 112.0,
        ),
      );
      await store.addMisurazioneCrescita(
        MisurazioneCrescita(
          personaId: sofiaId,
          data: DateTime(2026, 5, 15),
          peso: 20.6,
          altezza: 116.0,
        ),
      );

      await store.load();
      return store;
    }

    testWidgets('Renderizza KPI strip, card adulto e minore, espande i 4 tab, apre storico referto e azioni rapide + dark mode',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final store = await buildSeededFamilyStore();
      final themeCtrl = ThemeController();

      await tester.pumpWidget(
        MyApp(
          store: store,
          themeController: themeCtrl,
          homeOverride: Scaffold(
            body: SafeArea(
              child: TodayScreen(onNavigateTab: (_) {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FamilyKpiStrip), findsOneWidget);
      expect(find.byType(FamilyMemberCard), findsNWidgets(2));
      expect(find.text('2/2 OK'), findsOneWidget);
      expect(find.text('Marco'), findsOneWidget);
      expect(find.text('Sofia'), findsOneWidget);

      final marcoCard = find.byType(FamilyMemberCard).first;
      final sofiaCard = find.byType(FamilyMemberCard).last;

      // Espande la card di Marco tramite il toggle 'Grafici'
      await tester.tap(find.descendant(of: marcoCard, matching: find.text('Grafici')));
      await tester.pumpAndSettle();

      // Verifica presenza dei 4 tab nella card di Marco
      expect(find.descendant(of: marcoCard, matching: find.text('Trend')), findsOneWidget);
      expect(find.descendant(of: marcoCard, matching: find.text('Corpo')), findsOneWidget);
      expect(find.descendant(of: marcoCard, matching: find.text('Referti')), findsWidgets);
      expect(find.descendant(of: marcoCard, matching: find.text('Salute')), findsOneWidget);

      // Default tab è Referti (perché Vitamina D è fuori range): tap su Vitamina D apre ParametroHistoryScreen
      final vitD = find.descendant(of: marcoCard, matching: find.text('Vitamina D'));
      await tester.ensureVisible(vitD);
      await tester.tap(vitD);
      await tester.pumpAndSettle();
      expect(find.byType(ParametroHistoryScreen), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Passa agli altri tab di Marco: Trend, Corpo, Salute
      final trendTab = find.descendant(of: marcoCard, matching: find.text('Trend'));
      await tester.ensureVisible(trendTab);
      await tester.tap(trendTab);
      await tester.pumpAndSettle();
      expect(find.descendant(of: marcoCard, matching: find.text('2 misure')), findsOneWidget);

      await tester.tap(find.descendant(of: marcoCard, matching: find.text('Corpo')));
      await tester.pumpAndSettle();
      expect(find.descendant(of: marcoCard, matching: find.text('Massa grassa')), findsOneWidget);

      await tester.tap(find.descendant(of: marcoCard, matching: find.text('Salute')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: marcoCard, matching: find.text('Episodi ultimi 12 mesi')),
        findsOneWidget,
      );

      // Chiudi card Marco e verifica la card minore Sofia con tab OMS
      final closeMarco = find.descendant(of: marcoCard, matching: find.text('Grafici'));
      await tester.ensureVisible(closeMarco);
      await tester.tap(closeMarco);
      await tester.pumpAndSettle();

      final openSofia = find.descendant(of: sofiaCard, matching: find.text('Grafici'));
      await tester.ensureVisible(openSofia);
      await tester.tap(openSofia);
      await tester.pumpAndSettle();

      final omsTab = find.descendant(of: sofiaCard, matching: find.text('OMS'));
      await tester.ensureVisible(omsTab);
      await tester.tap(omsTab);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: sofiaCard, matching: find.textContaining('Percentili OMS')),
        findsOneWidget,
      );

      // Apri azioni rapide sulla card di Marco
      final quickBtn = find.byTooltip('Azioni rapide per Marco');
      await tester.ensureVisible(quickBtn);
      await tester.tap(quickBtn);
      await tester.pumpAndSettle();

      expect(find.text('Azioni per Marco'), findsOneWidget);
      expect(find.text('Scansiona referto'), findsOneWidget);

      // Chiudi bottom sheet
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // Verifica light e dark mode senza errori o overflow
      await themeCtrl.setMode(ThemeMode.light);
      await tester.pumpAndSettle();
      expect(Theme.of(tester.element(find.byType(Scaffold).first)).brightness, Brightness.light);

      await themeCtrl.setMode(ThemeMode.dark);
      await tester.pumpAndSettle();
      final scaffoldCtx = tester.element(find.byType(Scaffold).first);
      expect(Theme.of(scaffoldCtx).brightness, Brightness.dark);
      expect(tester.takeException(), isNull);
    });
  });

  test('ThemeController usa ThemeMode.dark di default e persiste light/system', () async {
    SharedPreferences.setMockInitialValues({});
    final ctrl = ThemeController();
    expect(ctrl.mode, ThemeMode.dark);

    await ctrl.load();
    expect(ctrl.mode, ThemeMode.dark);

    await ctrl.setMode(ThemeMode.light);
    final reloadedLight = ThemeController();
    await reloadedLight.load();
    expect(reloadedLight.mode, ThemeMode.light);

    await reloadedLight.setMode(ThemeMode.system);
    final reloadedSystem = ThemeController();
    await reloadedSystem.load();
    expect(reloadedSystem.mode, ThemeMode.system);
  });
}
