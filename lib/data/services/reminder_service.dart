import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/scheduled_reminder.dart';
import '../models/therapy_rule.dart';
import 'therapy_parser.dart';

class ReminderService {
  static const String _keyReminders = 'scheduled_reminders';

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  String? get _userId => Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser?.uid;

  // Crea reminder automatici da una terapia
  Future<List<ScheduledReminder>> createRemindersFromTherapy({
    required String malattiaId,
    required String terapiaText,
    required String medicineName,
  }) async {
    TherapyAnalysis analysis = await TherapyParser.parseTherapy(terapiaText, medicineName: medicineName);
    List<ScheduledReminder> reminders = [];

    if (analysis.schedules.isEmpty) {
      return reminders;
    }

    for (ReminderSchedule schedule in analysis.schedules) {
      DateTime now = DateTime.now();
      DateTime startDate = schedule.startDate;
      DateTime endDate = schedule.endDate ?? now.add(const Duration(days: 30));

      // Pianifica solo la SUCCESSIVA (incrementale)
      DateTime nextReminderTime;
      
      if (startDate.isAfter(now)) {
        nextReminderTime = startDate;
      } else {
        // Se la somministrazione doveva già essere iniziata, calcola la prossima basata sull'intervallo
        nextReminderTime = startDate;
        while (nextReminderTime.isBefore(now)) {
          nextReminderTime = nextReminderTime.add(Duration(hours: schedule.intervalHours));
        }
      }

      if (nextReminderTime.isBefore(endDate)) {
        String reminderId = '${malattiaId}_${nextReminderTime.millisecondsSinceEpoch}';
        
        reminders.add(ScheduledReminder(
          id: reminderId,
          malattiaId: malattiaId,
          terapiaText: terapiaText,
          medicineName: medicineName,
          scheduledTime: nextReminderTime,
          type: 'medication',
          intervalHours: schedule.intervalHours,
          endDate: schedule.endDate,
          notes: schedule.timing,
        ));
      }
    }

    // Salva i reminder
    await _saveReminders(reminders);
    
    return reminders;
  }

  // Salva reminder (locale + Firebase se autenticato)
  Future<void> _saveReminders(List<ScheduledReminder> newReminders) async {
    // Carica reminder esistenti
    List<ScheduledReminder> existing = await getActiveReminders();
    
    // Aggiungi i nuovi
    existing.addAll(newReminders);
    
    // Rimuovi duplicati e vecchi
    Map<String, ScheduledReminder> uniqueReminders = {};
    DateTime now = DateTime.now();
    
    for (var reminder in existing) {
      if (reminder.scheduledTime.isAfter(now.subtract(Duration(hours: 24)))) {
        uniqueReminders[reminder.id] = reminder;
      }
    }

    List<ScheduledReminder> finalList = uniqueReminders.values.toList();

    // Salva locale
    final prefs = await SharedPreferences.getInstance();
    List<String> jsonList = finalList.map((r) => jsonEncode(r.toMap())).toList();
    await prefs.setStringList(_keyReminders, jsonList);

    // Salva su Firebase se autenticato
    if (_userId != null) {
      CollectionReference remindersRef = _firestore
          .collection('users')
          .doc(_userId)
          .collection('reminders');

      // Elimina vecchi reminder
      var oldReminders = await remindersRef
          .where('scheduledTime', isLessThan: now.subtract(const Duration(days: 1)).toIso8601String())
          .get();
      
      for (var doc in oldReminders.docs) {
        await doc.reference.delete();
      }

      // Aggiungi nuovi
      for (var reminder in newReminders) {
        await remindersRef.doc(reminder.id).set(reminder.toMap());
      }
    }
  }

  // Ottieni reminder attivi
  Future<List<ScheduledReminder>> getActiveReminders() async {
    if (_userId != null) {
      return await _getRemindersFromFirebase();
    } else {
      return await _getRemindersFromLocal();
    }
  }

  Future<List<ScheduledReminder>> _getRemindersFromLocal() async {
    final prefs = await SharedPreferences.getInstance();
    List<String>? jsonList = prefs.getStringList(_keyReminders);
    
    if (jsonList == null) return [];
    
    List<ScheduledReminder> reminders = jsonList
        .map((json) => ScheduledReminder.fromMap(jsonDecode(json)))
        .toList();

    // Filtra solo futuri o recenti
    DateTime threshold = DateTime.now().subtract(const Duration(hours: 24));
    return reminders.where((r) => r.scheduledTime.isAfter(threshold)).toList();
  }

  Future<List<ScheduledReminder>> _getRemindersFromFirebase() async {
    try {
      DateTime threshold = DateTime.now().subtract(const Duration(hours: 24));
      
      var snapshot = await _firestore
          .collection('users')
          .doc(_userId)
          .collection('reminders')
          .where('scheduledTime', isGreaterThan: threshold.toIso8601String())
          .orderBy('scheduledTime')
          .get();

      return snapshot.docs
          .map((doc) => ScheduledReminder.fromMap(doc.data()))
          .toList();
    } catch (e) {
      debugPrint('Errore caricamento reminder da Firebase: $e');
      return await _getRemindersFromLocal();
    }
  }

