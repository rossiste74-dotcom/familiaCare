import 'dart:convert';
import '../../core/utils/app_dates.dart';
import '../../core/utils/health.dart';
import '../models/ai_health_report.dart';

/// Parser puro per decodificare l'analisi AI Gemini in [AiHealthReport],
/// con fallback automatico per i report testuali Markdown storici.
class AiReportParser {
  AiReportParser._();

  /// Interpreta `Persona.ultimaAnalisiAi` in modo tollerante:
  /// - `null` / vuoto -> `null`
  /// - JSON strutturato -> [AiHealthReport] completo
  /// - stringa errore legacy -> [AiHealthReport] con `isError: true`
  /// - Markdown storico -> [AiHealthReport] con `isLegacyMarkdown: true`
  static AiHealthReport? tryParse(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    if (trimmed.startsWith('Errore:') || trimmed.startsWith('Errore durante')) {
      return AiHealthReport(
        titoloStato: 'Analisi non disponibile',
        sintesi: trimmed,
        isError: true,
        rawText: trimmed,
      );
    }

    final map = _tryDecodeJsonMap(trimmed);
    if (map != null) {
      return _fromDecodedMap(map, rawText: trimmed);
    }

    return _parseLegacyMarkdown(trimmed);
  }

  /// Decodifica la risposta di `AiService.analizzaSalute`.
  /// Se Gemini restituisce testo Markdown anziché JSON valido, esegue fallback
  /// al parser legacy così il flusso non si interrompe mai.
  static AiHealthReport parseAiJson(
    String rawResponse, {
    DateTime? generatedAt,
  }) {
    final trimmed = rawResponse.trim();
    final map = _tryDecodeJsonMap(trimmed);
    if (map != null) {
      return _fromDecodedMap(
        map,
        generatedAtFallback: generatedAt,
        rawText: trimmed,
      );
    }
    return _parseLegacyMarkdown(trimmed, generatedAt: generatedAt);
  }

