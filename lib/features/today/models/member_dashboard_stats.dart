import '../../../core/utils/app_dates.dart';
import '../../../core/utils/health.dart';
import '../../../data/app_store.dart';
import '../../../data/models/malattia.dart';
import '../../../data/models/misurazione_crescita.dart';
import '../../../data/models/persona.dart';
import '../../../data/models/referto_medico.dart';
import '../../../data/services/health_range_service.dart';
import '../../../data/services/percentile_service.dart';

enum MemberChartTab { trend, corpo, referti, salute }

enum CompactSparklineKind { febbre, peso, altezza }

class MonthlyEpisodeBucket {
  final int year;
  final int month;
  final int count;

  const MonthlyEpisodeBucket({
    required this.year,
    required this.month,
    required this.count,
  });
}

class CompactSparklineData {
  final CompactSparklineKind kind;
  final List<double> values;
  final Severity? severity;

  const CompactSparklineData({
    required this.kind,
    required this.values,
    this.severity,
  });
}

/// Vista aggregata di tutti gli indicatori e delle serie storiche di un familiare
/// calcolata esclusivamente dai dati già presenti in [AppStore].
class MemberDashboardStats {
  final Persona persona;
  final Severity severity;
  final bool isMinore;

  // Salute & Malattie
  final List<Malattia> malattieAttive;
  final Malattia? malattiaPrincipale;
  final double? ultimaTemperatura;
  final Trend? trendFebbre;
  final List<MisurazioneFebbre> serieFebbre;
  final ProssimaDose? prossimaDose;
  final int episodiUltimi12Mesi;
  final double? durataMediaGiorni12Mesi;
  final int? giorniSano;
  final List<MonthlyEpisodeBucket> episodiPerMese;

  // Corpo, Crescita & Percentili OMS
  final List<MisurazioneCrescita> misurazioni;
  final MisurazioneCrescita? ultimaMisurazione;
  final List<MisurazioneCrescita> seriePeso;
  final double? peso;
  final double? deltaPeso;
  final List<MisurazioneCrescita> serieAltezza;
  final double? altezza;
  final double? deltaAltezza;
  final List<MisurazioneCrescita> serieBmi;
  final double? bmi;
  final HealthRange bmiRange;
  final Severity? bmiSeverity;
  final double? percentilePeso;
  final double? percentileAltezza;
  final String? descrizionePercentilePeso;
  final String? descrizionePercentileAltezza;

  // Composizione corporea
  final double? grassoCorporeo;
  final double? acquaCorporea;
  final double? massaMuscolare;
  final double? massaOssea;
  final HealthRange? fatRange;
  final HealthRange? waterRange;
  final HealthRange? muscleRange;
  final HealthRange? boneRange;

  // Referti medici
  final List<RefertoMedico> referti;
  final RefertoMedico? ultimoReferto;
  final int? giorniDaUltimoReferto;
  final bool refertoDatato;
  final List<ParametroStorico> parametri;
  final List<ParametroStorico> parametriFuoriRange;
  final int parametriNellaNorma;
  final int parametriValutati;
  final double? percentualeNorma;
  final List<ParametroStorico> parametriInEvidenza;

  // Sport & AI
  final bool hasSport;
  final bool hasAiAnalysis;
  final String sportSummary;
  final String? workoutPrefLabel;

  // Sintesi Home
  final CompactSparklineData? compactSparkline;
  final MemberChartTab defaultExpandedTab;

