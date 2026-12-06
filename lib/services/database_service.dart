import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/persona.dart';
import '../models/medicinale.dart';
import '../models/malattia.dart';
import '../models/misurazione_crescita.dart';
import 'firebase_database_service.dart';

// Factory per usare Firebase quando disponibile, altrimenti SharedPreferences
class DatabaseService {
  static DatabaseService? _instance;
  
  factory DatabaseService() {
    if (_instance == null) {
      // Se l'utente è loggato, usa Firebase
      if (FirebaseAuth.instance.currentUser != null) {
        return FirebaseDatabaseService();
      }
      // Altrimenti usa SharedPreferences
      _instance = DatabaseService.base();
    }
    return _instance!;
  }
  
  @protected
  DatabaseService.base();

  static const String _keyPersone = 'persone';
  static const String _keyMedicinali = 'medicinali';
  static const String _keyMalattie = 'malattie';

  // Persone
  Future<int> insertPersona(Persona persona) async {
    final prefs = await SharedPreferences.getInstance();
    List<Persona> persone = await getPersone();
    
    // Genera un nuovo ID
    int newId = persone.isEmpty ? 1 : persone.map((p) => p.id ?? 0).reduce((a, b) => a > b ? a : b) + 1;
    persona = Persona(
      id: newId, 
      nome: persona.nome, 
      dataNascita: persona.dataNascita,
      sesso: persona.sesso,
      allergie: persona.allergie,
      intolleranze: persona.intolleranze,
      misurazioniCrescita: persona.misurazioniCrescita,
      attivitaSportive: persona.attivitaSportive,
      preferenzaAllenamento: persona.preferenzaAllenamento,
      durataAllenamento: persona.durataAllenamento,
    );
    
    persone.add(persona);
    List<String> jsonList = persone.map((p) => jsonEncode(p.toMap())).toList();
    await prefs.setStringList(_keyPersone, jsonList);
    return newId;
  }

  Future<List<Persona>> getPersone() async {
    final prefs = await SharedPreferences.getInstance();
    List<String>? jsonList = prefs.getStringList(_keyPersone);
    if (jsonList == null) return [];
    return jsonList.map((json) => Persona.fromMap(jsonDecode(json))).toList();
  }

  Future<int> deletePersona(int id) async {
    final prefs = await SharedPreferences.getInstance();
    List<Persona> persone = await getPersone();
    persone.removeWhere((p) => p.id == id);
    List<String> jsonList = persone.map((p) => jsonEncode(p.toMap())).toList();
    await prefs.setStringList(_keyPersone, jsonList);
    return 1;
  }

  Future<int> updatePersona(Persona persona) async {
    final prefs = await SharedPreferences.getInstance();
    List<Persona> persone = await getPersone();
    int index = persone.indexWhere((p) => p.id == persona.id);
    if (index != -1) {
      persone[index] = persona;
      List<String> jsonList = persone.map((p) => jsonEncode(p.toMap())).toList();
      await prefs.setStringList(_keyPersone, jsonList);
      return 1;
    }
    return 0;
  }

  Future<Persona?> getPersonaById(int id) async {
    List<Persona> persone = await getPersone();
    try {
      return persone.firstWhere((p) => p.id == id);
    } catch (e) {
      return null;
    }
  }

  // Medicinali
  Future<int> insertMedicinale(Medicinale medicinale) async {
    final prefs = await SharedPreferences.getInstance();
    List<Medicinale> medicinali = await getMedicinali();
    
    int newId = medicinali.isEmpty ? 1 : medicinali.map((m) => m.id ?? 0).reduce((a, b) => a > b ? a : b) + 1;
    medicinale = Medicinale(
      id: newId,
      nome: medicinale.nome,
      descrizione: medicinale.descrizione,
      fasceDose: medicinale.fasceDose,
    );
    
    medicinali.add(medicinale);
    List<String> jsonList = medicinali.map((m) => jsonEncode(m.toMap())).toList();
    await prefs.setStringList(_keyMedicinali, jsonList);
    return newId;
  }

  Future<List<Medicinale>> getMedicinali() async {
    final prefs = await SharedPreferences.getInstance();
    List<String>? jsonList = prefs.getStringList(_keyMedicinali);
    if (jsonList == null) return [];
    return jsonList.map((json) => Medicinale.fromMap(jsonDecode(json))).toList();
  }

  Future<int> deleteMedicinale(int id) async {
    final prefs = await SharedPreferences.getInstance();
    List<Medicinale> medicinali = await getMedicinali();
    medicinali.removeWhere((m) => m.id == id);
    List<String> jsonList = medicinali.map((m) => jsonEncode(m.toMap())).toList();
    await prefs.setStringList(_keyMedicinali, jsonList);
    return 1;
  }

