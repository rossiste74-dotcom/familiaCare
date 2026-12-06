import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/persona.dart';
import '../models/medicinale.dart';
import '../models/malattia.dart';
import '../models/misurazione_crescita.dart';
import '../models/attivita_sportiva.dart';
import 'database_service.dart';

class FirebaseDatabaseService extends DatabaseService {
  FirebaseDatabaseService() : super.base();
  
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
  @override
  Future<int> insertPersona(Persona persona) async {
    if (_userId == null) throw Exception('Utente non autenticato');
    
    final docRef = await _personeRef.add({
      'nome': persona.nome,
      'dataNascita': persona.dataNascita,
      'sesso': persona.sesso,
      'allergie': persona.allergie,
      'intolleranze': persona.intolleranze,
      'ultimaAnalisiAi': persona.ultimaAnalisiAi,
      'misurazioniCrescita': persona.misurazioniCrescita.map((m) => m.toMap()).toList(),
      'attivitaSportive': persona.attivitaSportive.map((a) => a.toMap()).toList(),
      'preferenzaAllenamento': persona.preferenzaAllenamento,
      'durataAllenamento': persona.durataAllenamento,
      'createdAt': FieldValue.serverTimestamp(),
    });
    
    // Salva anche un ID numerico consistente per compatibilità cross-platform
    int generatedId = docRef.id.hashCode;
    await docRef.update({'numericId': generatedId});
    
    return generatedId;
  }

