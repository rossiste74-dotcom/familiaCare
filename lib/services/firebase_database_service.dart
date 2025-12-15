import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/persona.dart';
import '../models/medicinale.dart';
import '../models/malattia.dart';

class FirebaseDatabase Service {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Ottiene il riferimento alla collezione dell'utente corrente
  String? get _userId => FirebaseAuth.instance.currentUser?.uid;
  
  CollectionReference get _personeRef => 
    _firestore.collection('users').doc(_userId).collection('persone');
  
  CollectionReference get _medicinaliRef => 
    _firestore.collection('users').doc(_userId).collection('medicinali');
  
  CollectionReference get _malattieRef => 
    _firestore.collection('users').doc(_userId).collection('malattie');

  // Persone
  Future<String> insertPersona(Persona persona) async {
    if (_userId == null) throw Exception('Utente non autenticato');
    
    final docRef = await _personeRef.add({
      'nome': persona.nome,
      'dataNascita': persona.dataNascita,
      'createdAt': FieldValue.serverTimestamp(),
    });
    
    return docRef.id;
  }

  Future<List<Persona>> getPersone() async {
    if (_userId == null) return [];
    
    final snapshot = await _personeRef.orderBy('createdAt').get();
    return snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return Persona(
        id: int.tryParse(doc.id) ?? doc.id.hashCode,
        nome: data['nome'] ?? '',
        dataNascita: data['dataNascita'] ?? '',
      );
    }).toList();
  }

  Future<void> deletePersona(int id) async {
    if (_userId == null) throw Exception('Utente non autenticato');
    
    final snapshot = await _personeRef.get();
    for (var doc in snapshot.docs) {
      if (doc.id.hashCode == id || int.tryParse(doc.id) == id) {
        await doc.reference.delete();
        break;
      }
    }
  }

  // Medicinali
  Future<String> insertMedicinale(Medicinale medicinale) async {
    if (_userId == null) throw Exception('Utente non autenticato');
    
    final docRef = await _medicinaliRef.add({
      'nome': medicinale.nome,
      'descrizione': medicinale.descrizione,
      'frequenza': medicinale.frequenza,
      'createdAt': FieldValue.serverTimestamp(),
    });
    
    return docRef.id;
  }

  Future<List<Medicinale>> getMedicinali() async {
    if (_userId == null) return [];
    
    final snapshot = await _medicinaliRef.orderBy('createdAt').get();
    return snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return Medicinale(
        id: int.tryParse(doc.id) ?? doc.id.hashCode,
        nome: data['nome'] ?? '',
        descrizione: data['descrizione'] ?? '',
        frequenza: data['frequenza'] ?? '',
      );
    }).toList();
  }

  Future<void> deleteMedicinale(int id) async {
    if (_userId == null) throw Exception('Utente non autenticato');
    
    final snapshot = await _medicinaliRef.get();
    for (var doc in snapshot.docs) {
      if (doc.id.hashCode == id || int.tryParse(doc.id) == id) {
        await doc.reference.delete();
        break;
      }
    }
  }

  // Malattie
  Future<String> insertMalattia(Malattia malattia) async {
    if (_userId == null) throw Exception('Utente non autenticato');
    
    final docRef = await _malattieRef.add({
      'nome': malattia.nome,
      'dataInizio': malattia.dataInizio,
      'dataFine': malattia.dataFine,
      'personaId': malattia.personaId,
      'misurazioni': malattia.misurazioni.map((m) => m.toMap()).toList(),
      'somministrazioni': malattia.somministrazioni.map((s) => s.toMap()).toList(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    
    return docRef.id;
  }

  Future<List<Malattia>> getMalattie() async {
    if (_userId == null) return [];
    
    final snapshot = await _malattieRef.orderBy('createdAt', descending: true).get();
    return snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return Malattia(
        id: int.tryParse(doc.id) ?? doc.id.hashCode,
        nome: data['nome'] ?? '',
        dataInizio: data['dataInizio'] ?? '',
        dataFine: data['dataFine'],
        personaId: data['personaId'] ?? 0,
        misurazioni: (data['misurazioni'] as List?)
            ?.map((m) => MisurazioneFebbre.fromMap(m as Map<String, dynamic>))
            .toList() ?? [],
        somministrazioni: (data['somministrazioni'] as List?)
            ?.map((s) => SomministrazioneMedicina.fromMap(s as Map<String, dynamic>))
            .toList() ?? [],
      );
    }).toList();
  }

  Future<void> deleteMalattia(int id) async {
    if (_userId == null) throw Exception('Utente non autenticato');
    
    final snapshot = await _malattieRef.get();
    for (var doc in snapshot.docs) {
      if (doc.id.hashCode == id || int.tryParse(doc.id) == id) {
        await doc.reference.delete();
        break;
      }
    }
  }

  // Misurazioni Febbre
  Future<String> insertMisurazioneFebbre(MisurazioneFebbre misurazione) async {
    if (_userId == null) throw Exception('Utente non autenticato');
    
    final snapshot = await _malattieRef.get();
    for (var doc in snapshot.docs) {
      if (doc.id.hashCode == misurazione.malattiaId || int.tryParse(doc.id) == misurazione.malattiaId) {
        final data = doc.data() as Map<String, dynamic>;
        List<dynamic> misurazioni = List.from(data['misurazioni'] ?? []);
        
        int newId = misurazioni.isEmpty ? 1 : 
          misurazioni.map((m) => (m['id'] as int?) ?? 0).reduce((a, b) => a > b ? a : b) + 1;
        
        misurazioni.add({
          'id': newId,
          'malattiaId': misurazione.malattiaId,
          'ora': misurazione.ora,
          'valore': misurazione.valore,
        });
        
        await doc.reference.update({'misurazioni': misurazioni});
        return newId.toString();
      }
    }
    throw Exception('Malattia non trovata');
  }

  Future<List<MisurazioneFebbre>> getMisurazioniByMalattia(int malattiaId) async {
    if (_userId == null) return [];
    
    final snapshot = await _malattieRef.get();
    for (var doc in snapshot.docs) {
      if (doc.id.hashCode == malattiaId || int.tryParse(doc.id) == malattiaId) {
        final data = doc.data() as Map<String, dynamic>;
        List<dynamic> misurazioni = data['misurazioni'] ?? [];
        return misurazioni.map((m) => MisurazioneFebbre.fromMap(m as Map<String, dynamic>)).toList();
      }
    }
    return [];
  }

  // Somministrazioni Medicina
  Future<String> insertSomministrazione(SomministrazioneMedicina somministrazione) async {
    if (_userId == null) throw Exception('Utente non autenticato');
    
    final snapshot = await _malattieRef.get();
    for (var doc in snapshot.docs) {
      if (doc.id.hashCode == somministrazione.malattiaId || int.tryParse(doc.id) == somministrazione.malattiaId) {
        final data = doc.data() as Map<String, dynamic>;
        List<dynamic> somministrazioni = List.from(data['somministrazioni'] ?? []);
        
        int newId = somministrazioni.isEmpty ? 1 : 
          somministrazioni.map((s) => (s['id'] as int?) ?? 0).reduce((a, b) => a > b ? a : b) + 1;
        
        somministrazioni.add({
          'id': newId,
          'malattiaId': somministrazione.malattiaId,
          'ora': somministrazione.ora,
          'medicinaleId': somministrazione.medicinaleId,
        });
        
        await doc.reference.update({'somministrazioni': somministrazioni});
        return newId.toString();
      }
    }
    throw Exception('Malattia non trovata');
  }

  Future<List<SomministrazioneMedicina>> getSomministrazioniByMalattia(int malattiaId) async {
    if (_userId == null) return [];
    
    final snapshot = await _malattieRef.get();
    for (var doc in snapshot.docs) {
      if (doc.id.hashCode == malattiaId || int.tryParse(doc.id) == malattiaId) {
        final data = doc.data() as Map<String, dynamic>;
        List<dynamic> somministrazioni = data['somministrazioni'] ?? [];
        return somministrazioni.map((s) => SomministrazioneMedicina.fromMap(s as Map<String, dynamic>)).toList();
      }
    }
    return [];
  }
}
