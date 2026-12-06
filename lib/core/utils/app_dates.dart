import 'package:intl/intl.dart';

/// Unico punto di parsing/formattazione date dell'app.
///
/// Il formato di persistenza resta quello storico (`dd/MM/yyyy` e
/// `dd/MM/yyyy HH:mm`) per compatibilità con i dati già salvati su Firestore
/// e con eventuali client condivisi con versioni precedenti dell'app.
/// In lettura sono accettati anche ISO-8601 e `yyyy-MM-dd`.
class AppDates {
  AppDates._();

  static final DateFormat _date = DateFormat('dd/MM/yyyy');
  static final DateFormat _dateTime = DateFormat('dd/MM/yyyy HH:mm');
  static final DateFormat _time = DateFormat('HH:mm');
  static final DateFormat _short = DateFormat('dd/MM');
  static final DateFormat _dayMonth = DateFormat('d MMM', 'it');
  static final DateFormat _weekday = DateFormat('EEEE d MMMM', 'it');

  /// Parsing tollerante. Ritorna `null` se il valore non è interpretabile.
  static DateTime? tryParse(Object? value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    // Firestore Timestamp (evitiamo l'import diretto)
    try {
      final dynamic v = value;
      if (v.runtimeType.toString() == 'Timestamp') return v.toDate() as DateTime;
    } catch (_) {}
    final s = value.toString().trim();
    if (s.isEmpty) return null;
    for (final f in [_dateTime, _date]) {
      try {
        return f.parseStrict(s);
      } catch (_) {}
    }
    return DateTime.tryParse(s);
  }

  /// Parsing con fallback (usato per campi obbligatori).
  static DateTime parse(Object? value, {DateTime? fallback}) =>
      tryParse(value) ?? fallback ?? DateTime(1900);

  // --- Serializzazione (formato storico) ---
  static String toStorageDate(DateTime d) => _date.format(d);
  static String toStorageDateTime(DateTime d) => _dateTime.format(d);

  // --- Presentazione ---
  static String date(DateTime d) => _date.format(d);
  static String dateTime(DateTime d) => _dateTime.format(d);
  static String time(DateTime d) => _time.format(d);
  static String short(DateTime d) => _short.format(d);
  static String dayMonth(DateTime d) => _dayMonth.format(d);
  static String weekday(DateTime d) {
    final s = _weekday.format(d);
    return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
  }

  /// "tra 2h 15m", "tra 5m", "3h fa"
  static String relative(DateTime d, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final diff = d.difference(n);
    final abs = diff.abs();
    final h = abs.inHours;
    final m = abs.inMinutes % 60;
    final txt = abs.inDays >= 1
        ? '${abs.inDays}g'
        : h > 0
            ? '${h}h ${m}m'
            : '${abs.inMinutes}m';
    return diff.isNegative ? '$txt fa' : 'tra $txt';
  }

  /// Età in anni compiuti.
  static int ageYears(DateTime birth, {DateTime? at}) {
    final ref = at ?? DateTime.now();
    var years = ref.year - birth.year;
    if (ref.month < birth.month || (ref.month == birth.month && ref.day < birth.day)) years--;
    return years < 0 ? 0 : years;
  }

  /// Età in mesi compiuti.
  static int ageMonths(DateTime birth, {DateTime? at}) {
    final ref = at ?? DateTime.now();
    var months = (ref.year - birth.year) * 12 + ref.month - birth.month;
    if (ref.day < birth.day) months--;
    return months < 0 ? 0 : months;
  }

  /// Etichetta età leggibile ("3 anni", "8 mesi").
  static String ageLabel(DateTime birth, {DateTime? at}) {
    final months = ageMonths(birth, at: at);
    if (months < 24) return '$months ${months == 1 ? 'mese' : 'mesi'}';
    final y = ageYears(birth, at: at);
    return '$y ${y == 1 ? 'anno' : 'anni'}';
  }
}