  Future<int> updateMedicinale(Medicinale medicinale) async {
    final prefs = await SharedPreferences.getInstance();
    List<Medicinale> medicinali = await getMedicinali();
    int index = medicinali.indexWhere((m) => m.id == medicinale.id);
    if (index != -1) {
      medicinali[index] = medicinale;
      List<String> jsonList = medicinali.map((m) => jsonEncode(m.toMap())).toList();
      await prefs.setStringList(_keyMedicinali, jsonList);
    }
    return 1;
  }

  // Malattie
  Future<int> insertMalattia(Malattia malattia) async {
    final prefs = await SharedPreferences.getInstance();
    List<Malattia> malattie = await getMalattie();
    
    int newId = malattie.isEmpty ? 1 : malattie.map((m) => m.id ?? 0).reduce((a, b) => a > b ? a : b) + 1;
    malattia = Malattia(
      id: newId,
      nome: malattia.nome,
      dataInizio: malattia.dataInizio,
      dataFine: malattia.dataFine,
      personaId: malattia.personaId,
      descrizioni: malattia.descrizioni,
      terapie: malattia.terapie,
      misurazioni: malattia.misurazioni,
      somministrazioni: malattia.somministrazioni,
    );
    
    malattie.add(malattia);
    List<String> jsonList = malattie.map((m) => jsonEncode(m.toMap())).toList();
    await prefs.setStringList(_keyMalattie, jsonList);
    return newId;
  }

  Future<List<Malattia>> getMalattie() async {
    final prefs = await SharedPreferences.getInstance();
    List<String>? jsonList = prefs.getStringList(_keyMalattie);
    if (jsonList == null) return [];
    return jsonList.map((json) => Malattia.fromMap(jsonDecode(json))).toList();
  }

  Future<Malattia?> getMalattiaById(String id) async {
    List<Malattia> malattie = await getMalattie();
    try {
      int intId = int.parse(id);
      return malattie.firstWhere(
        (m) => m.id == intId,
        orElse: () => throw Exception('Malattia non trovata'),
      );
    } catch (e) {
      return null;
    }
  }

  Future<int> deleteMalattia(int id) async {
    final prefs = await SharedPreferences.getInstance();
    List<Malattia> malattie = await getMalattie();
    malattie.removeWhere((m) => m.id == id);
    List<String> jsonList = malattie.map((m) => jsonEncode(m.toMap())).toList();
    await prefs.setStringList(_keyMalattie, jsonList);
    return 1;
  }

  Future<int> updateMalattia(Malattia malattia) async {
    final prefs = await SharedPreferences.getInstance();
    List<Malattia> malattie = await getMalattie();
    int index = malattie.indexWhere((m) => m.id == malattia.id);
    if (index != -1) {
      malattie[index] = malattia;
      List<String> jsonList = malattie.map((m) => jsonEncode(m.toMap())).toList();
      await prefs.setStringList(_keyMalattie, jsonList);
    }
    return 1;
  }

  // Misurazioni Febbre
  Future<int> insertMisurazioneFebbre(MisurazioneFebbre misurazione) async {
    final prefs = await SharedPreferences.getInstance();
    List<Malattia> malattie = await getMalattie();
    
    int malattiaIndex = malattie.indexWhere((m) => m.id == misurazione.malattiaId);
    if (malattiaIndex == -1) return -1;
    
    Malattia malattia = malattie[malattiaIndex];
    int newId = malattia.misurazioni.isEmpty ? 1 : 
      malattia.misurazioni.map((m) => m.id ?? 0).reduce((a, b) => a > b ? a : b) + 1;
    
    MisurazioneFebbre nuovaMisurazione = MisurazioneFebbre(
      id: newId,
      malattiaId: misurazione.malattiaId,
      ora: misurazione.ora,
      valore: misurazione.valore,
    );
    
    List<MisurazioneFebbre> nuoveMisurazioni = List.from(malattia.misurazioni);
    nuoveMisurazioni.add(nuovaMisurazione);
    
    Malattia malattiaAggiornata = Malattia(
      id: malattia.id,
      nome: malattia.nome,
      dataInizio: malattia.dataInizio,
      dataFine: malattia.dataFine,
      personaId: malattia.personaId,
      misurazioni: nuoveMisurazioni,
      somministrazioni: malattia.somministrazioni,
    );
    
    malattie[malattiaIndex] = malattiaAggiornata;
    List<String> jsonList = malattie.map((m) => jsonEncode(m.toMap())).toList();
    await prefs.setStringList(_keyMalattie, jsonList);
    return newId;
  }

