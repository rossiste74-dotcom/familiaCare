import 'package:familia_app_flu/core/theme/theme_controller.dart';
import 'package:familia_app_flu/data/app_store.dart';
import 'package:familia_app_flu/data/models/attivita_sportiva.dart';
import 'package:familia_app_flu/data/models/medicinale.dart';
import 'package:familia_app_flu/data/models/misurazione_crescita.dart';
import 'package:familia_app_flu/data/models/persona.dart';
import 'package:familia_app_flu/data/models/referto_medico.dart';
import 'package:familia_app_flu/features/care/care_screen.dart';
import 'package:familia_app_flu/features/shell/app_shell.dart';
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

  Future<AppStore> createSeededStore() async {
    final db = InMemoryDatabaseService();
    final reminders = StubReminderService();
    final store = AppStore(db: db, reminders: reminders);
    final pId = await store.addPersona(
      Persona(
        nome: 'Luca',
        dataNascita: DateTime(1990, 3, 12),
        sesso: 'M',
        attivitaSportive: [
          AttivitaSportiva(sport: 'Corsa', kmOreSettimanali: '20 km', obiettivi: '10k'),
        ],
      ),
    );
    await store.addMisurazioneCrescita(
      MisurazioneCrescita(
        personaId: pId,
        data: DateTime(2026, 4, 1),
        peso: 72.0,
        altezza: 178.0,
        bmi: 22.7,
        grassoCorporeo: 16.0,
        acquaCorporea: 58.0,
        massaMuscolare: 38.0,
      ),
    );
    await store.addMedicinale(
      Medicinale(nome: 'Tachipirina', descrizione: 'Antipiretico', categoria: 'Antipiretico'),
    );
    await store.addReferto(
      RefertoMedico(
        personaId: pId,
        data: DateTime(2026, 4, 5),
        titolo: 'Esami sangue',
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
        ],
      ),
    );
    await store.load();
    return store;
  }

  testWidgets('AppShell shows 4 navigation areas, opens PersonaDetailScreen with 4 tabs, Cure 3 segments and dark theme',
      (WidgetTester tester) async {
    final store = await createSeededStore();
    final themeCtrl = ThemeController();

    await tester.pumpWidget(
      MyApp(
        store: store,
        themeController: themeCtrl,
        homeOverride: const AppShell(),
      ),
    );
    await tester.pumpAndSettle();

    // 4 aree di navigazione
    final navBar = find.byType(NavigationBar);
    expect(find.descendant(of: navBar, matching: find.text('Oggi')), findsOneWidget);
    expect(find.descendant(of: navBar, matching: find.text('Famiglia')), findsOneWidget);
    expect(find.descendant(of: navBar, matching: find.text('Cure')), findsOneWidget);
    expect(find.descendant(of: navBar, matching: find.text('Agenda')), findsOneWidget);

    // Tap su persona Luca in Oggi apre PersonaDetailScreen con 4 tab
    await tester.tap(find.text('Luca').first);
    await tester.pumpAndSettle();

    final tabBar = find.byType(TabBar);
    expect(find.descendant(of: tabBar, matching: find.text('Panoramica')), findsOneWidget);
    expect(find.descendant(of: tabBar, matching: find.text('Salute')), findsOneWidget);
    expect(find.descendant(of: tabBar, matching: find.text('Referti')), findsOneWidget);
    expect(find.descendant(of: tabBar, matching: find.text('Crescita')), findsOneWidget);
    expect(find.descendant(of: tabBar, matching: find.text('Fitness & AI')), findsOneWidget);

    // Verifica contenuto tab Referti
    await tester.tap(find.descendant(of: tabBar, matching: find.text('Referti')));
    await tester.pumpAndSettle();
    expect(find.text('Glicemia'), findsOneWidget);

    // Torna indietro alla shell
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // Passa al tab Cure e verifica i 3 segmenti
    await tester.tap(find.descendant(of: navBar, matching: find.text('Cure')));
    await tester.pumpAndSettle();

    final careView = find.byType(CareScreen);
    expect(find.descendant(of: careView, matching: find.text('Malattie')), findsOneWidget);
    expect(find.descendant(of: careView, matching: find.text('Medicinali')), findsOneWidget);
    expect(find.descendant(of: careView, matching: find.text('Regole')), findsOneWidget);

    // Cambio tema a dark mode aggiorna Brightness.dark
    await themeCtrl.setMode(ThemeMode.dark);
    await tester.pumpAndSettle();

    final scaffoldCtx = tester.element(find.byType(Scaffold).first);
    expect(Theme.of(scaffoldCtx).brightness, Brightness.dark);
  });
}
