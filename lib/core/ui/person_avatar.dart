import 'package:flutter/material.dart';
import '../../data/models/persona.dart';
import '../theme/app_colors.dart';
import '../utils/health.dart';

/// Avatar della persona con colore deterministico, Hero opzionale e pallino stato.
class PersonAvatar extends StatelessWidget {
  final Persona persona;
  final double radius;
  final Severity? severity;
  final Object? heroTag;
  final bool showStatusDot;

  const PersonAvatar({
    super.key,
    required this.persona,
    this.radius = 24,
    this.severity,
    this.heroTag,
    this.showStatusDot = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final tint = c.avatarTint(persona.id ?? persona.nome.hashCode);
    final statusColor = severity != null ? c.ofSeverity(severity!) : c.ok;

    final circle = Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tint.withValues(alpha: 0.22),
            tint.withValues(alpha: 0.08),
          ],
        ),
        border: Border.all(color: tint.withValues(alpha: 0.45), width: 1.5),
      ),
      alignment: Alignment.center,
      child: Text(
        persona.iniziale,
        style: TextStyle(
          fontSize: radius * 0.85,
          fontWeight: FontWeight.w800,
          color: tint,
        ),
      ),
    );

    final avatar = heroTag != null ? Hero(tag: heroTag!, child: Material(type: MaterialType.transparency, child: circle)) : circle;

    if (!showStatusDot) return avatar;

    final dotSize = (radius * 0.56).clamp(11.0, 18.0);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        Positioned(
          right: -1,
          bottom: -1,
          child: Container(
            width: dotSize,
            height: dotSize,
            decoration: BoxDecoration(
              color: statusColor,
              shape: BoxShape.circle,
              border: Border.all(color: c.surface, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}
