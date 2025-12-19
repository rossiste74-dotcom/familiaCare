import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DataMigrationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String? get _userId => FirebaseAuth.instance.currentUser?.uid;

  /// Esegue la migrazione di tutti i dati per aggiungere numericId consistenti
  Future<void> migrateAllData() async {
    if (_userId == null) {
      print('❌ Utente non autenticato, migrazione non possibile');
      return;
    }

    print('🔄 Inizio migrazione dati...');
    
    try {
      await _migratePersone();
      await _migrateMedicinali();
      await _migrateMalattie();
      
      print('✅ Migrazione completata con successo!');
    } catch (e) {
      print('❌ Errore durante la migrazione: $e');
      rethrow;
    }
  }

  Future<void> _migratePersone() async {
    print('  📋 Migrazione Persone...');
    final snapshot = await _firestore
        .collection('users')
        .doc(_userId)
        .collection('persone')
        .get();

    int count = 0;
    for (var doc in snapshot.docs) {
      final data = doc.data();
      if (data['numericId'] == null) {
        int numericId = doc.id.hashCode;
        await doc.reference.update({'numericId': numericId});
        print('    ✓ Persona aggiornata: ${data['nome']} -> numericId=$numericId');
        count++;
      }
    }
    print('    Persone migrate: $count');
  }

  Future<void> _migrateMedicinali() async {
    print('  💊 Migrazione Medicinali...');
    final snapshot = await _firestore
        .collection('users')
        .doc(_userId)
        .collection('medicinali')
        .get();

    int count = 0;
    for (var doc in snapshot.docs) {
      final data = doc.data();
      if (data['numericId'] == null) {
        int numericId = doc.id.hashCode;
        await doc.reference.update({'numericId': numericId});
        print('    ✓ Medicinale aggiornato: ${data['nome']} -> numericId=$numericId');
        count++;
      }
    }
    print('    Medicinali migrati: $count');
  }

  Future<void> _migrateMalattie() async {
    print('  🏥 Migrazione Malattie...');
    final snapshot = await _firestore
        .collection('users')
        .doc(_userId)
        .collection('malattie')
        .get();

    int count = 0;
    for (var doc in snapshot.docs) {
      final data = doc.data();
      if (data['numericId'] == null) {
        int numericId = doc.id.hashCode;
        await doc.reference.update({'numericId': numericId});
        print('    ✓ Malattia aggiornata: ${data['nome']} -> numericId=$numericId');
        count++;
      }
    }
    print('    Malattie migrate: $count');
  }

  /// Verifica se ci sono dati che necessitano migrazione
  Future<bool> needsMigration() async {
    if (_userId == null) return false;

    try {
      // Controlla persone
      final personeSnapshot = await _firestore
          .collection('users')
          .doc(_userId)
          .collection('persone')
          .limit(1)
          .get();
      
      if (personeSnapshot.docs.isNotEmpty) {
        final data = personeSnapshot.docs.first.data();
        if (data['numericId'] == null) {
          return true;
        }
      }

      // Controlla medicinali
      final medicinaliSnapshot = await _firestore
          .collection('users')
          .doc(_userId)
          .collection('medicinali')
          .limit(1)
          .get();
      
      if (medicinaliSnapshot.docs.isNotEmpty) {
        final data = medicinaliSnapshot.docs.first.data();
        if (data['numericId'] == null) {
          return true;
        }
      }

      // Controlla malattie
      final malattieSnapshot = await _firestore
          .collection('users')
          .doc(_userId)
          .collection('malattie')
          .limit(1)
          .get();
      
      if (malattieSnapshot.docs.isNotEmpty) {
        final data = malattieSnapshot.docs.first.data();
        if (data['numericId'] == null) {
          return true;
        }
      }

      return false;
    } catch (e) {
      print('Errore verifica migrazione: $e');
      return false;
    }
  }
}
