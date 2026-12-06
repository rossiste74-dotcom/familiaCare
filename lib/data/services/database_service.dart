import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/malattia.dart';
import '../models/medicinale.dart';
import '../models/misurazione_crescita.dart';
import '../models/persona.dart';
import '../models/referto_medico.dart';
import 'firebase_database_service.dart';

/// Accesso ai dati. Implementazione locale (SharedPreferences);
/// [FirebaseDatabaseService] la estende per il cloud.
///
/// Usare [DatabaseService()] o, meglio, il repository [AppStore] via Provider.
/// L'istanza è cachata per utente: un'istanza Firebase per uid loggato,
/// altrimenti una locale. Chiamare [reset] al logout.
class DatabaseService {
  static DatabaseService? _instance;
  static String? _instanceUid;

  factory DatabaseService() {
    final uid = Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser?.uid;
    if (_instance == null || _instanceUid != uid) {
      _instance = uid != null ? FirebaseDatabaseService() : DatabaseService.base();
      _instanceUid = uid;
    }
    return _instance!;
  }

  /// Invalida l'istanza cachata (da chiamare a login/logout).
  static void reset() {
    _instance = null;
    _instanceUid = null;
  }

  @protected
  DatabaseService.base();

  static const String _keyPersone = 'persone';
  static const String _keyMedicinali = 'medicinali';
  static const String _keyMalattie = 'malattie';
  static const String _keyReferti = 'referti';

