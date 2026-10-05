// lib/screens/auth/components/login_background.dart
import 'dart:math';
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

class LoginBackground extends StatefulWidget {
  const LoginBackground({super.key});

  @override
  State<LoginBackground> createState() => _LoginBackgroundState();
}

class _LoginBackgroundState extends State<LoginBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 25),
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
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final double t = _controller.value;
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.primaryDark,
                AppColors.primary,
                AppColors.primaryLight,
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _BlobPainter(animationValue: t),
              ),
              CustomPaint(
                painter: _GridPainter(),
              ),
              Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.center,
                    radius: 0.8,
                    colors: [
                      Colors.transparent,
                      Colors.transparent,
                      AppColors.primaryDark.withValues(alpha: 0.4),
                      AppColors.primaryDark.withValues(alpha: 0.6),
                    ],
                    stops: const [0.0, 0.5, 0.8, 1.0],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BlobPainter extends CustomPainter {
  final double animationValue;

  _BlobPainter({required this.animationValue});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 80.0)
      ..style = PaintingStyle.fill;

    final center1 = Offset(
      size.width * (0.1 + 0.08 * sin(animationValue * 2 * pi)),
      size.height * (0.1 + 0.05 * cos(animationValue * 2 * pi + 0.5)),
    );
    paint.color = AppColors.brandGreenLight.withValues(alpha: 0.06);
    canvas.drawCircle(center1, size.width * 0.4, paint);

    final center2 = Offset(
      size.width * (0.9 + 0.06 * cos(animationValue * 2 * pi + 1.2)),
      size.height * (0.85 + 0.06 * sin(animationValue * 2 * pi + 0.3)),
    );
    paint.color = AppColors.brandGreenMedium.withValues(alpha: 0.05);
    canvas.drawCircle(center2, size.width * 0.35, paint);

    final center3 = Offset(
      size.width * (0.5 + 0.05 * sin(animationValue * 2 * pi + 2.0)),
      size.height * (0.5 + 0.05 * cos(animationValue * 2 * pi + 0.8)),
    );
    paint.color = AppColors.secondary.withValues(alpha: 0.04);
    canvas.drawCircle(center3, size.width * 0.3, paint);
  }

  @override
  bool shouldRepaint(covariant _BlobPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.02)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    const double spacing = 40.0;
    for (double x = 0; x <= size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) => false;
}