  Future<List<MisurazioneFebbre>> getMisurazioniByMalattia(int malattiaId) async {
    List<Malattia> malattie = await getMalattie();
    try {
      Malattia malattia = malattie.firstWhere((m) => m.id == malattiaId);
      return malattia.misurazioni;
    } catch (e) {
      return [];
    }
  }

  // Somministrazioni Medicina
  Future<int> insertSomministrazione(SomministrazioneMedicina somministrazione) async {
    final prefs = await SharedPreferences.getInstance();
    List<Malattia> malattie = await getMalattie();
    
    int malattiaIndex = malattie.indexWhere((m) => m.id == somministrazione.malattiaId);
    if (malattiaIndex == -1) return -1;
    
    Malattia malattia = malattie[malattiaIndex];
    int newId = malattia.somministrazioni.isEmpty ? 1 : 
      malattia.somministrazioni.map((s) => s.id ?? 0).reduce((a, b) => a > b ? a : b) + 1;
    
    SomministrazioneMedicina nuovaSomministrazione = SomministrazioneMedicina(
      id: newId,
      malattiaId: somministrazione.malattiaId,
      ora: somministrazione.ora,
      medicinaleId: somministrazione.medicinaleId,
      dose: somministrazione.dose,
      frequenzaOre: somministrazione.frequenzaOre,
    );
    
    List<SomministrazioneMedicina> nuoveSomministrazioni = List.from(malattia.somministrazioni);
    nuoveSomministrazioni.add(nuovaSomministrazione);
    
    Malattia malattiaAggiornata = Malattia(
      id: malattia.id,
      nome: malattia.nome,
      dataInizio: malattia.dataInizio,
      dataFine: malattia.dataFine,
      personaId: malattia.personaId,
      misurazioni: malattia.misurazioni,
      somministrazioni: nuoveSomministrazioni,
    );
    
    malattie[malattiaIndex] = malattiaAggiornata;
    List<String> jsonList = malattie.map((m) => jsonEncode(m.toMap())).toList();
    await prefs.setStringList(_keyMalattie, jsonList);
    return newId;
  }

  Future<List<SomministrazioneMedicina>> getSomministrazioniByMalattia(int malattiaId) async {
    List<Malattia> malattie = await getMalattie();
    try {
      Malattia malattia = malattie.firstWhere((m) => m.id == malattiaId);
      return malattia.somministrazioni;
    } catch (e) {
      return [];
    }
  }

  // Misurazioni Crescita
  Future<int> insertMisurazioneCrescita(MisurazioneCrescita misurazione) async {
    final prefs = await SharedPreferences.getInstance();
    List<Persona> persone = await getPersone();
    
    int personaIndex = persone.indexWhere((p) => p.id == misurazione.personaId);
    if (personaIndex == -1) return -1;
    
    Persona persona = persone[personaIndex];
    int newId = persona.misurazioniCrescita.isEmpty ? 1 : 
      persona.misurazioniCrescita.map((m) => m.id ?? 0).reduce((a, b) => a > b ? a : b) + 1;
    
    MisurazioneCrescita nuovaMisurazione = misurazione.copyWith(id: newId);
    
    List<MisurazioneCrescita> nuoveMisurazioni = List.from(persona.misurazioniCrescita);
    nuoveMisurazioni.add(nuovaMisurazione);
    
    Persona personaAggiornata = persona.copyWith(misurazioniCrescita: nuoveMisurazioni);
    
    persone[personaIndex] = personaAggiornata;
    List<String> jsonList = persone.map((p) => jsonEncode(p.toMap())).toList();
    await prefs.setStringList(_keyPersone, jsonList);
    return newId;
  }

  Future<List<MisurazioneCrescita>> getMisurazioniCrescitaByPersona(int personaId) async {
    List<Persona> persone = await getPersone();
    try {
      Persona persona = persone.firstWhere((p) => p.id == personaId);
      return persona.misurazioniCrescita;
    } catch (e) {
      return [];
    }
  }

  Future<int> deleteMisurazioneCrescita(int personaId, int misurazioneId) async {
    final prefs = await SharedPreferences.getInstance();
    List<Persona> persone = await getPersone();
    
    int personaIndex = persone.indexWhere((p) => p.id == personaId);
    if (personaIndex == -1) return -1;
    
    Persona persona = persone[personaIndex];
    List<MisurazioneCrescita> nuoveMisurazioni = List.from(persona.misurazioniCrescita);
    nuoveMisurazioni.removeWhere((m) => m.id == misurazioneId);
    
    Persona personaAggiornata = persona.copyWith(misurazioniCrescita: nuoveMisurazioni);
    
    persone[personaIndex] = personaAggiornata;
    List<String> jsonList = persone.map((p) => jsonEncode(p.toMap())).toList();
    await prefs.setStringList(_keyPersone, jsonList);
    return 1;
  }
}