  // ---------------------------------------------------------------- helpers
  Future<List<T>> _readList<T>(String key, T Function(Map<String, dynamic>) fromMap) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(key);
    if (list == null) return [];
    return list.map((j) => fromMap(jsonDecode(j) as Map<String, dynamic>)).toList();
  }

  Future<void> _writeList(String key, List<Map<String, dynamic>> maps) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(key, maps.map(jsonEncode).toList());
  }

  int _nextId(Iterable<int?> ids) {
    final valid = ids.whereType<int>();
    return valid.isEmpty ? 1 : valid.reduce((a, b) => a > b ? a : b) + 1;
  }

  Map<String, dynamic> _personaMapWithId(Persona p, int id) => {...p.toMap(), 'id': id};

  // ---------------------------------------------------------------- Persone
  Future<int> insertPersona(Persona persona) async {
    final persone = await getPersone();
    final newId = _nextId(persone.map((p) => p.id));
    await _writeList(_keyPersone, [
      ...persone.map((p) => p.toMap()),
      _personaMapWithId(persona, newId),
    ]);
    return newId;
  }

  Future<List<Persona>> getPersone() => _readList(_keyPersone, Persona.fromMap);

  Future<int> deletePersona(int id) async {
    final persone = await getPersone()..removeWhere((p) => p.id == id);
    await _writeList(_keyPersone, persone.map((p) => p.toMap()).toList());
    return 1;
  }

  Future<int> updatePersona(Persona persona) async {
    final persone = await getPersone();
    final i = persone.indexWhere((p) => p.id == persona.id);
    if (i == -1) return 0;
    persone[i] = persona;
    await _writeList(_keyPersone, persone.map((p) => p.toMap()).toList());
    return 1;
  }

  Future<Persona?> getPersonaById(int id) async {
    final persone = await getPersone();
    for (final p in persone) {
      if (p.id == id) return p;
    }
    return null;
  }

  // ---------------------------------------------------------------- Medicinali
  Future<int> insertMedicinale(Medicinale medicinale) async {
    final list = await getMedicinali();
    final newId = _nextId(list.map((m) => m.id));
    await _writeList(_keyMedicinali, [
      ...list.map((m) => m.toMap()),
      {...medicinale.toMap(), 'id': newId},
    ]);
    return newId;
  }

  Future<List<Medicinale>> getMedicinali() => _readList(_keyMedicinali, Medicinale.fromMap);

  Future<int> deleteMedicinale(int id) async {
    final list = await getMedicinali()..removeWhere((m) => m.id == id);
    await _writeList(_keyMedicinali, list.map((m) => m.toMap()).toList());
    return 1;
  }

  Future<int> updateMedicinale(Medicinale medicinale) async {
    final list = await getMedicinali();
    final i = list.indexWhere((m) => m.id == medicinale.id);
    if (i == -1) return 0;
    list[i] = medicinale;
    await _writeList(_keyMedicinali, list.map((m) => m.toMap()).toList());
    return 1;
  }

  // ---------------------------------------------------------------- Malattie
  Future<int> insertMalattia(Malattia malattia) async {
    final list = await getMalattie();
    final newId = _nextId(list.map((m) => m.id));
    await _writeList(_keyMalattie, [
      ...list.map((m) => m.toMap()),
      malattia.copyWith(id: newId).toMap(),
    ]);
    return newId;
  }

  Future<List<Malattia>> getMalattie() => _readList(_keyMalattie, Malattia.fromMap);

  Future<Malattia?> getMalattiaById(String id) async {
    final intId = int.tryParse(id);
    if (intId == null) return null;
    for (final m in await getMalattie()) {
      if (m.id == intId) return m;
    }
    return null;
  }

  Future<int> deleteMalattia(int id) async {
    final list = await getMalattie()..removeWhere((m) => m.id == id);
    await _writeList(_keyMalattie, list.map((m) => m.toMap()).toList());
    return 1;
  }

  Future<int> updateMalattia(Malattia malattia) async {
    final list = await getMalattie();
    final i = list.indexWhere((m) => m.id == malattia.id);
    if (i == -1) return 0;
    list[i] = malattia;
    await _writeList(_keyMalattie, list.map((m) => m.toMap()).toList());
    return 1;
  }

  // ---------------------------------------------------------------- Febbre
  Future<int> insertMisurazioneFebbre(MisurazioneFebbre misurazione) async {
    final list = await getMalattie();
    final i = list.indexWhere((m) => m.id == misurazione.malattiaId);
    if (i == -1) return -1;
    final malattia = list[i];
    final newId = _nextId(malattia.misurazioni.map((m) => m.id));
    list[i] = malattia.copyWith(misurazioni: [
      ...malattia.misurazioni,
      MisurazioneFebbre(id: newId, malattiaId: misurazione.malattiaId, ora: misurazione.ora, valore: misurazione.valore),
    ]);
    await _writeList(_keyMalattie, list.map((m) => m.toMap()).toList());
    return newId;
  }

  Future<List<MisurazioneFebbre>> getMisurazioniByMalattia(int malattiaId) async {
    for (final m in await getMalattie()) {
      if (m.id == malattiaId) return m.misurazioni;
    }
    return [];
  }

  // ---------------------------------------------------------------- Somministrazioni
  Future<int> insertSomministrazione(SomministrazioneMedicina somministrazione) async {
    final list = await getMalattie();
    final i = list.indexWhere((m) => m.id == somministrazione.malattiaId);
    if (i == -1) return -1;
    final malattia = list[i];
    final newId = _nextId(malattia.somministrazioni.map((x) => x.id));
    list[i] = malattia.copyWith(somministrazioni: [
      ...malattia.somministrazioni,
      SomministrazioneMedicina(
        id: newId,
        malattiaId: somministrazione.malattiaId,
        ora: somministrazione.ora,
        medicinaleId: somministrazione.medicinaleId,
        dose: somministrazione.dose,
        frequenzaOre: somministrazione.frequenzaOre,
      ),
    ]);
    await _writeList(_keyMalattie, list.map((m) => m.toMap()).toList());
    return newId;
  }

  Future<List<SomministrazioneMedicina>> getSomministrazioniByMalattia(int malattiaId) async {
    for (final m in await getMalattie()) {
      if (m.id == malattiaId) return m.somministrazioni;
    }
    return [];
  }

  // ---------------------------------------------------------------- Crescita
  Future<int> insertMisurazioneCrescita(MisurazioneCrescita misurazione) async {
    final persone = await getPersone();
    final i = persone.indexWhere((p) => p.id == misurazione.personaId);
    if (i == -1) return -1;
    final persona = persone[i];
    final newId = _nextId(persona.misurazioniCrescita.map((m) => m.id));
    persone[i] = persona.copyWith(
      misurazioniCrescita: [...persona.misurazioniCrescita, misurazione.copyWith(id: newId)],
    );
    await _writeList(_keyPersone, persone.map((p) => p.toMap()).toList());
    return newId;
  }

  Future<List<MisurazioneCrescita>> getMisurazioniCrescitaByPersona(int personaId) async {
    final p = await getPersonaById(personaId);
    return p?.misurazioniCrescita ?? [];
  }

  Future<int> deleteMisurazioneCrescita(int personaId, int misurazioneId) async {
    final persone = await getPersone();
    final i = persone.indexWhere((p) => p.id == personaId);
    if (i == -1) return 0;
    final persona = persone[i];
    persone[i] = persona.copyWith(
      misurazioniCrescita: persona.misurazioniCrescita.where((m) => m.id != misurazioneId).toList(),
    );
    await _writeList(_keyPersone, persone.map((p) => p.toMap()).toList());
    return 1;
  }

  // ---------------------------------------------------------------- Referti Medici
  Future<int> insertReferto(RefertoMedico referto) async {
    final list = await getReferti();
    final newId = _nextId(list.map((r) => r.id));
    await _writeList(_keyReferti, [
      ...list.map((r) => r.toMap()),
      referto.copyWith(id: newId).toMap(),
    ]);
    return newId;
  }

  Future<List<RefertoMedico>> getReferti() => _readList(_keyReferti, RefertoMedico.fromMap);

  Future<int> updateReferto(RefertoMedico referto) async {
    final list = await getReferti();
    final i = list.indexWhere((r) => r.id == referto.id);
    if (i == -1) return 0;
    list[i] = referto;
    await _writeList(_keyReferti, list.map((r) => r.toMap()).toList());
    return 1;
  }

  Future<int> deleteReferto(int id) async {
    final list = await getReferti()..removeWhere((r) => r.id == id);
    await _writeList(_keyReferti, list.map((r) => r.toMap()).toList());
    return 1;
  }
}
