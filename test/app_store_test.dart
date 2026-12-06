import 'package:familia_app_flu/core/utils/health.dart';
import 'package:familia_app_flu/data/app_store.dart';
import 'package:familia_app_flu/data/models/malattia.dart';
import 'package:familia_app_flu/data/models/medicinale.dart';
import 'package:familia_app_flu/data/models/misurazione_crescita.dart';
import 'package:familia_app_flu/data/models/persona.dart';
import 'package:familia_app_flu/data/models/referto_medico.dart';
import 'package:familia_app_flu/data/models/scheduled_reminder.dart';
import 'package:familia_app_flu/data/services/database_service.dart';
import 'package:familia_app_flu/data/services/reminder_service.dart';
import 'package:flutter_test/flutter_test.dart';

class InMemoryDatabaseService extends DatabaseService {
  InMemoryDatabaseService() : super.base();

  final List<Persona> _persone = [];
  final List<Medicinale> _medicinali = [];
  final List<Malattia> _malattie = [];
  final List<RefertoMedico> _referti = [];
  int _nextId = 1;

  @override
  Future<List<Persona>> getPersone() async => List.of(_persone);

  @override
  Future<Persona?> getPersonaById(int id) async {
    for (final p in _persone) {
      if (p.id == id) return p;
    }
    return null;
  }

  @override
  Future<int> insertPersona(Persona persona) async {
    final id = _nextId++;
    _persone.add(persona.copyWith(id: id));
    return id;
  }

  @override
  Future<int> updatePersona(Persona persona) async {
    final idx = _persone.indexWhere((p) => p.id == persona.id);
    if (idx == -1) return 0;
    _persone[idx] = persona;
    return 1;
  }

  @override
  Future<int> deletePersona(int id) async {
    _persone.removeWhere((p) => p.id == id);
    return 1;
  }

  @override
  Future<List<Medicinale>> getMedicinali() async => List.of(_medicinali);

  @override
  Future<int> insertMedicinale(Medicinale medicinale) async {
    final id = _nextId++;
    _medicinali.add(Medicinale(
      id: id,
      nome: medicinale.nome,
      descrizione: medicinale.descrizione,
      fasceDose: medicinale.fasceDose,
      categoria: medicinale.categoria,
    ));
    return id;
  }

  @override
  Future<int> updateMedicinale(Medicinale medicinale) async {
    final idx = _medicinali.indexWhere((m) => m.id == medicinale.id);
    if (idx == -1) return 0;
    _medicinali[idx] = medicinale;
    return 1;
  }

  @override
  Future<int> deleteMedicinale(int id) async {
    _medicinali.removeWhere((m) => m.id == id);
    return 1;
  }

  @override
  Future<List<Malattia>> getMalattie() async => List.of(_malattie);

  @override
  Future<Malattia?> getMalattiaById(String id) async {
    final intId = int.tryParse(id);
    for (final m in _malattie) {
      if (m.id == intId) return m;
    }
    return null;
  }

  @override
  Future<int> insertMalattia(Malattia malattia) async {
    final id = _nextId++;
    _malattie.add(malattia.copyWith(id: id));
    return id;
  }

  @override
  Future<int> updateMalattia(Malattia malattia) async {
    final idx = _malattie.indexWhere((m) => m.id == malattia.id);
    if (idx == -1) return 0;
    _malattie[idx] = malattia;
    return 1;
  }

  @override
  Future<int> deleteMalattia(int id) async {
    _malattie.removeWhere((m) => m.id == id);
    return 1;
  }

  @override
  Future<int> insertMisurazioneFebbre(MisurazioneFebbre misurazione) async {
    final idx = _malattie.indexWhere((m) => m.id == misurazione.malattiaId);
    if (idx == -1) return -1;
    final id = _nextId++;
    final m = _malattie[idx];
    _malattie[idx] = m.copyWith(misurazioni: [
      ...m.misurazioni,
      MisurazioneFebbre(id: id, malattiaId: m.id!, ora: misurazione.ora, valore: misurazione.valore),
    ]);
    return id;
  }

  @override
  Future<int> insertSomministrazione(SomministrazioneMedicina somministrazione) async {
    final idx = _malattie.indexWhere((m) => m.id == somministrazione.malattiaId);
    if (idx == -1) return -1;
    final id = _nextId++;
    final m = _malattie[idx];
    _malattie[idx] = m.copyWith(somministrazioni: [
      ...m.somministrazioni,
      SomministrazioneMedicina(
        id: id,
        malattiaId: m.id!,
        ora: somministrazione.ora,
        medicinaleId: somministrazione.medicinaleId,
        dose: somministrazione.dose,
        frequenzaOre: somministrazione.frequenzaOre,
      ),
    ]);
    return id;
  }

