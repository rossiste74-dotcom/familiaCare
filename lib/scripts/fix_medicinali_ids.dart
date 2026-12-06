// Script per aggiornare i medicinali esistenti con il campo numericId
// Esegui con: dart run lib/scripts/fix_medicinali_ids.dart

import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../firebase_options.dart';

void main() async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final firestore = FirebaseFirestore.instance;

  // Ottieni tutti i medicinali
  final snapshot = await firestore.collectionGroup('medicinali').get();

  stdout.writeln('Trovati ${snapshot.docs.length} medicinali da aggiornare...');

  for (var doc in snapshot.docs) {
    final data = doc.data();
    if (data['numericId'] == null) {
      int numericId = doc.id.hashCode;
      await doc.reference.update({'numericId': numericId});
      stdout.writeln('Aggiornato medicinale "${data['nome']}" con numericId: $numericId');
    }
  }

  stdout.writeln('Migrazione completata!');
}
