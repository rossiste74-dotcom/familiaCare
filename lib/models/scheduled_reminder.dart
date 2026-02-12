class ScheduledReminder {
  final String id;
  final String malattiaId;
  final String terapiaText;
  final String medicineName;
  final DateTime scheduledTime;
  final String type; // 'medication', 'checkup', 'therapy_end'
  final bool completed;
  final String? notes;
  final int? intervalHours;
  final DateTime? endDate; // Fine della terapia
  final bool? isConditional; // true se richiede verifica condizione
  final String? conditionParameter; // parametro da verificare
  final String? conditionOperator; // operatore di confronto
  final double? conditionValue; // valore soglia

  ScheduledReminder({
    required this.id,
    required this.malattiaId,
    required this.terapiaText,
    required this.medicineName,
    required this.scheduledTime,
    this.type = 'medication',
    this.completed = false,
    this.notes,
    this.intervalHours,
    this.endDate,
    this.isConditional,
    this.conditionParameter,
    this.conditionOperator,
    this.conditionValue,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'malattiaId': malattiaId,
      'terapiaText': terapiaText,
      'medicineName': medicineName,
      'scheduledTime': scheduledTime.toIso8601String(),
      'type': type,
      'completed': completed,
      'notes': notes,
      'intervalHours': intervalHours,
      'endDate': endDate?.toIso8601String(),
      'isConditional': isConditional,
      'conditionParameter': conditionParameter,
      'conditionOperator': conditionOperator,
      'conditionValue': conditionValue,
    };
  }

  factory ScheduledReminder.fromMap(Map<String, dynamic> map) {
    return ScheduledReminder(
      id: map['id'],
      malattiaId: map['malattiaId'],
      terapiaText: map['terapiaText'],
      medicineName: map['medicineName'],
      scheduledTime: DateTime.parse(map['scheduledTime']),
      type: map['type'] ?? 'medication',
      completed: map['completed'] ?? false,
      notes: map['notes'],
      intervalHours: map['intervalHours'],
      endDate: map['endDate'] != null ? DateTime.parse(map['endDate']) : null,
      isConditional: map['isConditional'],
      conditionParameter: map['conditionParameter'],
      conditionOperator: map['conditionOperator'],
      conditionValue: map['conditionValue']?.toDouble(),
    );
  }

  ScheduledReminder copyWith({
    String? id,
    String? malattiaId,
    String? terapiaText,
    String? medicineName,
    DateTime? scheduledTime,
    String? type,
    bool? completed,
    String? notes,
    int? intervalHours,
    DateTime? endDate,
    bool? isConditional,
    String? conditionParameter,
    String? conditionOperator,
    double? conditionValue,
  }) {
    return ScheduledReminder(
      id: id ?? this.id,
      malattiaId: malattiaId ?? this.malattiaId,
      terapiaText: terapiaText ?? this.terapiaText,
      medicineName: medicineName ?? this.medicineName,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      type: type ?? this.type,
      completed: completed ?? this.completed,
      notes: notes ?? this.notes,
      intervalHours: intervalHours ?? this.intervalHours,
      endDate: endDate ?? this.endDate,
      isConditional: isConditional ?? this.isConditional,
      conditionParameter: conditionParameter ?? this.conditionParameter,
      conditionOperator: conditionOperator ?? this.conditionOperator,
      conditionValue: conditionValue ?? this.conditionValue,
    );
  }
}

class CalendarEvent {
  final String id;
  final String title;
  final String description;
  final DateTime startTime;
  final DateTime? endTime;
  final String category; // 'medication', 'appointment', 'therapy'
  final String? relatedId;
  final bool allDay;

  CalendarEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.startTime,
    this.endTime,
    required this.category,
    this.relatedId,
    this.allDay = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime?.toIso8601String(),
      'category': category,
      'relatedId': relatedId,
      'allDay': allDay,
    };
  }

  factory CalendarEvent.fromMap(Map<String, dynamic> map) {
    return CalendarEvent(
      id: map['id'],
      title: map['title'],
      description: map['description'],
      startTime: DateTime.parse(map['startTime']),
      endTime: map['endTime'] != null ? DateTime.parse(map['endTime']) : null,
      category: map['category'],
      relatedId: map['relatedId'],
      allDay: map['allDay'] ?? false,
    );
  }
}
