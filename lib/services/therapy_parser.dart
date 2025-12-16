import '../models/therapy_rule.dart';
import 'rules_service.dart';

class TherapyParser {
  static final RulesService _rulesService = RulesService();

  static Future<TherapyAnalysis> parseTherapy(String therapyText, {String? medicineName}) async {
    if (therapyText.isEmpty) {
      return TherapyAnalysis(originalText: therapyText);
    }

    String text = therapyText.toLowerCase();
    List<ParsedInfo> parsedInfo = [];
    List<String> suggestions = [];
    List<String> warnings = [];
    List<ReminderSchedule> schedules = [];

    // Carica e applica regole abilitate
    List<TherapyRule> rules = await _rulesService.getEnabledRules();
    
    int? intervalHours;
    int? dailyCount;
    int? durationDays;
    String? timing;
    bool isConditional = false;
    String? conditionParameter;
    String? conditionOperator;
    double? conditionValue;

    for (var rule in rules) {
      try {
        RegExp pattern = RegExp(rule.pattern, caseSensitive: false);
        var matches = pattern.allMatches(text);

        for (var match in matches) {
          switch (rule.type) {
            case RuleType.dosage:
              if (match.groupCount >= 2) {
                parsedInfo.add(ParsedInfo(
                  key: 'dosaggio',
                  value: int.tryParse(match.group(1)!) ?? match.group(1)!,
                  unit: match.group(2),
                ));
              }
              break;

            case RuleType.frequency:
              if (rule.pattern.contains('or[ae]') && match.groupCount >= 1) {
                // "ogni X ore"
                intervalHours = int.tryParse(match.group(1)!);
                if (intervalHours != null) {
                  dailyCount = 24 ~/ intervalHours;
                  parsedInfo.add(ParsedInfo(
                    key: 'frequenza',
                    value: 'ogni $intervalHours ore',
                  ));
                }
              } else if (match.groupCount >= 1) {
                // "X volte al giorno"
                dailyCount = int.tryParse(match.group(1)!);
                if (dailyCount != null) {
                  intervalHours = 24 ~/ dailyCount;
                  parsedInfo.add(ParsedInfo(
                    key: 'frequenza',
                    value: '$dailyCount volte al giorno',
                  ));
                }
              }
              break;

            case RuleType.duration:
              if (match.groupCount >= 1) {
                int? value = int.tryParse(match.group(1)!);
                if (value != null) {
                  if (rule.pattern.contains('settiman')) {
                    durationDays = value * 7;
                    parsedInfo.add(ParsedInfo(
                      key: 'durata',
                      value: durationDays,
                      unit: 'giorni',
                    ));
                  } else {
                    durationDays = value;
                    parsedInfo.add(ParsedInfo(
                      key: 'durata',
                      value: value,
                      unit: 'giorni',
                    ));
                  }
                }
              }
              break;

            case RuleType.timing:
              timing = match.group(0);
              parsedInfo.add(ParsedInfo(key: 'timing', value: timing));
              if (rule.customMessage != null) {
                suggestions.add(rule.customMessage!);
              } else {
                suggestions.add('💡 Assumere ${timing}');
              }
              break;

            case RuleType.maxDose:
              if (match.groupCount >= 1) {
                int? maxDose = int.tryParse(match.group(1)!);
                if (maxDose != null) {
                  parsedInfo.add(ParsedInfo(
                    key: 'dose_massima',
                    value: maxDose,
                  ));
                  warnings.add('⚠️ Non superare $maxDose somministrazioni al giorno');
                }
              }
              break;

            case RuleType.interaction:
              if (rule.customMessage != null) {
                warnings.add(rule.customMessage!);
              }
              break;

            case RuleType.conditional:
              isConditional = true;
              
              // Pattern: "ogni X ore se temperatura > Y"
              if (match.groupCount >= 3) {
                int? hours = int.tryParse(match.group(1)!);
                String operator = match.group(2)!;
                double? threshold = double.tryParse(match.group(3)!);
                
                if (hours != null && threshold != null) {
                  intervalHours = hours;
                  dailyCount = 24 ~/ hours;
                  conditionParameter = 'temperatura';
                  conditionOperator = operator;
                  conditionValue = threshold;
                  
                  parsedInfo.add(ParsedInfo(
                    key: 'condizione',
                    value: 'Temperatura $operator ${threshold}°C',
                  ));
                  
                  parsedInfo.add(ParsedInfo(
                    key: 'frequenza_condizionale',
                    value: 'ogni $hours ore (se condizione verificata)',
                  ));
                  
                  if (rule.customMessage != null) {
                    suggestions.add(rule.customMessage!);
                  }
                  
                  suggestions.add('📋 Prima somministrazione: verificare temperatura > ${threshold}°C');
                  suggestions.add('⏰ Somministrazioni successive: ogni $hours ore');
                }
              }
              break;
          }
        }
      } catch (e) {
        print('Errore applicazione regola ${rule.name}: $e');
      }
    }

    // Crea schedule se possibile
    if (intervalHours != null && dailyCount != null && medicineName != null) {
      DateTime startDate = DateTime.now();
      DateTime? endDate = durationDays != null 
        ? startDate.add(Duration(days: durationDays))
        : null;

      schedules.add(ReminderSchedule(
        medicineName: medicineName,
        intervalHours: intervalHours,
        dailyCount: dailyCount,
        timing: timing,
        startDate: startDate,
        endDate: endDate,
      ));

      suggestions.add('✅ Promemoria automatici ogni $intervalHours ore ($dailyCount volte/giorno)');
      
      if (durationDays != null) {
        suggestions.add('📅 Terapia completa in $durationDays giorni');
      }
    }

    // Avviso per intervalli brevi
    if (intervalHours != null && intervalHours < 4) {
      warnings.add('⚠️ Intervallo molto breve tra le dosi. Verificare con il medico');
    }

    return TherapyAnalysis(
      originalText: therapyText,
      parsedInfo: parsedInfo,
      suggestions: suggestions,
      warnings: warnings,
      schedules: schedules,
    );
  }

  static Map<String, dynamic> getTherapySummary(TherapyAnalysis analysis) {
    Map<String, dynamic> summary = {};
    
    for (var info in analysis.parsedInfo) {
      summary[info.key] = {
        'value': info.value,
        'unit': info.unit,
      };
    }

    return summary;
  }
}
