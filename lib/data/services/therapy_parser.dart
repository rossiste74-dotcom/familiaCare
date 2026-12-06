import 'package:flutter/foundation.dart';
import '../models/therapy_rule.dart';
import 'rules_service.dart';

class TherapyParser {
  static final RulesService _rulesService = RulesService();

  static Future<TherapyAnalysis> parseTherapy(String therapyText, {String? medicineName}) async {
    if (therapyText.isEmpty) {
      return TherapyAnalysis(originalText: therapyText);
    }
    final rules = await _rulesService.getEnabledRules();
    return parseWithRules(therapyText, rules, medicineName: medicineName);
  }

  /// Funzione pura sincrona di parsing con una lista di regole esplicita.
  static TherapyAnalysis parseWithRules(
    String therapyText,
    List<TherapyRule> rules, {
    String? medicineName,
  }) {
    if (therapyText.isEmpty) {
      return TherapyAnalysis(originalText: therapyText);
    }

    final text = therapyText.toLowerCase();
    final List<ParsedInfo> parsedInfo = [];
    final List<String> suggestions = [];
    final List<String> warnings = [];
    final List<ReminderSchedule> schedules = [];

    int? intervalHours;
    int? dailyCount;
    int? durationDays;
    String? timing;

    for (final rule in rules) {
      if (!rule.enabled) continue;
      try {
        final pattern = RegExp(rule.pattern, caseSensitive: false);
        final matches = pattern.allMatches(text);

        for (final match in matches) {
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
                intervalHours = int.tryParse(match.group(1)!);
                if (intervalHours != null && intervalHours > 0) {
                  dailyCount = 24 ~/ intervalHours;
                  parsedInfo.add(ParsedInfo(
                    key: 'frequenza',
                    value: 'ogni $intervalHours ore',
                  ));
                }
              } else if (match.groupCount >= 1) {
                dailyCount = int.tryParse(match.group(1)!);
                if (dailyCount != null && dailyCount > 0) {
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
                final int? value = int.tryParse(match.group(1)!);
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
                suggestions.add('💡 Assumere $timing');
              }
              break;

            case RuleType.maxDose:
              if (match.groupCount >= 1) {
                final int? maxDose = int.tryParse(match.group(1)!);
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
              if (match.groupCount >= 3) {
                final int? hours = int.tryParse(match.group(1)!);
                final String operator = match.group(2)!;
                final double? threshold = double.tryParse(match.group(3)!);

                if (hours != null && hours > 0 && threshold != null) {
                  intervalHours = hours;
                  dailyCount = 24 ~/ hours;

                  parsedInfo.add(ParsedInfo(
                    key: 'condizione',
                    value: 'Temperatura $operator $threshold°C',
                  ));

                  parsedInfo.add(ParsedInfo(
                    key: 'frequenza_condizionale',
                    value: 'ogni $hours ore (se condizione verificata)',
                  ));

                  if (rule.customMessage != null) {
                    suggestions.add(rule.customMessage!);
                  }

                  suggestions.add('📋 Prima somministrazione: verificare temperatura > $threshold°C');
                  suggestions.add('⏰ Somministrazioni successive: ogni $hours ore');
                }
              }
              break;
          }
        }
      } catch (e) {
        debugPrint('Errore applicazione regola ${rule.name}: $e');
      }
    }

    if (intervalHours != null && dailyCount != null && medicineName != null) {
      final startDate = DateTime.now();
      final endDate = durationDays != null ? startDate.add(Duration(days: durationDays)) : null;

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
    final Map<String, dynamic> summary = {};

    for (final info in analysis.parsedInfo) {
      summary[info.key] = {
        'value': info.value,
        'unit': info.unit,
      };
    }

    return summary;
  }
}
