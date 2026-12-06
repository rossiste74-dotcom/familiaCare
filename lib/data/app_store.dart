import 'package:flutter/foundation.dart';

import '../core/utils/health.dart';
import 'models/malattia.dart';
import 'models/medicinale.dart';
import 'models/misurazione_crescita.dart';
import 'models/persona.dart';
import 'models/referto_medico.dart';
import 'models/scheduled_reminder.dart';
import 'services/database_service.dart';
import 'services/reminder_service.dart';

/// Dose prevista calcolata dall'ultima somministrazione + frequenza.
class ProssimaDose {
  final Malattia malattia;
  final Medicinale medicinale;
  final DateTime ora;
  final String dose;

  const ProssimaDose({required this.malattia, required this.medicinale, required this.ora, required this.dose});

  int get personaId => malattia.personaId;
  bool get inRitardo => ora.isBefore(DateTime.now());
}

/// Stato applicativo condiviso (Provider). Unica sorgente di verità per
/// persone, malattie, medicinali e reminder imminenti.
///
/// Le schermate leggono con `context.watch<AppStore>()` e mutano tramite i
/// metodi qui esposti: ogni mutazione persiste e notifica i listener.
class AppStore extends ChangeNotifier {
  AppStore({DatabaseService? db, ReminderService? reminders})
      : _dbOverride = db,
        _reminders = reminders ?? ReminderService();

  final DatabaseService? _dbOverride;
  final ReminderService _reminders;

  /// Risolto a ogni accesso: segue l'utente correntemente autenticato.
  DatabaseService get db => _dbOverride ?? DatabaseService();
  ReminderService get reminderService => _reminders;

  List<Persona> _persone = [];
  List<Malattia> _malattie = [];
  List<Medicinale> _medicinali = [];
  List<RefertoMedico> _referti = [];
  List<ScheduledReminder> _upcoming = [];
  bool _loading = false;
  bool _loadedOnce = false;
  Object? _error;

  List<Persona> get persone => List.unmodifiable(_persone);
  List<Malattia> get malattie => List.unmodifiable(_malattie);
  List<Medicinale> get medicinali => List.unmodifiable(_medicinali);
  List<RefertoMedico> get referti => List.unmodifiable(_referti);
  List<ScheduledReminder> get upcomingReminders => List.unmodifiable(_upcoming);
  bool get loading => _loading;
  bool get loadedOnce => _loadedOnce;
  Object? get error => _error;