  static Map<String, dynamic>? _tryDecodeJsonMap(String raw) {
    var s = raw.trim();
    if (!s.contains('{')) return null;

    s = s.replaceAll(RegExp(r'^```(?:json)?\s*', multiLine: true), '');
    s = s.replaceAll(RegExp(r'\s*```$', multiLine: true), '');

    final start = s.indexOf('{');
    final end = s.lastIndexOf('}');
    if (start == -1 || end == -1 || end <= start) return null;

    try {
      final decoded = jsonDecode(s.substring(start, end + 1));
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return null;
  }

  static AiHealthReport _fromDecodedMap(
    Map<String, dynamic> map, {
    DateTime? generatedAtFallback,
    String? rawText,
  }) {
    final score = _parseScore(map['score']);
    final titoloRaw = (map['titoloStato'] ?? map['titolo'] ?? '').toString().trim();
    final titoloStato = titoloRaw.isNotEmpty ? titoloRaw : 'Analisi AI Gemini';
    final sintesi = (map['sintesi'] ?? '').toString().trim();
    final generatedAt = AppDates.tryParse(map['generatedAt']) ?? generatedAtFallback;
    final schemaVersion = _parseInt(map['schemaVersion']) ?? 1;

    final priorita = _parseList(map['priorita'], (item) {
      final label = (item['label'] ?? item['nome'] ?? '').toString().trim();
      if (label.isEmpty) return null;
      return AiPriorityTag(
        label: label,
        severity: _parseSeverity(item['severity']),
      );
    });

    final metricheCorpo = _parseList(map['metricheCorpo'], (item) {
      final label = (item['label'] ?? '').toString().trim();
      final valore = (item['valore'] ?? '').toString().trim();
      if (label.isEmpty || valore.isEmpty) return null;
      final statoLabel = (item['statoLabel'] ?? item['stato'] ?? '').toString().trim();
      return AiBodyMetric(
        label: label,
        valore: valore,
        statoLabel: statoLabel.isNotEmpty ? statoLabel : 'Rilevato',
        severity: _parseSeverity(item['severity'], defaultSeverity: Severity.ok),
      );
    });

    final refertiAlert = _parseList(map['refertiAlert'], (item) {
      final parametro = (item['parametro'] ?? item['nome'] ?? '').toString().trim();
      final valore = (item['valore'] ?? '').toString().trim();
      if (parametro.isEmpty || valore.isEmpty) return null;
      final stato = (item['stato'] ?? '').toString().trim();
      return AiLabAlert(
        parametro: parametro,
        valore: valore,
        riferimento: (item['riferimento'] ?? '').toString().trim(),
        stato: stato,
        nota: (item['nota'] ?? '').toString().trim(),
        severity: _parseSeverity(
          item['severity'] ?? stato,
          defaultSeverity: Severity.warning,
        ),
      );
    });

    final osservazioniCorpo = _parseStringList(map['osservazioniCorpo']);

    final nutMap = map['nutrizione'] is Map
        ? Map<String, dynamic>.from(map['nutrizione'] as Map)
        : const <String, dynamic>{};
    final nutrizione = AiNutritionPlan(
      vincoliLabel: _trimOrNull(nutMap['vincoliLabel']),
      daPrivilegiare: _parseStringList(nutMap['daPrivilegiare']),
      daLimitare: _parseStringList(nutMap['daLimitare']),
      idratazioneTiming: _trimOrNull(nutMap['idratazioneTiming']),
    );

    final workMap = map['allenamento'] is Map
        ? Map<String, dynamic>.from(map['allenamento'] as Map)
        : const <String, dynamic>{};
    final blocchi = _parseList(workMap['blocchi'], (bItem) {
      final fase = (bItem['fase'] ?? '').toString().trim();
      if (fase.isEmpty) return null;
      final esercizi = _parseList(bItem['esercizi'], (eItem) {
        final nome = (eItem['nome'] ?? '').toString().trim();
        if (nome.isEmpty) return null;
        return AiExercise(
          nome: nome,
          serieRip: (eItem['serieRip'] ?? '').toString().trim(),
          recupero: (eItem['recupero'] ?? '').toString().trim(),
          note: _trimOrNull(eItem['note']),
        );
      });
      return AiWorkoutBlock(
        fase: fase,
        durata: (bItem['durata'] ?? '').toString().trim(),
        descrizione: _trimOrNull(bItem['descrizione']),
        esercizi: esercizi,
      );
    });

    final allenamento = AiWorkoutPlan(
      titolo: _trimOrNull(workMap['titolo']),
      sottotitolo: _trimOrNull(workMap['sottotitolo']),
      valutazioneAttivita: _trimOrNull(workMap['valutazioneAttivita']),
      blocchi: blocchi,
    );

    return AiHealthReport(
      schemaVersion: schemaVersion,
      generatedAt: generatedAt,
      score: score,
      titoloStato: titoloStato,
      sintesi: sintesi,
      priorita: priorita,
      metricheCorpo: metricheCorpo,
      refertiAlert: refertiAlert,
      osservazioniCorpo: osservazioniCorpo,
      nutrizione: nutrizione,
      allenamento: allenamento,
      rawText: rawText,
    );
  }

  static AiHealthReport _parseLegacyMarkdown(
    String raw, {
    DateTime? generatedAt,
  }) {
    final normalized = raw.replaceAll('\r\n', '\n').trim();
    final workoutHeading = RegExp(
      r'^#{1,4}\s*(?:2[\.\)]?\s*)?.*?(?:allenamento|scheda).*$',
      multiLine: true,
      caseSensitive: false,
    );

    String corpoMd = normalized;
    String? allenamentoMd;

    final match = workoutHeading.firstMatch(normalized);
    if (match != null) {
      corpoMd = normalized.substring(0, match.start).trim();
      allenamentoMd = normalized.substring(match.start).trim();
    }

    final sintesi = _extractSummaryFromMarkdown(corpoMd.isNotEmpty ? corpoMd : normalized);

    return AiHealthReport(
      generatedAt: generatedAt,
      titoloStato: 'Analisi AI salvata',
      sintesi: sintesi,
      isLegacyMarkdown: true,
      legacyCorpoMarkdown: corpoMd.isNotEmpty ? corpoMd : normalized,
      legacyAllenamentoMarkdown: allenamentoMd,
      rawText: normalized,
    );
  }

  static String _extractSummaryFromMarkdown(String md) {
    final lines = md.split('\n');
    for (final line in lines) {
      var clean = line.trim();
      if (clean.isEmpty || clean.startsWith('#')) continue;
      clean = clean
          .replaceFirst(RegExp(r'^[-*•]\s+'), '')
          .replaceAll('**', '')
          .replaceAll('__', '')
          .replaceAll('`', '')
          .trim();
      if (clean.isEmpty) continue;
      if (clean.length > 170) {
        return '${clean.substring(0, 167).trimRight()}...';
      }
      return clean;
    }
    return 'Report generato in formato testuale. Premi Rigenera per attivare la Coach Dashboard completa.';
  }

  static List<T> _parseList<T>(
    Object? raw,
    T? Function(Map<String, dynamic> item) builder,
  ) {
    if (raw is! List) return const [];
    final out = <T>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final built = builder(Map<String, dynamic>.from(item));
      if (built != null) out.add(built);
    }
    return out;
  }

  static List<String> _parseStringList(Object? raw) {
    if (raw == null) return const [];
    if (raw is List) {
      return raw
          .map((e) => e?.toString().trim() ?? '')
          .where((s) => s.isNotEmpty)
          .toList();
    }
    final text = raw.toString().trim();
    if (text.isEmpty) return const [];
    return text
        .split('\n')
        .map((l) => l.trim().replaceFirst(RegExp(r'^[-*•]\s+'), '').trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  static String? _trimOrNull(Object? raw) {
    if (raw == null) return null;
    final s = raw.toString().trim();
    return s.isEmpty ? null : s;
  }

  static int? _parseScore(Object? raw) {
    final n = _parseInt(raw);
    if (n == null) return null;
    return n.clamp(0, 100);
  }

  static int? _parseInt(Object? raw) {
    if (raw == null) return null;
    if (raw is int) return raw;
    if (raw is num) return raw.round();
    final match = RegExp(r'-?\d+(?:[.,]\d+)?').firstMatch(raw.toString());
    if (match == null) return null;
    return double.tryParse(match.group(0)!.replaceAll(',', '.'))?.round();
  }

  static Severity _parseSeverity(
    Object? raw, {
    Severity defaultSeverity = Severity.info,
  }) {
    final v = (raw ?? '').toString().trim().toLowerCase();
    return switch (v) {
      'ok' || 'normale' || 'ottimo' || 'ottimale' || 'buono' || 'positivo' => Severity.ok,
      'warning' || 'basso' || 'attenzione' || 'moderato' || 'medio' => Severity.warning,
      'critical' || 'alto' || 'critico' || 'anomalo' || 'elevato' || 'urgente' => Severity.critical,
      'info' || 'neutro' => Severity.info,
      _ => defaultSeverity,
    };
  }
}
