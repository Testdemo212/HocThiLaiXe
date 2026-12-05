import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class GlassColors {
  static const bgGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0F172A), Color(0xFF1E293B), Color(0xFF0F4C81)],
  );
  static const primary = Color(0xFF38BDF8);
  static const success = Color(0xFF34D399);
  static const danger = Color(0xFFF87171);
  static const warning = Color(0xFFFBBF24);
  static const neutral = Color(0xFF94A3B8);
  static const glassBorder = Colors.white24;
}

class GlassTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: Colors.transparent,
      textTheme: GoogleFonts.outfitTextTheme(ThemeData.dark().textTheme),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
    );
  }
}

class GlassCard extends StatelessWidget {
  final Widget child;
  final double blur;
  final double opacity;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;

  const GlassCard({
    super.key,
    required this.child,
    this.blur = 15.0,
    this.opacity = 0.1,
    this.padding = const EdgeInsets.all(16),
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(24));
    // Mirror-like glass: brighter at the top-left, a thin light rim on top.
    final panel = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: opacity + 0.08),
            Colors.white.withValues(alpha: opacity * 0.45),
          ],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22), width: 1.2),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: const Alignment(0, -0.6),
          colors: [Colors.white.withValues(alpha: 0.10), Colors.white.withValues(alpha: 0)],
        ),
      ),
      child: child,
    );
    return Container(
      margin: margin,
      child: ClipRRect(
        borderRadius: radius,
        // A backdrop filter forces an extra offscreen pass on every frame, even
        // at sigma 0, so it is skipped when no blur is wanted (long lists).
        child: blur > 0
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                child: panel,
              )
            : panel,
      ),
    );
  }
}
