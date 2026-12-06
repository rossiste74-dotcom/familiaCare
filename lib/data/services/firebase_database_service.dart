import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../models/malattia.dart';
import '../models/medicinale.dart';
import '../models/misurazione_crescita.dart';
import '../models/persona.dart';
import '../models/referto_medico.dart';
import 'database_service.dart';

/// Implementazione Firestore di [DatabaseService].
///
/// Struttura: `users/{uid}/{persone|medicinali|malattie}`. Ogni documento
/// conserva un `numericId` (int) usato come id nei modelli. La serializzazione
/// passa per `toMap()/fromMap()` dei modelli, che mantengono il formato date
/// storico per compatibilità.
class FirebaseDatabaseService extends DatabaseService {
  FirebaseDatabaseService() : super.base();

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  String? get _userId => Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser?.uid;

  CollectionReference<Map<String, dynamic>> _col(String name) =>
      _firestore.collection('users').doc(_userId).collection(name);

  CollectionReference<Map<String, dynamic>> get _personeRef => _col('persone');
  CollectionReference<Map<String, dynamic>> get _medicinaliRef => _col('medicinali');
  CollectionReference<Map<String, dynamic>> get _malattieRef => _col('malattie');
  CollectionReference<Map<String, dynamic>> get _refertiRef => _col('referti');

  void _requireAuth() {
    if (_userId == null) throw Exception('Utente non autenticato');
  }

  /// Id numerico del documento (campo `numericId` o fallback storici).
  int _idOf(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final n = doc.data()['numericId'];
    if (n is int) return n;
    return int.tryParse(doc.id) ?? doc.id.hashCode;
  }

  bool _matches(QueryDocumentSnapshot<Map<String, dynamic>> doc, int? id) {
    if (id == null) return false;
    return doc.data()['numericId'] == id || doc.id.hashCode == id || int.tryParse(doc.id) == id;
  }

  Future<QueryDocumentSnapshot<Map<String, dynamic>>?> _findDoc(
      CollectionReference<Map<String, dynamic>> ref, int? id) async {
    final snap = await ref.get();
    for (final d in snap.docs) {
      if (_matches(d, id)) return d;
    }
    return null;
  }

  /// Rimuove l'id locale prima della scrittura su Firestore.
  Map<String, dynamic> _payload(Map<String, dynamic> map) => Map.of(map)..remove('id');

  Future<int> _add(CollectionReference<Map<String, dynamic>> ref, Map<String, dynamic> map) async {
    _requireAuth();
    final docRef = await ref.add({..._payload(map), 'createdAt': FieldValue.serverTimestamp()});
    final id = docRef.id.hashCode;
    await docRef.update({'numericId': id});
    return id;
  }

  Future<int> _update(CollectionReference<Map<String, dynamic>> ref, int? id, Map<String, dynamic> map) async {
    _requireAuth();
    final doc = await _findDoc(ref, id);
    if (doc == null) return 0;
    await doc.reference.update(_payload(map));
    return 1;
  }

  Future<int> _delete(CollectionReference<Map<String, dynamic>> ref, int id) async {
    _requireAuth();
    final doc = await _findDoc(ref, id);
    await doc?.reference.delete();
    return 1;
  }

  // ---------------------------------------------------------------- Persone
  @override
  Future<int> insertPersona(Persona persona) => _add(_personeRef, persona.toMap());

  @override
  Future<List<Persona>> getPersone() async {
    if (_userId == null) return [];
    final snap = await _personeRef.orderBy('createdAt').get();
    return snap.docs.map((d) => Persona.fromMap({...d.data(), 'id': _idOf(d)})).toList();
  }

  @override
  Future<Persona?> getPersonaById(int id) async {
    if (_userId == null) return null;
    final d = await _findDoc(_personeRef, id);
    return d == null ? null : Persona.fromMap({...d.data(), 'id': _idOf(d)});
  }

  @override
  Future<int> deletePersona(int id) => _delete(_personeRef, id);

  @override
  Future<int> updatePersona(Persona persona) => _update(_personeRef, persona.id, persona.toMap());

  // ---------------------------------------------------------------- Medicinali
  @override
  Future<int> insertMedicinale(Medicinale medicinale) => _add(_medicinaliRef, medicinale.toMap());

  @override
  Future<List<Medicinale>> getMedicinali() async {
    if (_userId == null) return [];
    final snap = await _medicinaliRef.orderBy('createdAt').get();
    return snap.docs.map((d) => Medicinale.fromMap({...d.data(), 'id': _idOf(d)})).toList();
  }

