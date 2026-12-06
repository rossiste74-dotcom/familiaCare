import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/therapy_rule.dart';

class RulesService {
  static const String _keyRules = 'therapy_rules';

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  String? get _userId => Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser?.uid;

  // Regole predefinite del sistema
  static List<TherapyRule> get defaultRules => [
    TherapyRule(
      id: 'rule_dosage',
      name: 'Rilevamento Dosaggio',
      pattern: r'(\d+)\s*(mg|g|ml|compresse?|cucchiai?|gocce?)',
      type: RuleType.dosage,
      action: RuleAction.track,
      enabled: true,
    ),
    TherapyRule(
      id: 'rule_frequency_hours',
      name: 'Frequenza (ore)',
      pattern: r'ogni\s+(\d+)\s+or[ae]',
      type: RuleType.frequency,
      action: RuleAction.reminder,
      enabled: true,
    ),
    TherapyRule(
      id: 'rule_frequency_daily',
      name: 'Frequenza (volte al giorno)',
      pattern: r'(\d+)\s+volt[ae]\s+(al\s+giorno|\/giorno)',
      type: RuleType.frequency,
      action: RuleAction.reminder,
      enabled: true,
    ),
    TherapyRule(
      id: 'rule_duration_days',
      name: 'Durata (giorni)',
      pattern: r'per\s+(\d+)\s+giorn[oi]',
      type: RuleType.duration,
      action: RuleAction.track,
      enabled: true,
    ),
    TherapyRule(
      id: 'rule_duration_weeks',
      name: 'Durata (settimane)',
      pattern: r'per\s+(\d+)\s+settiman[ae]',
      type: RuleType.duration,
      action: RuleAction.track,
      enabled: true,
    ),
    TherapyRule(
      id: 'rule_timing_full_stomach',
      name: 'A stomaco pieno',
      pattern: r'(stomaco\s+pieno|dopo\s+[i]?\s*pasti?)',
      type: RuleType.timing,
      action: RuleAction.suggestion,
      enabled: true,
    ),
    TherapyRule(
      id: 'rule_timing_empty_stomach',
      name: 'A stomaco vuoto',
      pattern: r'(stomaco\s+vuoto|prima\s+d[ei]+\s*pasti?)',
      type: RuleType.timing,
      action: RuleAction.suggestion,
      enabled: true,
    ),
    TherapyRule(
      id: 'rule_max_dose',
      name: 'Dose massima',
      pattern: r'massimo\s+(\d+)',
      type: RuleType.maxDose,
      action: RuleAction.alert,
      enabled: true,
    ),
    TherapyRule(
      id: 'rule_interaction_antibiotics',
      name: 'Avviso Antibiotici',
      pattern: r'(antibiotico|amoxicillina|augmentin|zimox)',
      type: RuleType.interaction,
      action: RuleAction.alert,
      enabled: true,
      customMessage: '⚠️ Antibiotici: completare sempre il ciclo prescritto',
    ),
    TherapyRule(
      id: 'rule_interaction_paracetamol',
      name: 'Avviso Tachipirina/Paracetamolo',
      pattern: r'(tachipirina|paracetamolo)',
      type: RuleType.interaction,
      action: RuleAction.alert,
      enabled: true,
      customMessage: '⚠️ Dose massima giornaliera: 4g. Intervallo minimo: 4-6 ore',
    ),
    TherapyRule(
      id: 'rule_interaction_ibuprofen',
      name: 'Avviso Ibuprofene',
      pattern: r'(ibuprofene|brufen|nurofen)',
      type: RuleType.interaction,
      action: RuleAction.alert,
      enabled: true,
      customMessage: '⚠️ Assumere sempre a stomaco pieno per proteggere la mucosa gastrica',
    ),
    TherapyRule(
      id: 'rule_conditional_temperature',
      name: 'Frequenza condizionale (temperatura)',
      pattern: r'ogni\s+(\d+)\s+or[ae]\s+se\s+temperatura\s*([><=]+)\s*(\d+\.?\d*)',
      type: RuleType.conditional,
      action: RuleAction.reminder,
      enabled: true,
      customMessage: '🌡️ Somministrazione condizionata alla temperatura',
    ),
    TherapyRule(
      id: 'rule_conditional_fever',
      name: 'Al bisogno se febbre',
      pattern: r'al\s+bisogno\s+se\s+(febbre|temperatura)\s*([>>=]+)\s*(\d+\.?\d*)',
      type: RuleType.conditional,
      action: RuleAction.reminder,
      enabled: true,
      customMessage: '🌡️ Da somministrare solo in caso di febbre',
    ),
  ];