  @override
  Future<int> insertMisurazioneCrescita(MisurazioneCrescita misurazione) async {
    final idx = _persone.indexWhere((p) => p.id == misurazione.personaId);
    if (idx == -1) return -1;
    final id = _nextId++;
    final p = _persone[idx];
    _persone[idx] = p.copyWith(
      misurazioniCrescita: [...p.misurazioniCrescita, misurazione.copyWith(id: id)],
    );
    return id;
  }

  @override
  Future<int> deleteMisurazioneCrescita(int personaId, int misurazioneId) async {
    final idx = _persone.indexWhere((p) => p.id == personaId);
    if (idx == -1) return 0;
    final p = _persone[idx];
    _persone[idx] = p.copyWith(
      misurazioniCrescita: p.misurazioniCrescita.where((m) => m.id != misurazioneId).toList(),
    );
    return 1;
  }

  @override
  Future<List<RefertoMedico>> getReferti() async => List.of(_referti);

  @override
  Future<int> insertReferto(RefertoMedico referto) async {
    final id = _nextId++;
    _referti.add(referto.copyWith(id: id));
    return id;
  }

  @override
  Future<int> updateReferto(RefertoMedico referto) async {
    final idx = _referti.indexWhere((r) => r.id == referto.id);
    if (idx == -1) return 0;
    _referti[idx] = referto;
    return 1;
  }

  @override
  Future<int> deleteReferto(int id) async {
    _referti.removeWhere((r) => r.id == id);
    return 1;
  }
}

class StubReminderService extends ReminderService {
  final List<ScheduledReminder> items = [];

  @override
  Future<List<ScheduledReminder>> getUpcomingReminders({int limit = 10}) async =>
      items.where((r) => !r.completed).take(limit).toList();

  @override
  Future<List<ScheduledReminder>> getTodayReminders() async => List.of(items);

  @override
  Future<List<CalendarEvent>> getCalendarEvents({required DateTime startDate, required DateTime endDate}) async =>
      [];

  @override
  Future<void> deleteRemindersForMalattia(String malattiaId) async {
    items.removeWhere((r) => r.malattiaId == malattiaId);
  }
}

void main() {
  test('AppStore manages CRUD, fever severity, prossimeDosi and cascading delete', () async {
    final db = InMemoryDatabaseService();
    final reminders = StubReminderService();
    final store = AppStore(db: db, reminders: reminders);

    final pId = await store.addPersona(
      Persona(nome: 'Sofia', dataNascita: DateTime(2019, 4, 10), sesso: 'F'),
    );
    final medId = await store.addMedicinale(
      Medicinale(
        nome: 'Tachipirina',
        descrizione: 'Sciroppo',
        categoria: 'Antipiretico',
        fasceDose: [DoseFasciaEta(etaMin: 0, etaMax: 12, dose: '5 ml', frequenzaOre: 6)],
      ),
    );
    final malId = await store.addMalattia(
      Malattia(nome: 'Febbre', dataInizio: DateTime.now(), personaId: pId),
    );

    expect(store.severityPersona(pId), Severity.info);

    await store.addMisurazioneFebbre(malId, 38.7);
    expect(store.severityPersona(pId), Severity.critical);
    expect(store.ultimaTemperaturaDi(pId), 38.7);
    expect(store.malattieConFebbreAlta.length, 1);

    await store.addSomministrazione(
      SomministrazioneMedicina(
        malattiaId: malId,
        ora: DateTime.now().subtract(const Duration(hours: 4)),
        medicinaleId: medId,
        dose: '5 ml',
        frequenzaOre: 6,
      ),
    );

    final dosi = store.prossimeDosi();
    expect(dosi.length, 1);
    expect(dosi.first.medicinale.nome, 'Tachipirina');

    await store.terminaMalattia(store.malattiaById(malId)!);
    expect(store.malattieInCorso, isEmpty);
    expect(store.severityPersona(pId), Severity.ok);

    await store.riapriMalattia(store.malattiaById(malId)!);
    expect(store.malattieInCorso.length, 1);

    // Referti medici CRUD & aggregazione
    final refId = await store.addReferto(
      RefertoMedico(
        personaId: pId,
        data: DateTime(2026, 5, 10),
        titolo: 'Analisi sangue',
        valori: [
          ValoreReferto(
            nome: 'Emoglobina',
            valoreNumerico: 13.5,
            valoreTesto: '13.5',
            unita: 'g/dL',
            rangeMin: 12.0,
            rangeMax: 16.0,
            categoria: 'Emocromo',
            stato: StatoValoreReferto.normale,
          ),
        ],
      ),
    );
    expect(store.refertiDi(pId).length, 1);
    expect(store.parametriStoriciDi(pId).first.chiave, 'emoglobina');

    await store.updateReferto(
      store.refertoById(refId)!.copyWith(titolo: 'Emocromo completo'),
    );
    expect(store.refertoById(refId)?.titolo, 'Emocromo completo');

    // Cascading delete
    await store.deletePersona(store.personaById(pId)!);
    expect(store.persone, isEmpty);
    expect(store.malattie, isEmpty);
    expect(store.referti, isEmpty);
  });
}
