import 'package:flutter/material.dart';
import '../utils/health.dart';

/// Token cromatici "Clinical Tech" per tema chiaro e scuro.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  final Color primary;
  final Color primarySoft;
  final Color accent;
  final Color accentSoft;
  final Color ok;
  final Color okBg;
  final Color info;
  final Color infoBg;
  final Color warning;
  final Color warningBg;
  final Color critical;
  final Color criticalBg;
  final Color bg;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;

  const AppColors({
    required this.primary,
    required this.primarySoft,
    required this.accent,
    required this.accentSoft,
    required this.ok,
    required this.okBg,
    required this.info,
    required this.infoBg,
    required this.warning,
    required this.warningBg,
    required this.critical,
    required this.criticalBg,
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
  });

  static const AppColors light = AppColors(
    primary: Color(0xFF4F46E5),
    primarySoft: Color(0xFFEEF2FF),
    accent: Color(0xFFFF8C42),
    accentSoft: Color(0xFFFFF4ED),
    ok: Color(0xFF10B981),
    okBg: Color(0xFFECFDF5),
    info: Color(0xFF3B82F6),
    infoBg: Color(0xFFEFF6FF),
    warning: Color(0xFFF59E0B),
    warningBg: Color(0xFFFFFBEB),
    critical: Color(0xFFEF4444),
    criticalBg: Color(0xFFFEF2F2),
    bg: Color(0xFFF8FAFC),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF1F5F9),
    border: Color(0xFFE2E8F0),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF64748B),
  );

  static const AppColors dark = AppColors(
    primary: Color(0xFF6366F1),
    primarySoft: Color(0xFF1E1B4B),
    accent: Color(0xFFFB923C),
    accentSoft: Color(0xFF431407),
    ok: Color(0xFF10B981),
    okBg: Color(0xFF064E3B),
    info: Color(0xFF3B82F6),
    infoBg: Color(0xFF172554),
    warning: Color(0xFFF59E0B),
    warningBg: Color(0xFF451A03),
    critical: Color(0xFFEF4444),
    criticalBg: Color(0xFF450A0A),
    bg: Color(0xFF0B1120),
    surface: Color(0xFF111827),
    surfaceAlt: Color(0xFF1E293B),
    border: Color(0xFF1F2937),
    textPrimary: Color(0xFFF8FAFC),
    textSecondary: Color(0xFF94A3B8),
  );

  /// 8 colori ad alto contrasto per serie dati (es. farmaci su grafico febbre).
  static const List<Color> chartSeries = [
    Color(0xFF4F46E5), // Indigo
    Color(0xFF0EA5A4), // Teal
    Color(0xFFFF8C42), // Orange
    Color(0xFFEC4899), // Rose
    Color(0xFF3B82F6), // Sky
    Color(0xFF8B5CF6), // Violet
    Color(0xFF10B981), // Emerald
    Color(0xFFF59E0B), // Amber
  ];

  static const List<Color> _avatarPalette = [
    Color(0xFF4F46E5),
    Color(0xFF0EA5A4),
    Color(0xFFFF8C42),
    Color(0xFF8B5CF6),
    Color(0xFF3B82F6),
    Color(0xFF10B981),
    Color(0xFFEC4899),
  ];

  Color ofSeverity(Severity s) {
    switch (s) {
      case Severity.ok:
        return ok;
      case Severity.info:
        return info;
      case Severity.warning:
        return warning;
      case Severity.critical:
        return critical;
    }
  }

  Color bgOfSeverity(Severity s) {
    switch (s) {
      case Severity.ok:
        return okBg;
      case Severity.info:
        return infoBg;
      case Severity.warning:
        return warningBg;
      case Severity.critical:
        return criticalBg;
    }
  }

  /// Colore deterministico per l'avatar di un familiare.
  Color avatarTint(int seed) => _avatarPalette[seed.abs() % _avatarPalette.length];

  @override
  AppColors copyWith({
    Color? primary,
    Color? primarySoft,
    Color? accent,
    Color? accentSoft,
    Color? ok,
    Color? okBg,
    Color? info,
    Color? infoBg,
    Color? warning,
    Color? warningBg,
    Color? critical,
    Color? criticalBg,
    Color? bg,
    Color? surface,
    Color? surfaceAlt,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
  }) {
    return AppColors(
      primary: primary ?? this.primary,
      primarySoft: primarySoft ?? this.primarySoft,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      ok: ok ?? this.ok,
      okBg: okBg ?? this.okBg,
      info: info ?? this.info,
      infoBg: infoBg ?? this.infoBg,
      warning: warning ?? this.warning,
      warningBg: warningBg ?? this.warningBg,
      critical: critical ?? this.critical,
      criticalBg: criticalBg ?? this.criticalBg,
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      primary: Color.lerp(primary, other.primary, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      ok: Color.lerp(ok, other.ok, t)!,
      okBg: Color.lerp(okBg, other.okBg, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoBg: Color.lerp(infoBg, other.infoBg, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningBg: Color.lerp(warningBg, other.warningBg, t)!,
      critical: Color.lerp(critical, other.critical, t)!,
      criticalBg: Color.lerp(criticalBg, other.criticalBg, t)!,
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
    );
  }
}

extension AppColorsX on BuildContext {
  AppColors get appColors => Theme.of(this).extension<AppColors>() ?? AppColors.light;
}
