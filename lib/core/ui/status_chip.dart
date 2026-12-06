import 'package:flutter/material.dart';
import '../../data/models/malattia.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/health.dart';

/// Pillola semantica per stati clinici e tag.
class StatusChip extends StatelessWidget {
  final String label;
  final Severity severity;
  final IconData? icon;
  final bool compact;

  const StatusChip({
    super.key,
    required this.label,
    this.severity = Severity.info,
    this.icon,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final fg = c.ofSeverity(severity);
    final bg = c.bgOfSeverity(severity);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 12 : 14, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTheme.tabular(
              TextStyle(
                fontSize: compact ? 11 : 12,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Badge compatto con ultima temperatura e freccia di tendenza.
class FeverBadge extends StatelessWidget {
  final Malattia malattia;
  final bool compact;

  const FeverBadge({super.key, required this.malattia, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final temp = malattia.ultimaTemperatura;
    if (temp == null) return const SizedBox.shrink();

    final c = context.appColors;
    final severity = Fever.severityOf(temp);
    final fg = c.ofSeverity(severity);
    final bg = c.bgOfSeverity(severity);
    final trend = malattia.trend;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 9,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.thermostat, size: compact ? 12 : 14, color: fg),
          const SizedBox(width: 3),
          Text(
            Fever.format(temp),
            style: AppTheme.tabular(
              TextStyle(
                fontSize: compact ? 11 : 12,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
          if (trend == Trend.up || trend == Trend.down) ...[
            const SizedBox(width: 2),
            Icon(
              trend == Trend.up ? Icons.arrow_upward : Icons.arrow_downward,
              size: compact ? 12 : 13,
              color: trend == Trend.up ? c.critical : c.ok,
            ),
          ],
        ],
      ),
    );
  }
}
