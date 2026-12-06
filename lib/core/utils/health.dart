import '../../data/models/malattia.dart';

/// Livelli di gravità usati in tutta l'app (colori in [AppColors.severity]).
enum Severity { ok, info, warning, critical }

/// Soglie e logica della febbre: unica fonte di verità.
class Fever {
  Fever._();

  static const double febbricola = 37.5;
  static const double alta = 38.0;
  static const double critica = 38.5;

  static Severity severityOf(double? temp) {
    if (temp == null) return Severity.info;
    if (temp >= critica) return Severity.critical;
    if (temp >= febbricola) return Severity.warning;
    return Severity.ok;
  }

  static bool isHigh(double? temp) => temp != null && temp >= alta;

  static String label(double? temp) {
    if (temp == null) return 'Nessuna misurazione';
    if (temp >= critica) return 'Febbre alta';
    if (temp >= alta) return 'Febbre';
    if (temp >= febbricola) return 'Febbricola';
    return 'Normale';
  }

  static String format(double temp) => '${temp.toStringAsFixed(1)}°C';
}

/// Andamento tra le ultime due misurazioni.
enum Trend { up, down, stable, none }

extension MalattiaHealthX on Malattia {
  /// Misurazioni ordinate cronologicamente.
  List<MisurazioneFebbre> get misurazioniOrdinate =>
      [...misurazioni]..sort((a, b) => a.ora.compareTo(b.ora));

  MisurazioneFebbre? get ultimaMisurazione {
    if (misurazioni.isEmpty) return null;
    return misurazioniOrdinate.last;
  }

  double? get ultimaTemperatura => ultimaMisurazione?.valore;

  double? get temperaturaMassima => misurazioni.isEmpty
      ? null
      : misurazioni.map((m) => m.valore).reduce((a, b) => a > b ? a : b);

  Severity get severity => Fever.severityOf(ultimaTemperatura);

  Trend get trend {
    final o = misurazioniOrdinate;
    if (o.length < 2) return Trend.none;
    final diff = o.last.valore - o[o.length - 2].valore;
    if (diff > 0.1) return Trend.up;
    if (diff < -0.1) return Trend.down;
    return Trend.stable;
  }

  SomministrazioneMedicina? get ultimaSomministrazione {
    if (somministrazioni.isEmpty) return null;
    return ([...somministrazioni]..sort((a, b) => a.ora.compareTo(b.ora))).last;
  }

  /// Durata della malattia in giorni (fino a oggi se in corso).
  int get durataGiorni => ((dataFine ?? DateTime.now()).difference(dataInizio).inHours / 24).floor() + 1;
}
