class TherapyRule {
  final String id;
  final String name;
  final String pattern;
  final RuleType type;
  final RuleAction action;
  final bool enabled;
  final String? customMessage;
  final int? intervalHours;
  final int? maxDailyDoses;
  final int? durationDays;
  final String? vitalParameter; // 'temperatura', 'saturazione', 'pressione'
  final String? conditionOperator; // '>', '<', '>=', '<=', '=='
  final double? conditionValue; // valore soglia (es. 38.5 per temperatura)

  TherapyRule({
    required this.id,
    required this.name,
    required this.pattern,
    required this.type,
    required this.action,
    this.enabled = true,
    this.customMessage,
    this.intervalHours,
    this.maxDailyDoses,
    this.durationDays,
    this.vitalParameter,
    this.conditionOperator,
    this.conditionValue,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'pattern': pattern,
      'type': type.toString().split('.').last,
      'action': action.toString().split('.').last,
      'enabled': enabled,
      'customMessage': customMessage,
      'intervalHours': intervalHours,
      'maxDailyDoses': maxDailyDoses,
      'durationDays': durationDays,
      'vitalParameter': vitalParameter,
      'conditionOperator': conditionOperator,
      'conditionValue': conditionValue,
    };
  }

  factory TherapyRule.fromMap(Map<String, dynamic> map) {
    return TherapyRule(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      pattern: map['pattern'] ?? '',
      type: RuleType.values.firstWhere(
        (e) => e.toString().split('.').last == map['type'],
        orElse: () => RuleType.dosage,
      ),
      action: RuleAction.values.firstWhere(
        (e) => e.toString().split('.').last == map['action'],
        orElse: () => RuleAction.track,
      ),
      enabled: map['enabled'] ?? true,
      customMessage: map['customMessage'],
      intervalHours: map['intervalHours'],
      maxDailyDoses: map['maxDailyDoses'],
      durationDays: map['durationDays'],
      vitalParameter: map['vitalParameter'],
      conditionOperator: map['conditionOperator'],
      conditionValue: map['conditionValue']?.toDouble(),
    );
  }

  TherapyRule copyWith({
    String? id,
    String? name,
    String? pattern,
    RuleType? type,
    RuleAction? action,
    bool? enabled,
    String? customMessage,
    int? intervalHours,
    int? maxDailyDoses,
    int? durationDays,
    String? vitalParameter,
    String? conditionOperator,
    double? conditionValue,
  }) {
    return TherapyRule(
      id: id ?? this.id,
      name: name ?? this.name,
      pattern: pattern ?? this.pattern,
      type: type ?? this.type,
      action: action ?? this.action,
      enabled: enabled ?? this.enabled,
      customMessage: customMessage ?? this.customMessage,
      intervalHours: intervalHours ?? this.intervalHours,
      maxDailyDoses: maxDailyDoses ?? this.maxDailyDoses,
      durationDays: durationDays ?? this.durationDays,
      vitalParameter: vitalParameter ?? this.vitalParameter,
      conditionOperator: conditionOperator ?? this.conditionOperator,
      conditionValue: conditionValue ?? this.conditionValue,
    );
  }
}

enum RuleType {
  dosage,        // Analizza dosaggio
  frequency,     // Analizza frequenza
  duration,      // Analizza durata
  timing,        // Analizza orari (stomaco pieno/vuoto)
  interaction,   // Controlla interazioni
  maxDose,       // Controlla dose massima
  conditional,   // Regola con condizioni su parametri vitali
}

enum RuleAction {
  reminder,      // Crea promemoria
  alert,         // Mostra alert
  suggestion,    // Suggerimento
  block,         // Blocca azione
  track,         // Traccia evento
}

class TherapyAnalysis {
  final String originalText;
  final List<ParsedInfo> parsedInfo;
  final List<RuleMatch> matchedRules;
  final List<String> suggestions;
  final List<String> warnings;
  final List<ReminderSchedule> schedules;

  TherapyAnalysis({
    required this.originalText,
    this.parsedInfo = const [],
    this.matchedRules = const [],
    this.suggestions = const [],
    this.warnings = const [],
    this.schedules = const [],
  });
}

class ParsedInfo {
  final String key;
  final dynamic value;
  final String? unit;

  ParsedInfo({
    required this.key,
    required this.value,
    this.unit,
  });
}

class RuleMatch {
  final TherapyRule rule;
  final Map<String, dynamic> extractedData;

  RuleMatch({
    required this.rule,
    required this.extractedData,
  });
}

class ReminderSchedule {
  final String medicineName;
  final int intervalHours;
  final int dailyCount;
  final String? timing;
  final DateTime startDate;
  final DateTime? endDate;

  ReminderSchedule({
    required this.medicineName,
    required this.intervalHours,
    required this.dailyCount,
    this.timing,
    required this.startDate,
    this.endDate,
  });

  List<DateTime> getNextReminders(int count) {
    List<DateTime> reminders = [];
    DateTime current = DateTime.now();
    
    for (int i = 0; i < count; i++) {
      DateTime next = current.add(Duration(hours: intervalHours * i));
      if (endDate == null || next.isBefore(endDate!)) {
        reminders.add(next);
      }
    }
    
    return reminders;
  }
}