  const MemberDashboardStats({
    required this.persona,
    required this.severity,
    required this.isMinore,
    required this.malattieAttive,
    required this.malattiaPrincipale,
    required this.ultimaTemperatura,
    required this.trendFebbre,
    required this.serieFebbre,
    required this.prossimaDose,
    required this.episodiUltimi12Mesi,
    required this.durataMediaGiorni12Mesi,
    required this.giorniSano,
    required this.episodiPerMese,
    required this.misurazioni,
    required this.ultimaMisurazione,
    required this.seriePeso,
    required this.peso,
    required this.deltaPeso,
    required this.serieAltezza,
    required this.altezza,
    required this.deltaAltezza,
    required this.serieBmi,
    required this.bmi,
    required this.bmiRange,
    required this.bmiSeverity,
    required this.percentilePeso,
    required this.percentileAltezza,
    required this.descrizionePercentilePeso,
    required this.descrizionePercentileAltezza,
    required this.grassoCorporeo,
    required this.acquaCorporea,
    required this.massaMuscolare,
    required this.massaOssea,
    required this.fatRange,
    required this.waterRange,
    required this.muscleRange,
    required this.boneRange,
    required this.referti,
    required this.ultimoReferto,
    required this.giorniDaUltimoReferto,
    required this.refertoDatato,
    required this.parametri,
    required this.parametriFuoriRange,
    required this.parametriNellaNorma,
    required this.parametriValutati,
    required this.percentualeNorma,
    required this.parametriInEvidenza,
    required this.hasSport,
    required this.hasAiAnalysis,
    required this.sportSummary,
    required this.workoutPrefLabel,
    required this.compactSparkline,
    required this.defaultExpandedTab,
  });

  bool get hasComposizione =>
      (grassoCorporeo ?? 0) > 0 ||
      (acquaCorporea ?? 0) > 0 ||
      (massaMuscolare ?? 0) > 0 ||
      (massaOssea ?? 0) > 0;

  bool get hasSegmentedComposition =>
      [grassoCorporeo, acquaCorporea, massaMuscolare].where((v) => (v ?? 0) > 0).length >= 2;

  factory MemberDashboardStats.fromStore(
    AppStore store,
    Persona persona, {
    DateTime? now,
  }) {
    final dosi = store
        .prossimeDosi(window: const Duration(hours: 12))
        .where((d) => d.personaId == persona.id)
        .toList();
    return MemberDashboardStats.fromData(
      persona: persona,
      malattie: store.malattieDi(persona.id),
      referti: store.refertiDi(persona.id),
      prossimeDosi: dosi,
      severity: store.severityPersona(persona.id),
      ultimaTemperatura: store.ultimaTemperaturaDi(persona.id),
      now: now,
    );
  }