  List<TherapyRule> get _defaultRules => defaultRules;

  // Carica tutte le regole (predefinite + personalizzate)
  Future<List<TherapyRule>> getRules() async {
    if (_userId != null) {
      return await _getRulesFromFirebase();
    } else {
      return await _getRulesFromLocal();
    }
  }

  Future<List<TherapyRule>> _getRulesFromLocal() async {
    final prefs = await SharedPreferences.getInstance();
    List<String>? jsonList = prefs.getStringList(_keyRules);
    
    if (jsonList == null) {
      return _defaultRules;
    }
    
    List<TherapyRule> customRules = jsonList
        .map((json) => TherapyRule.fromMap(jsonDecode(json)))
        .toList();

    // Merge: default rules + custom rules
    Map<String, TherapyRule> rulesMap = {};
    
    // Prima aggiungi le default
    for (var rule in _defaultRules) {
      rulesMap[rule.id] = rule;
    }
    
    // Poi sovrascrivi/aggiungi le custom
    for (var rule in customRules) {
      rulesMap[rule.id] = rule;
    }
    
    return rulesMap.values.toList();
  }

  Future<List<TherapyRule>> _getRulesFromFirebase() async {
    try {
      var snapshot = await _firestore
          .collection('users')
          .doc(_userId)
          .collection('therapyRules')
          .get();

      if (snapshot.docs.isEmpty) {
        return _defaultRules;
      }

      List<TherapyRule> customRules = snapshot.docs
          .map((doc) => TherapyRule.fromMap(doc.data()))
          .toList();

      // Merge con default
      Map<String, TherapyRule> rulesMap = {};
      for (var rule in _defaultRules) {
        rulesMap[rule.id] = rule;
      }
      for (var rule in customRules) {
        rulesMap[rule.id] = rule;
      }
      
      return rulesMap.values.toList();
    } catch (e) {
      debugPrint('Errore caricamento regole da Firebase: $e');
      return await _getRulesFromLocal();
    }
  }

  // Salva regola
  Future<void> saveRule(TherapyRule rule) async {
    List<TherapyRule> rules = await getRules();
    
    // Rimuovi la vecchia versione se esiste
    rules.removeWhere((r) => r.id == rule.id);
    
    // Aggiungi la nuova
    rules.add(rule);

    // Salva locale
    final prefs = await SharedPreferences.getInstance();
    List<String> jsonList = rules.map((r) => jsonEncode(r.toMap())).toList();
    await prefs.setStringList(_keyRules, jsonList);

    // Salva Firebase
    if (_userId != null) {
      await _firestore
          .collection('users')
          .doc(_userId)
          .collection('therapyRules')
          .doc(rule.id)
          .set(rule.toMap());
    }
  }

  // Elimina regola
  Future<void> deleteRule(String ruleId) async {
    List<TherapyRule> rules = await getRules();
    rules.removeWhere((r) => r.id == ruleId);

    // Salva locale
    final prefs = await SharedPreferences.getInstance();
    List<String> jsonList = rules.map((r) => jsonEncode(r.toMap())).toList();
    await prefs.setStringList(_keyRules, jsonList);

    // Elimina da Firebase
    if (_userId != null) {
      await _firestore
          .collection('users')
          .doc(_userId)
          .collection('therapyRules')
          .doc(ruleId)
          .delete();
    }
  }

  // Attiva/disattiva regola
  Future<void> toggleRule(String ruleId, bool enabled) async {
    List<TherapyRule> rules = await getRules();
    int index = rules.indexWhere((r) => r.id == ruleId);
    
    if (index != -1) {
      rules[index] = rules[index].copyWith(enabled: enabled);
      await saveRule(rules[index]);
    }
  }

  // Ripristina regole predefinite
  Future<void> resetToDefaults() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyRules);

    if (_userId != null) {
      var snapshot = await _firestore
          .collection('users')
          .doc(_userId)
          .collection('therapyRules')
          .get();
      
      for (var doc in snapshot.docs) {
        await doc.reference.delete();
      }
      
      // Salva le default su Firebase
      for (var rule in _defaultRules) {
        await _firestore
            .collection('users')
            .doc(_userId)
            .collection('therapyRules')
            .doc(rule.id)
            .set(rule.toMap());
      }
    }
  }

  // Ottieni solo regole abilitate
  Future<List<TherapyRule>> getEnabledRules() async {
    List<TherapyRule> allRules = await getRules();
    return allRules.where((r) => r.enabled).toList();
  }
}