  // ------------------------------------------------------------ caricamento
  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        db.getPersone(),
        db.getMalattie(),
        db.getMedicinali(),
        db.getReferti().catchError((_) => <RefertoMedico>[]),
        _reminders.getUpcomingReminders(limit: 10).catchError((_) => <ScheduledReminder>[]),
      ]);
      _persone = results[0] as List<Persona>;
      _malattie = results[1] as List<Malattia>;
      _medicinali = results[2] as List<Medicinale>;
      _referti = results[3] as List<RefertoMedico>;
      _upcoming = results[4] as List<ScheduledReminder>;
      _loadedOnce = true;
    } catch (e) {
      _error = e;
      debugPrint('AppStore.load error: $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() => load();

  /// Svuota lo stato (logout).
  void clear() {
    _persone = [];
    _malattie = [];
    _medicinali = [];
    _referti = [];
    _upcoming = [];
    _loadedOnce = false;
    notifyListeners();
  }

  Future<void> _reloadPersone() async {
    _persone = await db.getPersone();
    notifyListeners();
  }

  Future<void> _reloadMalattie() async {
    _malattie = await db.getMalattie();
    notifyListeners();
  }

  Future<void> _reloadMedicinali() async {
    _medicinali = await db.getMedicinali();
    notifyListeners();
  }

  Future<void> _reloadReferti() async {
    _referti = await db.getReferti();
    notifyListeners();
  }

  Future<void> reloadReminders() async {
    try {
      _upcoming = await _reminders.getUpcomingReminders(limit: 10);
    } catch (_) {}
    notifyListeners();
  }

  // ------------------------------------------------------------ query
  Persona? personaById(int? id) {
    for (final p in _persone) {
      if (p.id == id) return p;
    }
    return null;
  }

  Malattia? malattiaById(int? id) {
    for (final m in _malattie) {
      if (m.id == id) return m;
    }
    return null;
  }

  Medicinale? medicinaleById(int? id) {
    for (final m in _medicinali) {
      if (m.id == id) return m;
    }
    return null;
  }

  RefertoMedico? refertoById(int? id) {
    for (final r in _referti) {
      if (r.id == id) return r;
    }
    return null;
  }

  List<RefertoMedico> refertiDi(int? personaId) =>
      _referti.where((r) => r.personaId == personaId).toList()
        ..sort((a, b) => b.data.compareTo(a.data));

  List<ParametroStorico> parametriStoriciDi(int? personaId) =>
      aggregaParametri(refertiDi(personaId));

  String nomePersona(int? id) => personaById(id)?.nome ?? 'Sconosciuto';

  List<Malattia> get malattieInCorso => _malattie.where((m) => m.inCorso).toList();
  List<Malattia> get malattieConcluse => _malattie.where((m) => !m.inCorso).toList();

  List<Malattia> malattieDi(int? personaId) => _malattie.where((m) => m.personaId == personaId).toList();
  List<Malattia> malattieInCorsoDi(int? personaId) =>
      _malattie.where((m) => m.personaId == personaId && m.inCorso).toList();

  List<Malattia> get malattieConFebbreAlta =>
      malattieInCorso.where((m) => Fever.isHigh(m.ultimaTemperatura)).toList();

  /// Gravità complessiva di una persona (malattie in corso + ultima febbre).
  Severity severityPersona(int? personaId) {
    final attive = malattieInCorsoDi(personaId);
    if (attive.isEmpty) return Severity.ok;
    var worst = Severity.info;
    for (final m in attive) {
      final s = m.severity;
      if (s.index > worst.index) worst = s;
    }
    return worst == Severity.ok ? Severity.info : worst;
  }

  /// Ultima temperatura registrata tra le malattie in corso della persona.
  double? ultimaTemperaturaDi(int? personaId) {
    MisurazioneFebbre? best;
    for (final m in malattieInCorsoDi(personaId)) {
      final u = m.ultimaMisurazione;
      if (u != null && (best == null || u.ora.isAfter(best.ora))) best = u;
    }
    return best?.valore;
  }

  /// Prossime dosi entro [window] (incluse quelle in ritardo fino a [lookBack]).
  List<ProssimaDose> prossimeDosi({
    Duration window = const Duration(hours: 12),
    Duration lookBack = const Duration(hours: 2),
  }) {
    final now = DateTime.now();
    final out = <ProssimaDose>[];
    for (final m in malattieInCorso) {
      // Ultima somministrazione per ciascun medicinale
      final perMed = <int, SomministrazioneMedicina>{};
      for (final s in m.somministrazioni) {
        final prev = perMed[s.medicinaleId];
        if (prev == null || s.ora.isAfter(prev.ora)) perMed[s.medicinaleId] = s;
      }
      for (final s in perMed.values) {
        final next = s.ora.add(Duration(hours: s.frequenzaOre));
        if (next.isAfter(now.subtract(lookBack)) && next.isBefore(now.add(window))) {
          out.add(ProssimaDose(
            malattia: m,
            medicinale: medicinaleById(s.medicinaleId) ??
                Medicinale(id: s.medicinaleId, nome: 'Medicinale', descrizione: ''),
            ora: next,
            dose: s.dose,
          ));
        }
      }
    }
    out.sort((a, b) => a.ora.compareTo(b.ora));
    return out;
  }

  // ------------------------------------------------------------ Persone
  Future<int> addPersona(Persona p) async {
    final id = await db.insertPersona(p);
    await _reloadPersone();
    return id;
  }

  Future<void> updatePersona(Persona p) async {
    await db.updatePersona(p);
    await _reloadPersone();
  }

  /// Elimina la persona e, a cascata, le sue malattie e i suoi referti.
  Future<void> deletePersona(Persona p) async {
    for (final m in malattieDi(p.id)) {
      if (m.id != null) await deleteMalattia(m, notify: false);
    }
    for (final r in refertiDi(p.id)) {
      if (r.id != null) await db.deleteReferto(r.id!);
    }
    await db.deletePersona(p.id!);
    _persone = await db.getPersone();
    _malattie = await db.getMalattie();
    _referti = await db.getReferti();
    notifyListeners();
  }

  // ------------------------------------------------------------ Referti Medici
  Future<int> addReferto(RefertoMedico r) async {
    final id = await db.insertReferto(r);
    await _reloadReferti();
    return id;
  }

  Future<void> updateReferto(RefertoMedico r) async {
    await db.updateReferto(r);
    await _reloadReferti();
  }

  Future<void> deleteReferto(RefertoMedico r) async {
    await db.deleteReferto(r.id!);
    await _reloadReferti();
  }

  Future<void> addMisurazioneCrescita(MisurazioneCrescita m) async {
    await db.insertMisurazioneCrescita(m);
    await _reloadPersone();
  }

  Future<void> deleteMisurazioneCrescita(int personaId, int misurazioneId) async {
    await db.deleteMisurazioneCrescita(personaId, misurazioneId);
    await _reloadPersone();
  }

  // ------------------------------------------------------------ Medicinali
  Future<int> addMedicinale(Medicinale m) async {
    final id = await db.insertMedicinale(m);
    await _reloadMedicinali();
    return id;
  }

  Future<void> updateMedicinale(Medicinale m) async {
    await db.updateMedicinale(m);
    await _reloadMedicinali();
  }

  Future<void> deleteMedicinale(Medicinale m) async {
    await db.deleteMedicinale(m.id!);
    await _reloadMedicinali();
  }

  // ------------------------------------------------------------ Malattie
  Future<int> addMalattia(Malattia m) async {
    final id = await db.insertMalattia(m);
    await _reloadMalattie();
    return id;
  }

  Future<void> updateMalattia(Malattia m) async {
    await db.updateMalattia(m);
    await _reloadMalattie();
  }

  Future<void> deleteMalattia(Malattia m, {bool notify = true}) async {
    await db.deleteMalattia(m.id!);
    try {
      await _reminders.deleteRemindersForMalattia(m.id.toString());
    } catch (_) {}
    if (notify) {
      await _reloadMalattie();
      await reloadReminders();
    }
  }

  Future<void> terminaMalattia(Malattia m, {DateTime? data}) async {
    await updateMalattia(m.copyWith(dataFine: data ?? DateTime.now()));
    try {
      await _reminders.deleteRemindersForMalattia(m.id.toString());
    } catch (_) {}
    await reloadReminders();
  }

  Future<void> riapriMalattia(Malattia m) => updateMalattia(m.copyWith(clearDataFine: true));

  Future<void> addMisurazioneFebbre(int malattiaId, double valore, {DateTime? ora}) async {
    await db.insertMisurazioneFebbre(
      MisurazioneFebbre(malattiaId: malattiaId, ora: ora ?? DateTime.now(), valore: valore),
    );
    await _reloadMalattie();
  }

  Future<void> addSomministrazione(SomministrazioneMedicina s) async {
    await db.insertSomministrazione(s);
    await _reloadMalattie();
  }
}