  @override
  Future<List<Persona>> getPersone() async {
    if (_userId == null) return [];
    
    final snapshot = await _personeRef.orderBy('createdAt').get();
    return snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return Persona(
        id: data['numericId'] ?? (int.tryParse(doc.id) ?? doc.id.hashCode),
        nome: data['nome'] ?? '',
        dataNascita: data['dataNascita'] ?? '',
        sesso: data['sesso'],
        allergie: data['allergie'],
        intolleranze: data['intolleranze'],
        ultimaAnalisiAi: data['ultimaAnalisiAi'],
        misurazioniCrescita: (data['misurazioniCrescita'] as List?)
            ?.map((m) => MisurazioneCrescita.fromMap(m as Map<String, dynamic>))
            .toList() ?? [],
        attivitaSportive: (data['attivitaSportive'] as List?)
            ?.map((a) => AttivitaSportiva.fromMap(a as Map<String, dynamic>))
            .toList() ?? (data['sportPraticati'] != null ? [
               AttivitaSportiva(
                 sport: data['sportPraticati'],
                 kmOreSettimanali: data['kmOreSettimanali'] ?? '',
                 obiettivi: data['obiettiviSportivi'] ?? ''
               )
            ] : []),
        preferenzaAllenamento: data['preferenzaAllenamento'],
        durataAllenamento: data['durataAllenamento'],
      );
    }).toList();
  }

  @override
  Future<int> deletePersona(int id) async {
    if (_userId == null) throw Exception('Utente non autenticato');
    
    final snapshot = await _personeRef.get();
    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['numericId'] == id || doc.id.hashCode == id || int.tryParse(doc.id) == id) {
        await doc.reference.delete();
        break;
      }
    }
    return 1;
  }

  @override
  Future<int> updatePersona(Persona persona) async {
    if (_userId == null) throw Exception('Utente non autenticato');
    
    final snapshot = await _personeRef.get();
    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['numericId'] == persona.id || doc.id.hashCode == persona.id || int.tryParse(doc.id) == persona.id) {
        await doc.reference.update({
          'nome': persona.nome,
          'dataNascita': persona.dataNascita,
          'sesso': persona.sesso,
          'allergie': persona.allergie,
          'intolleranze': persona.intolleranze,
          'ultimaAnalisiAi': persona.ultimaAnalisiAi,
          'misurazioniCrescita': persona.misurazioniCrescita.map((m) => m.toMap()).toList(),
          'attivitaSportive': persona.attivitaSportive.map((a) => a.toMap()).toList(),
          'preferenzaAllenamento': persona.preferenzaAllenamento,
          'durataAllenamento': persona.durataAllenamento,
        });
        return 1;
      }
    }
    return 0;
  }

  // Medicinali
  @override
  Future<int> insertMedicinale(Medicinale medicinale) async {
    if (_userId == null) throw Exception('Utente non autenticato');
    
    final docRef = await _medicinaliRef.add({
      'nome': medicinale.nome,
      'descrizione': medicinale.descrizione,
      'fasceDose': medicinale.fasceDose.map((f) => f.toMap()).toList(),
      'categoria': medicinale.categoria,
      'createdAt': FieldValue.serverTimestamp(),
    });
    
    // Salva anche l'hashCode nel documento per riferimenti futuri
    int generatedId = docRef.id.hashCode;
    await docRef.update({'numericId': generatedId});
    
    return generatedId;
  }

  @override
  Future<List<Medicinale>> getMedicinali() async {
    if (_userId == null) return [];
    
    final snapshot = await _medicinaliRef.orderBy('createdAt').get();
    return snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return Medicinale(
        id: data['numericId'] ?? (int.tryParse(doc.id) ?? doc.id.hashCode),
        nome: data['nome'] ?? '',
        descrizione: data['descrizione'] ?? '',
        fasceDose: (data['fasceDose'] as List<dynamic>?)?.map((f) => DoseFasciaEta.fromMap(f)).toList() ?? [],
        categoria: data['categoria'] ?? 'Altro',
      );
    }).toList();
  }

  @override
  Future<int> deleteMedicinale(int id) async {
    if (_userId == null) throw Exception('Utente non autenticato');
    
    final snapshot = await _medicinaliRef.get();
    for (var doc in snapshot.docs) {
      if (doc.id.hashCode == id || int.tryParse(doc.id) == id) {
        await doc.reference.delete();
        break;
      }
    }
    return 1;
  }

  @override
  Future<int> updateMedicinale(Medicinale medicinale) async {
    if (_userId == null) throw Exception('Utente non autenticato');
    
    final snapshot = await _medicinaliRef.get();
    for (var doc in snapshot.docs) {
      if (doc.id.hashCode == medicinale.id || int.tryParse(doc.id) == medicinale.id) {
        await doc.reference.update({
          'nome': medicinale.nome,
          'descrizione': medicinale.descrizione,
          'fasceDose': medicinale.fasceDose.map((f) => f.toMap()).toList(),
          'categoria': medicinale.categoria,
        });
        break;
      }
    }
    return 1;
  }

  // Malattie
  @override
  Future<int> insertMalattia(Malattia malattia) async {
    if (_userId == null) throw Exception('Utente non autenticato');
    
    final docRef = await _malattieRef.add({
      'nome': malattia.nome,
      'dataInizio': malattia.dataInizio,
      'dataFine': malattia.dataFine,
      'personaId': malattia.personaId,
      'descrizioni': malattia.descrizioni.map((d) => d.toMap()).toList(),
      'terapie': malattia.terapie.map((t) => t.toMap()).toList(),
      'misurazioni': malattia.misurazioni.map((m) => m.toMap()).toList(),
      'somministrazioni': malattia.somministrazioni.map((s) => s.toMap()).toList(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    
    // Salva anche un ID numerico consistente per compatibilità cross-platform
    int generatedId = docRef.id.hashCode;
    await docRef.update({'numericId': generatedId});
    
    return generatedId;
  }

  @override
  Future<List<Malattia>> getMalattie() async {
    if (_userId == null) return [];
    
    final snapshot = await _malattieRef.orderBy('createdAt', descending: true).get();
    return snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return Malattia(
        id: data['numericId'] ?? (int.tryParse(doc.id) ?? doc.id.hashCode),
        nome: data['nome'] ?? '',
        dataInizio: data['dataInizio'] ?? '',
        dataFine: data['dataFine'],
        personaId: data['personaId'] ?? 0,
        descrizioni: (data['descrizioni'] as List?)
            ?.map((d) => NotaDescrizione.fromMap(d as Map<String, dynamic>))
            .toList() ?? [],
        terapie: (data['terapie'] as List?)
            ?.map((t) => NotaTerapia.fromMap(t as Map<String, dynamic>))
            .toList() ?? [],
        misurazioni: (data['misurazioni'] as List?)
            ?.map((m) => MisurazioneFebbre.fromMap(m as Map<String, dynamic>))
            .toList() ?? [],
        somministrazioni: (data['somministrazioni'] as List?)
            ?.map((s) => SomministrazioneMedicina.fromMap(s as Map<String, dynamic>))
            .toList() ?? [],
      );
    }).toList();
  }

  @override
  Future<int> deleteMalattia(int id) async {
    if (_userId == null) throw Exception('Utente non autenticato');
    
    final snapshot = await _malattieRef.get();
    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['numericId'] == id || doc.id.hashCode == id || int.tryParse(doc.id) == id) {
        await doc.reference.delete();
        break;
      }
    }
    return 1;
  }

  @override
  Future<int> updateMalattia(Malattia malattia) async {
    if (_userId == null) throw Exception('Utente non autenticato');
    
    final snapshot = await _malattieRef.get();
    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['numericId'] == malattia.id || doc.id.hashCode == malattia.id || int.tryParse(doc.id) == malattia.id) {
        await doc.reference.update({
          'nome': malattia.nome,
          'dataInizio': malattia.dataInizio,
          'dataFine': malattia.dataFine,
          'personaId': malattia.personaId,
          'descrizioni': malattia.descrizioni.map((d) => d.toMap()).toList(),
          'terapie': malattia.terapie.map((t) => t.toMap()).toList(),
          'misurazioni': malattia.misurazioni.map((m) => m.toMap()).toList(),
          'somministrazioni': malattia.somministrazioni.map((s) => s.toMap()).toList(),
        });
        break;
      }
    }
    return 1;
  }

  // Misurazioni Febbre
  @override
  Future<int> insertMisurazioneFebbre(MisurazioneFebbre misurazione) async {
    if (_userId == null) throw Exception('Utente non autenticato');
    
    final snapshot = await _malattieRef.get();
    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['numericId'] == misurazione.malattiaId || doc.id.hashCode == misurazione.malattiaId || int.tryParse(doc.id) == misurazione.malattiaId) {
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
        return newId;
      }
    }
    throw Exception('Malattia non trovata');
  }

  @override
  Future<List<MisurazioneFebbre>> getMisurazioniByMalattia(int malattiaId) async {
    if (_userId == null) return [];
    
    final snapshot = await _malattieRef.get();
    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['numericId'] == malattiaId || doc.id.hashCode == malattiaId || int.tryParse(doc.id) == malattiaId) {
        List<dynamic> misurazioni = data['misurazioni'] ?? [];
        return misurazioni.map((m) => MisurazioneFebbre.fromMap(m as Map<String, dynamic>)).toList();
      }
    }
    return [];
  }

  // Somministrazioni Medicina
  @override
  Future<int> insertSomministrazione(SomministrazioneMedicina somministrazione) async {
    if (_userId == null) throw Exception('Utente non autenticato');
    
    final snapshot = await _malattieRef.get();
    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['numericId'] == somministrazione.malattiaId || doc.id.hashCode == somministrazione.malattiaId || int.tryParse(doc.id) == somministrazione.malattiaId) {
        List<dynamic> somministrazioni = List.from(data['somministrazioni'] ?? []);
        
        int newId = somministrazioni.isEmpty ? 1 : 
          somministrazioni.map((s) => (s['id'] as int?) ?? 0).reduce((a, b) => a > b ? a : b) + 1;
        
        somministrazioni.add({
          'id': newId,
          'malattiaId': somministrazione.malattiaId,
          'ora': somministrazione.ora,
          'medicinaleId': somministrazione.medicinaleId,
          'dose': somministrazione.dose,
          'frequenzaOre': somministrazione.frequenzaOre,
        });
        
        await doc.reference.update({'somministrazioni': somministrazioni});
        return newId;
      }
    }
    throw Exception('Malattia non trovata');
  }

  @override
  Future<List<SomministrazioneMedicina>> getSomministrazioniByMalattia(int malattiaId) async {
    if (_userId == null) return [];
    
    final snapshot = await _malattieRef.get();
    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['numericId'] == malattiaId || doc.id.hashCode == malattiaId || int.tryParse(doc.id) == malattiaId) {
        List<dynamic> somministrazioni = data['somministrazioni'] ?? [];
        return somministrazioni.map((s) => SomministrazioneMedicina.fromMap(s as Map<String, dynamic>)).toList();
      }
    }
    return [];
  }

  // Misurazioni Crescita
  @override
  Future<int> insertMisurazioneCrescita(MisurazioneCrescita misurazione) async {
    if (_userId == null) throw Exception('Utente non autenticato');
    
    final snapshot = await _personeRef.get();
    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['numericId'] == misurazione.personaId || doc.id.hashCode == misurazione.personaId || int.tryParse(doc.id) == misurazione.personaId) {
        List<dynamic> misurazioni = List.from(data['misurazioniCrescita'] ?? []);
        
        int newId = misurazioni.isEmpty ? 1 : 
          misurazioni.map((m) => (m['id'] as int?) ?? 0).reduce((a, b) => a > b ? a : b) + 1;
        
        final nuovaMisurazioneMap = misurazione.copyWith(id: newId).toMap();
        misurazioni.add(nuovaMisurazioneMap);
        
        await doc.reference.update({'misurazioniCrescita': misurazioni});
        return newId;
      }
    }
    throw Exception('Persona non trovata');
  }

  @override
  Future<List<MisurazioneCrescita>> getMisurazioniCrescitaByPersona(int personaId) async {
    if (_userId == null) return [];
    
    final snapshot = await _personeRef.get();
    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['numericId'] == personaId || doc.id.hashCode == personaId || int.tryParse(doc.id) == personaId) {
        List<dynamic> misurazioni = data['misurazioniCrescita'] ?? [];
        return misurazioni.map((m) => MisurazioneCrescita.fromMap(m as Map<String, dynamic>)).toList();
      }
    }
    return [];
  }

  @override
  Future<int> deleteMisurazioneCrescita(int personaId, int misurazioneId) async {
    if (_userId == null) throw Exception('Utente non autenticato');
    
    final snapshot = await _personeRef.get();
    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['numericId'] == personaId || doc.id.hashCode == personaId || int.tryParse(doc.id) == personaId) {
        List<dynamic> misurazioni = List.from(data['misurazioniCrescita'] ?? []);
        misurazioni.removeWhere((m) => m['id'] == misurazioneId);
        
        await doc.reference.update({'misurazioniCrescita': misurazioni});
        return 1;
      }
    }
    throw Exception('Persona non trovata');
  }
}