  // Ottieni prossimi reminder (per dashboard)
  Future<List<ScheduledReminder>> getUpcomingReminders({int limit = 10}) async {
    List<ScheduledReminder> all = await getActiveReminders();
    DateTime now = DateTime.now();
    
    // Filtra solo futuri e non completati
    List<ScheduledReminder> upcoming = all
        .where((r) => r.scheduledTime.isAfter(now) && !r.completed)
        .toList();

    // Ordina per data
    upcoming.sort((a, b) => a.scheduledTime.compareTo(b.scheduledTime));

    return upcoming.take(limit).toList();
  }

  // Ottieni reminder di oggi
  Future<List<ScheduledReminder>> getTodayReminders() async {
    List<ScheduledReminder> all = await getActiveReminders();
    DateTime now = DateTime.now();
    DateTime startOfDay = DateTime(now.year, now.month, now.day);
    DateTime endOfDay = startOfDay.add(const Duration(days: 1));

    return all.where((r) => 
      r.scheduledTime.isAfter(startOfDay) && 
      r.scheduledTime.isBefore(endOfDay)
    ).toList()..sort((a, b) => a.scheduledTime.compareTo(b.scheduledTime));
  }

  // Segna reminder come completato
  Future<void> completeReminder(String reminderId) async {
    List<ScheduledReminder> reminders = await getActiveReminders();
    
    int index = reminders.indexWhere((r) => r.id == reminderId);
    if (index != -1) {
      final completedReminder = reminders[index];
      reminders[index] = completedReminder.copyWith(completed: true);
      
      // Se è una cura in corso con intervallo, programma la SUCCESSIVA
      if (completedReminder.type == 'medication' && 
          completedReminder.intervalHours != null) {
        
        DateTime nextTime = completedReminder.scheduledTime.add(
          Duration(hours: completedReminder.intervalHours!)
        );
        
        // Verifica se la terapia è ancora valida (prima del endDate se presente)
        bool therapyOngoing = completedReminder.endDate == null || 
                             nextTime.isBefore(completedReminder.endDate!);
        
        if (therapyOngoing) {
          String nextId = '${completedReminder.malattiaId}_${nextTime.millisecondsSinceEpoch}';
          
          // Verifica che non esista già un reminder simile per evitare duplicati
          if (!reminders.any((r) => r.id == nextId)) {
            reminders.add(ScheduledReminder(
              id: nextId,
              malattiaId: completedReminder.malattiaId,
              terapiaText: completedReminder.terapiaText,
              medicineName: completedReminder.medicineName,
              scheduledTime: nextTime,
              type: 'medication',
              intervalHours: completedReminder.intervalHours,
              endDate: completedReminder.endDate,
              notes: completedReminder.notes,
            ));
          }
        }
      }

      // Salva locale
      final prefs = await SharedPreferences.getInstance();
      List<String> jsonList = reminders.map((r) => jsonEncode(r.toMap())).toList();
      await prefs.setStringList(_keyReminders, jsonList);

      // Aggiorna Firebase
      if (_userId != null) {
        await _firestore
            .collection('users')
            .doc(_userId)
            .collection('reminders')
            .doc(reminderId)
            .update({'completed': true});
      }
    }
  }

  // Elimina un singolo reminder
  Future<void> deleteReminder(String reminderId) async {
    List<ScheduledReminder> reminders = await getActiveReminders();
    reminders.removeWhere((r) => r.id == reminderId);

    // Salva locale
    final prefs = await SharedPreferences.getInstance();
    List<String> jsonList = reminders.map((r) => jsonEncode(r.toMap())).toList();
    await prefs.setStringList(_keyReminders, jsonList);

    // Firebase
    if (_userId != null) {
      try {
        await _firestore
            .collection('users')
            .doc(_userId)
            .collection('reminders')
            .doc(reminderId)
            .delete();
      } catch (e) {
        debugPrint('Errore eliminazione reminder da Firebase: $e');
      }
    }
  }

  // Elimina reminder per una malattia
  Future<void> deleteRemindersForMalattia(String malattiaId) async {
    List<ScheduledReminder> reminders = await getActiveReminders();
    reminders.removeWhere((r) => r.malattiaId == malattiaId);

    // Salva locale
    final prefs = await SharedPreferences.getInstance();
    List<String> jsonList = reminders.map((r) => jsonEncode(r.toMap())).toList();
    await prefs.setStringList(_keyReminders, jsonList);

    // Firebase
    if (_userId != null) {
      var snapshot = await _firestore
          .collection('users')
          .doc(_userId)
          .collection('reminders')
          .where('malattiaId', isEqualTo: malattiaId)
          .get();
      
      for (var doc in snapshot.docs) {
        await doc.reference.delete();
      }
    }
  }

  // Genera eventi calendario
  Future<List<CalendarEvent>> getCalendarEvents({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    List<ScheduledReminder> reminders = await getActiveReminders();
    List<CalendarEvent> events = [];

    for (var reminder in reminders) {
      if (reminder.scheduledTime.isAfter(startDate) && 
          reminder.scheduledTime.isBefore(endDate)) {
        events.add(CalendarEvent(
          id: reminder.id,
          title: reminder.medicineName,
          description: reminder.terapiaText,
          startTime: reminder.scheduledTime,
          category: 'medication',
          relatedId: reminder.malattiaId,
        ));
      }
    }

    return events;
  }
}
