import 'package:intl/intl.dart';

class HealthRange {
  final double min;
  final double max;
  final String unit;

  HealthRange({required this.min, required this.max, required this.unit});
}

class HealthRangeService {
  static HealthRange getBmiRange() => HealthRange(min: 18.5, max: 24.9, unit: '');

  static HealthRange getBodyFatRange(int age, String sex) {
    if (sex == 'M') {
      if (age < 40) return HealthRange(min: 8, max: 19, unit: '%');
      if (age < 60) return HealthRange(min: 11, max: 21, unit: '%');
      return HealthRange(min: 13, max: 24, unit: '%');
    } else {
      if (age < 40) return HealthRange(min: 21, max: 32, unit: '%');
      if (age < 60) return HealthRange(min: 23, max: 33, unit: '%');
      return HealthRange(min: 24, max: 35, unit: '%');
    }
  }

  static HealthRange getBodyWaterRange(String sex) {
    return sex == 'M' 
        ? HealthRange(min: 50, max: 65, unit: '%') 
        : HealthRange(min: 45, max: 60, unit: '%');
  }

  static HealthRange getMuscleMassRange(String sex, double heightCm) {
    // Healthy ranges for muscle mass percentage
    return sex == 'M'
        ? HealthRange(min: 33, max: 43, unit: '%')
        : HealthRange(min: 25, max: 30, unit: '%');
  }

  static HealthRange getBoneMassRange(String sex, double weightKg) {
    if (sex == 'M') {
      if (weightKg < 60) return HealthRange(min: 2.4, max: 2.6, unit: 'kg');
      if (weightKg < 75) return HealthRange(min: 2.8, max: 3.0, unit: 'kg');
      return HealthRange(min: 3.1, max: 3.3, unit: 'kg');
    } else {
      if (weightKg < 45) return HealthRange(min: 1.7, max: 1.9, unit: 'kg');
      if (weightKg < 60) return HealthRange(min: 2.1, max: 2.3, unit: 'kg');
      return HealthRange(min: 2.4, max: 2.6, unit: 'kg');
    }
  }

  static int calculateAge(String dataNascita) {
    try {
      DateFormat format = DateFormat('dd/MM/yyyy');
      DateTime birthDate = format.parse(dataNascita);
      DateTime today = DateTime.now();
      int age = today.year - birthDate.year;
      if (today.month < birthDate.month || 
          (today.month == birthDate.month && today.day < birthDate.day)) {
        age--;
      }
      return age;
    } catch (e) {
      return 0;
    }
  }
}
