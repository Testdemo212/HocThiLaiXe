import 'package:flutter/material.dart';

import '../brand.dart';
import '../theme/glass_theme.dart';

/// The thibanglx logo: a glossy rounded badge with a wheel mark and the
/// name as a wordmark. Used as the hero at the top of the home screen.
class BrandHero extends StatelessWidget {
  const BrandHero({super.key, this.subtitle, this.size = 58});

  final String? subtitle;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        BrandBadge(size: size),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: ShaderMask(
                  blendMode: BlendMode.srcIn,
                  shaderCallback: (r) => const LinearGradient(
                    colors: [Colors.white, GlassColors.primary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ).createShader(r),
                  child: Text(
                    Brand.name,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: size * 0.56,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                      height: 1.05,
                    ),
                  ),
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: GlassColors.neutral, fontSize: 12.5, height: 1.3),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Glossy badge alone (launcher-like mark).
class BrandBadge extends StatelessWidget {
  const BrandBadge({super.key, this.size = 58});
  final double size;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.32);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: const LinearGradient(
          colors: [Color(0xFF5EEAD4), GlassColors.primary, Color(0xFF1D4ED8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(color: GlassColors.primary.withValues(alpha: 0.45), blurRadius: 18, offset: const Offset(0, 6)),
        ],
      ),
      child: Stack(
        children: [
          // Mirror shine on the upper half.
          Positioned.fill(
            child: ClipRRect(
              borderRadius: radius,
              child: Align(
                alignment: Alignment.topCenter,
                child: FractionallySizedBox(
                  heightFactor: 0.5,
                  widthFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.white.withValues(alpha: 0.55), Colors.white.withValues(alpha: 0.05)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Center(child: Icon(Icons.radio_button_checked_rounded, color: Colors.white, size: size * 0.56)),
        ],
      ),
    );
  }
}

/// Floating glossy round icon button with a label under it. Replaces the
/// square colour tiles of the practice menu.
class GlassOrbButton extends StatelessWidget {
  const GlassOrbButton({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.hint,
    this.size = 60,
  });

  final IconData icon;
  final String label;
  final String? hint;
  final Color color;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: hint == null ? label : '$label, $hint',
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: const Alignment(-0.35, -0.45),
                    radius: 0.95,
                    colors: [
                      Color.lerp(color, Colors.white, 0.55)!.withValues(alpha: 0.95),
                      color.withValues(alpha: 0.85),
                      Color.lerp(color, Colors.black, 0.45)!.withValues(alpha: 0.9),
                    ],
                    stops: const [0, 0.45, 1],
                  ),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1.2),
                  boxShadow: [
                    BoxShadow(color: color.withValues(alpha: 0.45), blurRadius: 16, offset: const Offset(0, 6)),
                  ],
                ),
                child: Icon(icon, color: Colors.white, size: size * 0.46),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, height: 1.2),
              ),
              if (hint != null)
                Text(
                  hint!,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: GlassColors.neutral, fontSize: 11),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