  factory MemberDashboardStats.fromData({
    required Persona persona,
    required List<Malattia> malattie,
    required List<RefertoMedico> referti,
    required List<ProssimaDose> prossimeDosi,
    required Severity severity,
    double? ultimaTemperatura,
    DateTime? now,
  }) {
    final refNow = now ?? DateTime.now();
    final refDate = DateTime(refNow.year, refNow.month, refNow.day);
    final etaAnni = AppDates.ageYears(persona.dataNascita, at: refNow);
    final etaMesi = AppDates.ageMonths(persona.dataNascita, at: refNow);
    final isMinore = etaAnni < 18;

    // --- Salute & Malattie ---
    final malattieAttive = malattie.where((m) => m.inCorso).toList();
    Malattia? malattiaPrincipale;
    for (final m in malattieAttive) {
      if (malattiaPrincipale == null) {
        malattiaPrincipale = m;
      } else if (m.severity.index > malattiaPrincipale.severity.index) {
        malattiaPrincipale = m;
      } else if (m.severity.index == malattiaPrincipale.severity.index) {
        final mLast = m.ultimaMisurazione?.ora;
        final curLast = malattiaPrincipale.ultimaMisurazione?.ora;
        if (mLast != null && (curLast == null || mLast.isAfter(curLast))) {
          malattiaPrincipale = m;
        }
      }
    }

    final resolvedTemp = ultimaTemperatura ?? malattiaPrincipale?.ultimaTemperatura;
    final trendFebbre = malattiaPrincipale?.trend;

    var serieFebbre = <MisurazioneFebbre>[];
    if (malattiaPrincipale != null && malattiaPrincipale.misurazioni.isNotEmpty) {
      final allFebbre = malattiaPrincipale.misurazioniOrdinate;
      final cutoff48h = refNow.subtract(const Duration(hours: 48));
      final recent = allFebbre.where((m) => !m.ora.isBefore(cutoff48h)).toList();
      if (recent.isNotEmpty) {
        serieFebbre = recent;
      } else {
        serieFebbre = allFebbre.length > 10 ? allFebbre.sublist(allFebbre.length - 10) : allFebbre;
      }
    }

    final prossimaDose = prossimeDosi.isEmpty ? null : prossimeDosi.first;

    final cutoff12M = DateTime(refNow.year - 1, refNow.month, refNow.day);
    final ep12M = malattie.where((m) {
      final startDate = DateTime(m.dataInizio.year, m.dataInizio.month, m.dataInizio.day);
      return !startDate.isBefore(cutoff12M);
    }).toList();
    final episodiUltimi12Mesi = ep12M.length;
    final durataMediaGiorni12Mesi = ep12M.isEmpty
        ? null
        : ep12M.map((m) => m.durataGiorni).reduce((a, b) => a + b) / ep12M.length;

    int? giorniSano;
    if (malattieAttive.isEmpty) {
      DateTime? latestFine;
      for (final m in malattie) {
        final fine = m.dataFine;
        if (fine != null && (latestFine == null || fine.isAfter(latestFine))) {
          latestFine = fine;
        }
      }
      if (latestFine != null) {
        final fineDate = DateTime(latestFine.year, latestFine.month, latestFine.day);
        final diff = refDate.difference(fineDate).inDays;
        giorniSano = diff < 0 ? 0 : diff;
      }
    }

    final episodiPerMese = <MonthlyEpisodeBucket>[];
    for (var i = 11; i >= 0; i--) {
      final monthDate = DateTime(refNow.year, refNow.month - i, 1);
      final count = malattie
          .where((m) => m.dataInizio.year == monthDate.year && m.dataInizio.month == monthDate.month)
          .length;
      episodiPerMese.add(MonthlyEpisodeBucket(
        year: monthDate.year,
        month: monthDate.month,
        count: count,
      ));
    }

    // --- Corpo, Crescita & Percentili OMS ---
    final misurazioni = persona.misurazioniOrdinate;
    final ultimaMisurazione = misurazioni.isEmpty ? null : misurazioni.last;

    final seriePeso = misurazioni.where((m) => (m.peso ?? 0) > 0).toList();
    final peso = seriePeso.isEmpty ? null : seriePeso.last.peso;
    final deltaPeso = seriePeso.length >= 2
        ? seriePeso.last.peso! - seriePeso[seriePeso.length - 2].peso!
        : null;

    final serieAltezza = misurazioni.where((m) => (m.altezza ?? 0) > 0).toList();
    final altezza = serieAltezza.isEmpty ? null : serieAltezza.last.altezza;
    final deltaAltezza = serieAltezza.length >= 2
        ? serieAltezza.last.altezza! - serieAltezza[serieAltezza.length - 2].altezza!
        : null;

    final serieBmi = <MisurazioneCrescita>[];
    for (final m in misurazioni) {
      double? resolvedBmi = (m.bmi != null && m.bmi! > 0) ? m.bmi : null;
      if (resolvedBmi == null && (m.peso ?? 0) > 0 && (m.altezza ?? 0) > 0) {
        final hMeters = m.altezza! / 100.0;
        resolvedBmi = m.peso! / (hMeters * hMeters);
      }
      if (resolvedBmi != null && resolvedBmi > 0) {
        serieBmi.add(m.bmi == resolvedBmi ? m : m.copyWith(bmi: resolvedBmi));
      }
    }
    final bmi = serieBmi.isEmpty ? null : serieBmi.last.bmi;
    final bmiRange = HealthRangeService.getBmiRange();
    final bmiSeverity = (isMinore || bmi == null)
        ? null
        : (bmi >= bmiRange.min && bmi <= bmiRange.max)
            ? Severity.ok
            : (bmi >= 16.5 && bmi <= 30.0)
                ? Severity.warning
                : Severity.critical;

    double? percentilePeso;
    double? percentileAltezza;
    String? descrizionePercentilePeso;
    String? descrizionePercentileAltezza;
    if (isMinore) {
      final sessoEnum = switch (persona.sesso) {
        'M' => Sesso.maschio,
        'F' => Sesso.femmina,
        _ => Sesso.neutro,
      };
      if (peso != null) {
        percentilePeso = PercentileService.calcolaPercentile(
          etaMesi: etaMesi,
          valore: peso,
          tipo: PercentileType.peso,
          sesso: sessoEnum,
        );
        if (percentilePeso != null) {
          descrizionePercentilePeso = PercentileService.descrizionePercentile(percentilePeso);
        }
      }
      if (altezza != null) {
        percentileAltezza = PercentileService.calcolaPercentile(
          etaMesi: etaMesi,
          valore: altezza,
          tipo: PercentileType.altezza,
          sesso: sessoEnum,
        );
        if (percentileAltezza != null) {
          descrizionePercentileAltezza =
              PercentileService.descrizionePercentile(percentileAltezza);
        }
      }
    }

    final grasso = (ultimaMisurazione?.grassoCorporeo ?? 0) > 0
        ? ultimaMisurazione!.grassoCorporeo
        : null;
    final acqua = (ultimaMisurazione?.acquaCorporea ?? 0) > 0
        ? ultimaMisurazione!.acquaCorporea
        : null;
    final muscolo = (ultimaMisurazione?.massaMuscolare ?? 0) > 0
        ? ultimaMisurazione!.massaMuscolare
        : null;
    final osso = (ultimaMisurazione?.massaOssea ?? 0) > 0
        ? ultimaMisurazione!.massaOssea
        : null;

    final sessoCode = persona.sesso == 'F' ? 'F' : 'M';
    final fatRange = grasso != null ? HealthRangeService.getBodyFatRange(etaAnni, sessoCode) : null;
    final waterRange = acqua != null ? HealthRangeService.getBodyWaterRange(sessoCode) : null;
    final muscleRange =
        muscolo != null ? HealthRangeService.getMuscleMassRange(sessoCode, altezza ?? 170) : null;
    final boneRange =
        osso != null ? HealthRangeService.getBoneMassRange(sessoCode, peso ?? 70) : null;

    // --- Referti Medici ---
    final refertiOrdinati = [...referti]..sort((a, b) => b.data.compareTo(a.data));
    final ultimoReferto = refertiOrdinati.isEmpty ? null : refertiOrdinati.first;
    int? giorniDaUltimoReferto;
    if (ultimoReferto != null) {
      final refUltDate =
          DateTime(ultimoReferto.data.year, ultimoReferto.data.month, ultimoReferto.data.day);
      final diff = refDate.difference(refUltDate).inDays;
      giorniDaUltimoReferto = diff < 0 ? 0 : diff;
    }
    final refertoDatato = giorniDaUltimoReferto != null && giorniDaUltimoReferto > 365;

    final parametri = aggregaParametri(refertiOrdinati);
    final parametriFuoriRange =
        parametri.where((p) => p.ultimo.valore.stato.isFuoriRange).toList();
    final parametriNellaNorma =
        parametri.where((p) => p.ultimo.valore.stato == StatoValoreReferto.normale).length;
    final parametriValutati =
        parametri.where((p) => p.ultimo.valore.stato != StatoValoreReferto.nonSpecificato).length;
    final percentualeNorma =
        parametriValutati == 0 ? null : parametriNellaNorma / parametriValutati;

    final parametriInEvidenza = <ParametroStorico>[];
    for (final p in parametriFuoriRange) {
      if (parametriInEvidenza.length < 4) parametriInEvidenza.add(p);
    }
    if (parametriInEvidenza.length < 4) {
      for (final p in parametri) {
        if (parametriInEvidenza.contains(p)) continue;
        final v = p.ultimo.valore;
        if (v.valoreNumerico != null && (v.rangeMin != null || v.rangeMax != null)) {
          parametriInEvidenza.add(p);
          if (parametriInEvidenza.length >= 4) break;
        }
      }
    }
    if (parametriInEvidenza.length < 4) {
      for (final p in parametri) {
        if (parametriInEvidenza.contains(p)) continue;
        parametriInEvidenza.add(p);
        if (parametriInEvidenza.length >= 4) break;
      }
    }

    // --- Sport & AI ---
    final hasSport = persona.attivitaSportive.isNotEmpty ||
        (persona.preferenzaAllenamento?.trim().isNotEmpty ?? false);
    final hasAiAnalysis = persona.ultimaAnalisiAi?.trim().isNotEmpty ?? false;

    final sportParts = <String>[];
    for (final a in persona.attivitaSportive.take(2)) {
      final s = a.sport.trim();
      if (s.isEmpty) continue;
      final vol = a.kmOreSettimanali.trim();
      sportParts.add(vol.isNotEmpty ? '$s ($vol)' : s);
    }
    var sportSummary = sportParts.join(' • ');
    if (persona.attivitaSportive.length > 2) {
      sportSummary = '$sportSummary +${persona.attivitaSportive.length - 2}';
    }

    final prefParts = <String>[
      if (persona.preferenzaAllenamento?.trim().isNotEmpty ?? false)
        persona.preferenzaAllenamento!.trim(),
      if (persona.durataAllenamento?.trim().isNotEmpty ?? false)
        persona.durataAllenamento!.trim(),
    ];
    final workoutPrefLabel = prefParts.isEmpty ? null : prefParts.join(' • ');

    // --- Sparkline compatta ---
    CompactSparklineData? compactSparkline;
    if (malattieAttive.isNotEmpty && serieFebbre.length >= 2) {
      compactSparkline = CompactSparklineData(
        kind: CompactSparklineKind.febbre,
        values: serieFebbre.map((m) => m.valore).toList(),
        severity: Fever.severityOf(resolvedTemp),
      );
    } else if (isMinore && serieAltezza.length >= 2) {
      compactSparkline = CompactSparklineData(
        kind: CompactSparklineKind.altezza,
        values: serieAltezza.map((m) => m.altezza!).toList(),
      );
    } else if (seriePeso.length >= 2) {
      compactSparkline = CompactSparklineData(
        kind: CompactSparklineKind.peso,
        values: seriePeso.map((m) => m.peso!).toList(),
      );
    } else if (serieAltezza.length >= 2) {
      compactSparkline = CompactSparklineData(
        kind: CompactSparklineKind.altezza,
        values: serieAltezza.map((m) => m.altezza!).toList(),
      );
    }

    // --- Tab default all'espansione ---
    final MemberChartTab defaultExpandedTab;
    if (malattieAttive.isNotEmpty) {
      defaultExpandedTab = MemberChartTab.salute;
    } else if (parametriFuoriRange.isNotEmpty) {
      defaultExpandedTab = MemberChartTab.referti;
    } else if (seriePeso.length >= 2 || serieAltezza.length >= 2) {
      defaultExpandedTab = MemberChartTab.trend;
    } else if (ultimaMisurazione != null) {
      defaultExpandedTab = MemberChartTab.corpo;
    } else if (refertiOrdinati.isNotEmpty) {
      defaultExpandedTab = MemberChartTab.referti;
    } else {
      defaultExpandedTab = MemberChartTab.salute;
    }

    return MemberDashboardStats(
      persona: persona,
      severity: severity,
      isMinore: isMinore,
      malattieAttive: malattieAttive,
      malattiaPrincipale: malattiaPrincipale,
      ultimaTemperatura: resolvedTemp,
      trendFebbre: trendFebbre,
      serieFebbre: serieFebbre,
      prossimaDose: prossimaDose,
      episodiUltimi12Mesi: episodiUltimi12Mesi,
      durataMediaGiorni12Mesi: durataMediaGiorni12Mesi,
      giorniSano: giorniSano,
      episodiPerMese: episodiPerMese,
      misurazioni: misurazioni,
      ultimaMisurazione: ultimaMisurazione,
      seriePeso: seriePeso,
      peso: peso,
      deltaPeso: deltaPeso,
      serieAltezza: serieAltezza,
      altezza: altezza,
      deltaAltezza: deltaAltezza,
      serieBmi: serieBmi,
      bmi: bmi,
      bmiRange: bmiRange,
      bmiSeverity: bmiSeverity,
      percentilePeso: percentilePeso,
      percentileAltezza: percentileAltezza,
      descrizionePercentilePeso: descrizionePercentilePeso,
      descrizionePercentileAltezza: descrizionePercentileAltezza,
      grassoCorporeo: grasso,
      acquaCorporea: acqua,
      massaMuscolare: muscolo,
      massaOssea: osso,
      fatRange: fatRange,
      waterRange: waterRange,
      muscleRange: muscleRange,
      boneRange: boneRange,
      referti: refertiOrdinati,
      ultimoReferto: ultimoReferto,
      giorniDaUltimoReferto: giorniDaUltimoReferto,
      refertoDatato: refertoDatato,
      parametri: parametri,
      parametriFuoriRange: parametriFuoriRange,
      parametriNellaNorma: parametriNellaNorma,
      parametriValutati: parametriValutati,
      percentualeNorma: percentualeNorma,
      parametriInEvidenza: parametriInEvidenza,
      hasSport: hasSport,
      hasAiAnalysis: hasAiAnalysis,
      sportSummary: sportSummary,
      workoutPrefLabel: workoutPrefLabel,
      compactSparkline: compactSparkline,
      defaultExpandedTab: defaultExpandedTab,
    );
  }
}

