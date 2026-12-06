import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DataMigrationService {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  String? get _userId => Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser?.uid;

  /// Esegue la migrazione di tutti i dati per aggiungere numericId consistenti
  Future<void> migrateAllData() async {
    if (_userId == null) {
      debugPrint('❌ Utente non autenticato, migrazione non possibile');
      return;
    }

    debugPrint('🔄 Inizio migrazione dati...');
    
    try {
      await _migratePersone();
      await _migrateMedicinali();
      await _migrateMalattie();
      
      debugPrint('✅ Migrazione completata con successo!');
    } catch (e) {
      debugPrint('❌ Errore durante la migrazione: $e');
      rethrow;
    }
  }

  Future<void> _migratePersone() async {
    debugPrint('  📋 Migrazione Persone...');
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
        debugPrint('    ✓ Persona aggiornata: ${data['nome']} -> numericId=$numericId');
        count++;
      }
    }
    debugPrint('    Persone migrate: $count');
  }

  Future<void> _migrateMedicinali() async {
    debugPrint('  💊 Migrazione Medicinali...');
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
        debugPrint('    ✓ Medicinale aggiornato: ${data['nome']} -> numericId=$numericId');
        count++;
      }
    }
    debugPrint('    Medicinali migrati: $count');
  }

  Future<void> _migrateMalattie() async {
    debugPrint('  🏥 Migrazione Malattie...');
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
        debugPrint('    ✓ Malattia aggiornata: ${data['nome']} -> numericId=$numericId');
        count++;
      }
    }
    debugPrint('    Malattie migrate: $count');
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
      debugPrint('Errore verifica migrazione: $e');
      return false;
    }
  }
}
