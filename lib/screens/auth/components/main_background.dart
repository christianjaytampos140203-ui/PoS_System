import 'dart:math';
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

/// A premium multi‑layer background with ambient lighting,
/// subtle motion, and enterprise visual depth.
class EnhancedBackground extends StatefulWidget {
  const EnhancedBackground({super.key});

  @override
  State<EnhancedBackground> createState() => _EnhancedBackgroundState();
}

class _EnhancedBackgroundState extends State<EnhancedBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 22),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.sizeOf(context);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final double t = _controller.value;

        return RepaintBoundary(
          child: Container(
            decoration: BoxDecoration(
              gradient: _buildMeshGradient(t),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Ambient light blobs
                CustomPaint(
                  painter: _AmbientLightPainter(
                    animationValue: t,
                    size: screenSize,
                  ),
                ),
                // Subtle geometric pattern
                CustomPaint(
                  painter: const _PatternPainter(),
                  size: screenSize,
                ),
                // Noise texture (light grain)
                CustomPaint(
                  painter: const _NoisePainter(),
                  size: screenSize,
                ),
                // Vignette overlay
                Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.center,
                      radius: 0.8,
                      colors: [
                        Colors.transparent,
                        Colors.transparent,
                        AppColors.primaryDark.withValues(alpha: 0.08),
                        AppColors.primaryDark.withValues(alpha: 0.18),
                      ],
                      stops: const [0.0, 0.6, 0.85, 1.0],
                    ),
                  ),
                ),
                // Soft glow behind content
                Positioned(
                  top: screenSize.height * 0.1,
                  left: screenSize.width * 0.1,
                  right: screenSize.width * 0.1,
                  bottom: screenSize.height * 0.1,
                  child: IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0.04),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                          radius: 0.9,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  LinearGradient _buildMeshGradient(double t) {
    final double shift = t * 0.2;
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        AppColors.background,
        AppColors.surfaceVariant,
        AppColors.primarySurface.withValues(alpha: 0.25),
        AppColors.primary.withValues(alpha: 0.04),
        AppColors.background,
      ],
      stops: [
        0.0,
        0.3 + shift * 0.1,
        0.6 - shift * 0.1,
        0.85 + shift * 0.05,
        1.0,
      ],
    );
  }
}

// ── Ambient Light Painter ────────────────────────────────────────────

class _AmbientLightPainter extends CustomPainter {
  final double animationValue;
  final Size size;

  _AmbientLightPainter({required this.animationValue, required this.size});

  @override
  void paint(Canvas canvas, Size size) {
    final maskFilter = MaskFilter.blur(BlurStyle.normal, 60.0);
    final paint = Paint()
      ..maskFilter = maskFilter
      ..style = PaintingStyle.fill;

    // Circle 1
    final center1 = Offset(
      size.width * (0.1 + 0.08 * sin(animationValue * 2.0 * pi)),
      size.height * (0.05 + 0.04 * cos(animationValue * 2.0 * pi + 0.5)),
    );
    paint.color = AppColors.primaryLight.withValues(alpha: 0.08);
    canvas.drawCircle(center1, size.width * 0.35, paint);

    // Circle 2
    final center2 = Offset(
      size.width * (0.85 + 0.06 * cos(animationValue * 2.0 * pi + 1.2)),
      size.height * (0.88 + 0.06 * sin(animationValue * 2.0 * pi + 0.3)),
    );
    paint.color = AppColors.info.withValues(alpha: 0.06);
    canvas.drawCircle(center2, size.width * 0.4, paint);

    // Circle 3
    final center3 = Offset(
      size.width * (0.75 + 0.05 * sin(animationValue * 2.0 * pi + 2.0)),
      size.height * (0.45 + 0.05 * cos(animationValue * 2.0 * pi + 0.8)),
    );
    paint.color = AppColors.secondary.withValues(alpha: 0.04);
    canvas.drawCircle(center3, size.width * 0.25, paint);

    // Circle 4
    final center4 = Offset(
      size.width * (0.15 + 0.07 * cos(animationValue * 2.0 * pi + 0.1)),
      size.height * (0.85 + 0.05 * sin(animationValue * 2.0 * pi + 1.7)),
    );
    paint.color = const Color(0xFF7C3AED).withValues(alpha: 0.03);
    canvas.drawCircle(center4, size.width * 0.2, paint);
  }

  @override
  bool shouldRepaint(covariant _AmbientLightPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.size != size;
  }
}

// ── Geometric Pattern Painter ──────────────────────────────────────

class _PatternPainter extends CustomPainter {
  const _PatternPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.03)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    const double spacing = 48.0;
    for (double x = 0; x <= size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }

    final dotPaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.015)
      ..style = PaintingStyle.fill;
    for (double x = 0; x <= size.width; x += spacing) {
      for (double y = 0; y <= size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1.5, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PatternPainter oldDelegate) => false;
}

// ─── Noise Texture Painter ──────────────────────────────────────────

class _NoisePainter extends CustomPainter {
  const _NoisePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Random random = Random(42);
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.012)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < 300; i++) {
      final double x = random.nextDouble() * size.width;
      final double y = random.nextDouble() * size.height;
      final double radius = 0.5 + random.nextDouble() * 1.0;
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _NoisePainter oldDelegate) => false;
}