/// Indicatori aggregati dell'intera famiglia per la KPI strip della Home.
class FamilyOverviewStats {
  final int totalePersone;
  final int personeInCura;
  final int inSalute;
  final int febbreAltaCount;
  final int parametriFuoriRangeTotali;
  final int refertiTotali;
  final ProssimaDose? prossimaDoseImminente;
  final int remindersCount;

  const FamilyOverviewStats({
    required this.totalePersone,
    required this.personeInCura,
    required this.inSalute,
    required this.febbreAltaCount,
    required this.parametriFuoriRangeTotali,
    required this.refertiTotali,
    required this.prossimaDoseImminente,
    required this.remindersCount,
  });

  factory FamilyOverviewStats.fromStore(AppStore store, {DateTime? now}) {
    final persone = store.persone;
    final inCuraIds = <int>{};
    for (final m in store.malattieInCorso) {
      inCuraIds.add(m.personaId);
    }

    var personeInCura = 0;
    var parametriFuoriRangeTotali = 0;
    for (final p in persone) {
      if (p.id != null && inCuraIds.contains(p.id)) {
        personeInCura++;
      }
      final params = store.parametriStoriciDi(p.id);
      parametriFuoriRangeTotali +=
          params.where((param) => param.ultimo.valore.stato.isFuoriRange).length;
    }

    final dosi = store.prossimeDosi(window: const Duration(hours: 6));

    return FamilyOverviewStats(
      totalePersone: persone.length,
      personeInCura: personeInCura,
      inSalute: (persone.length - personeInCura).clamp(0, persone.length),
      febbreAltaCount: store.malattieConFebbreAlta.length,
      parametriFuoriRangeTotali: parametriFuoriRangeTotali,
      refertiTotali: store.referti.length,
      prossimaDoseImminente: dosi.isEmpty ? null : dosi.first,
      remindersCount: store.upcomingReminders.length,
    );
  }
}