  @override
  Future<int> deleteMedicinale(int id) => _delete(_medicinaliRef, id);

  @override
  Future<int> updateMedicinale(Medicinale medicinale) =>
      _update(_medicinaliRef, medicinale.id, medicinale.toMap());

  // ---------------------------------------------------------------- Malattie
  @override
  Future<int> insertMalattia(Malattia malattia) => _add(_malattieRef, malattia.toMap());

  @override
  Future<List<Malattia>> getMalattie() async {
    if (_userId == null) return [];
    final snap = await _malattieRef.orderBy('createdAt', descending: true).get();
    return snap.docs.map((d) => Malattia.fromMap({...d.data(), 'id': _idOf(d)})).toList();
  }

  @override
  Future<Malattia?> getMalattiaById(String id) async {
    final intId = int.tryParse(id);
    if (_userId == null || intId == null) return null;
    final d = await _findDoc(_malattieRef, intId);
    return d == null ? null : Malattia.fromMap({...d.data(), 'id': _idOf(d)});
  }

  @override
  Future<int> deleteMalattia(int id) => _delete(_malattieRef, id);

  @override
  Future<int> updateMalattia(Malattia malattia) => _update(_malattieRef, malattia.id, malattia.toMap());

  // ---------------------------------------------------------------- Sotto-liste malattia
  Future<int> _appendToList(
    CollectionReference<Map<String, dynamic>> ref,
    int parentId,
    String field,
    Map<String, dynamic> item,
    String notFound,
  ) async {
    _requireAuth();
    final doc = await _findDoc(ref, parentId);
    if (doc == null) throw Exception(notFound);
    final list = List<dynamic>.from(doc.data()[field] ?? []);
    final ids = list.map((e) => (e is Map ? e['id'] : null)).whereType<int>();
    final newId = ids.isEmpty ? 1 : ids.reduce((a, b) => a > b ? a : b) + 1;
    list.add({...item, 'id': newId});
    await doc.reference.update({field: list});
    return newId;
  }

  @override
  Future<int> insertMisurazioneFebbre(MisurazioneFebbre misurazione) => _appendToList(
      _malattieRef, misurazione.malattiaId, 'misurazioni', misurazione.toMap(), 'Malattia non trovata');

  @override
  Future<List<MisurazioneFebbre>> getMisurazioniByMalattia(int malattiaId) async =>
      (await getMalattiaById('$malattiaId'))?.misurazioni ?? [];

  @override
  Future<int> insertSomministrazione(SomministrazioneMedicina somministrazione) => _appendToList(
      _malattieRef, somministrazione.malattiaId, 'somministrazioni', somministrazione.toMap(), 'Malattia non trovata');

  @override
  Future<List<SomministrazioneMedicina>> getSomministrazioniByMalattia(int malattiaId) async =>
      (await getMalattiaById('$malattiaId'))?.somministrazioni ?? [];

  // ---------------------------------------------------------------- Crescita
  @override
  Future<int> insertMisurazioneCrescita(MisurazioneCrescita misurazione) => _appendToList(_personeRef,
      misurazione.personaId, 'misurazioniCrescita', misurazione.toMap(), 'Persona non trovata');

  @override
  Future<List<MisurazioneCrescita>> getMisurazioniCrescitaByPersona(int personaId) async =>
      (await getPersonaById(personaId))?.misurazioniCrescita ?? [];

  @override
  Future<int> deleteMisurazioneCrescita(int personaId, int misurazioneId) async {
    _requireAuth();
    final doc = await _findDoc(_personeRef, personaId);
    if (doc == null) throw Exception('Persona non trovata');
    final list = List<dynamic>.from(doc.data()['misurazioniCrescita'] ?? [])
      ..removeWhere((m) => m is Map && m['id'] == misurazioneId);
    await doc.reference.update({'misurazioniCrescita': list});
    return 1;
  }

  // ---------------------------------------------------------------- Referti Medici
  @override
  Future<int> insertReferto(RefertoMedico referto) => _add(_refertiRef, referto.toMap());

  @override
  Future<List<RefertoMedico>> getReferti() async {
    if (_userId == null) return [];
    final snap = await _refertiRef.orderBy('createdAt', descending: true).get();
    return snap.docs.map((d) => RefertoMedico.fromMap({...d.data(), 'id': _idOf(d)})).toList();
  }

  @override
  Future<int> updateReferto(RefertoMedico referto) => _update(_refertiRef, referto.id, referto.toMap());

  @override
  Future<int> deleteReferto(int id) => _delete(_refertiRef, id);
}
