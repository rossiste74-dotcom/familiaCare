import 'dart:convert';
import '../../core/utils/app_dates.dart';
import '../models/referto_medico.dart';

/// Parser puro per convertire la risposta JSON di Gemini in [RefertoMedico].
class RefertoParser {
  RefertoParser._();

  static RefertoMedico parseAiJson(
    String rawResponse, {
    required int personaId,
    DateTime? fallbackDate,
  }) {
    final cleaned = _stripMarkdownAndExtractJson(rawResponse);
    final decoded = jsonDecode(cleaned);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('La risposta AI non contiene un oggetto JSON valido.');
    }

    final titoloRaw = (decoded['titolo'] ?? '').toString().trim();
    final titolo = titoloRaw.isNotEmpty ? titoloRaw : 'Referto medico';
    final data = AppDates.tryParse(decoded['data']) ?? fallbackDate ?? DateTime.now();
    final labRaw = decoded['laboratorio']?.toString().trim();
    final noteRaw = decoded['note']?.toString().trim();

    final rawList = decoded['valori'];
    final valori = <ValoreReferto>[];

    if (rawList is List) {
      for (final item in rawList) {
        if (item is! Map) continue;
        final map = Map<String, dynamic>.from(item);
        final nome = (map['nome'] ?? '').toString().trim();
        if (nome.isEmpty) continue;

        final valText = (map['valoreTesto'] ?? map['valore'] ?? '').toString().trim();
        final valNum = _parseDouble(map['valoreNumerico']) ?? _parseDouble(valText);
        final unita = (map['unita'] ?? '').toString().trim();
        final rangeTestoRaw = map['rangeTesto']?.toString().trim();
        final parsedRange = _parseRangeText(rangeTestoRaw);
        final rangeMin = _parseDouble(map['rangeMin']) ?? parsedRange.$1;
        final rangeMax = _parseDouble(map['rangeMax']) ?? parsedRange.$2;
        final catRaw = (map['categoria'] ?? 'Altro').toString().trim();
        final categoria = ValoreReferto.categorie.contains(catRaw) ? catRaw : 'Altro';
        final fallbackStato = StatoValoreReferto.fromString(map['stato']?.toString());

        valori.add(
          ValoreReferto(
            nome: nome,
            chiave: ValoreReferto.normalizeKey(nome),
            valoreNumerico: valNum,
            valoreTesto: valText.isNotEmpty
                ? valText
                : (valNum != null ? valNum.toString() : ''),
            unita: unita,
            rangeMin: rangeMin,
            rangeMax: rangeMax,
            rangeTesto: (rangeTestoRaw != null && rangeTestoRaw.isNotEmpty) ? rangeTestoRaw : null,
            categoria: categoria,
            stato: ValoreReferto.computeStato(
              valore: valNum,
              min: rangeMin,
              max: rangeMax,
              fallback: fallbackStato,
            ),
          ),
        );
      }
    }

    return RefertoMedico(
      personaId: personaId,
      data: data,
      titolo: titolo,
      laboratorio: (labRaw != null && labRaw.isNotEmpty) ? labRaw : null,
      note: (noteRaw != null && noteRaw.isNotEmpty) ? noteRaw : null,
      valori: valori,
    );
  }

  static String _stripMarkdownAndExtractJson(String raw) {
    var s = raw.trim();
    s = s.replaceAll(RegExp(r'^```(?:json)?\s*', multiLine: true), '');
    s = s.replaceAll(RegExp(r'\s*```$', multiLine: true), '');
    final start = s.indexOf('{');
    final end = s.lastIndexOf('}');
    if (start == -1 || end == -1 || end <= start) {
      throw const FormatException('Nessun blocco JSON trovato nella risposta.');
    }
    return s.substring(start, end + 1);
  }

  static double? _parseDouble(Object? raw) {
    if (raw == null) return null;
    if (raw is num) return raw.toDouble();
    var s = raw.toString().trim();
    if (s.isEmpty) return null;
    s = s.replaceFirst(RegExp(r'^[<>≤≥=~\s]+'), '');
    // Prende solo il primo token numerico se seguito da unità/spazi
    final match = RegExp(r'^[-+]?\d+(?:[.,]\d+)?').firstMatch(s);
    if (match == null) return null;
    return double.tryParse(match.group(0)!.replaceAll(',', '.'));
  }

  static (double?, double?) _parseRangeText(String? text) {
    if (text == null || text.trim().isEmpty) return (null, null);
    final s = text.trim();

    // Intervallo "min - max" (supporta decimali con virgola o punto)
    final between = RegExp(r'(-?\d+(?:[.,]\d+)?)\s*[-–—]\s*(-?\d+(?:[.,]\d+)?)').firstMatch(s);
    if (between != null) {
      final min = double.tryParse(between.group(1)!.replaceAll(',', '.'));
      final max = double.tryParse(between.group(2)!.replaceAll(',', '.'));
      return (min, max);
    }

    // "< max" o "<= max"
    final upper = RegExp(r'^(?:<|<=|≤|fino a)\s*(-?\d+(?:[.,]\d+)?)', caseSensitive: false).firstMatch(s);
    if (upper != null) {
      return (null, double.tryParse(upper.group(1)!.replaceAll(',', '.')));
    }

    // "> min" o ">= min"
    final lower = RegExp(r'^(?:>|>=|≥|da)\s*(-?\d+(?:[.,]\d+)?)', caseSensitive: false).firstMatch(s);
    if (lower != null) {
      return (double.tryParse(lower.group(1)!.replaceAll(',', '.')), null);
    }

    return (null, null);
  }
}
