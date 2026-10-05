// lib/screens/auth/login_screen.dart
import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_colors.dart';
import '../../providers/auth_provider.dart';
import 'components/login_form.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.04, 0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _controller.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user != null && authProvider.user!.role != 'pending') {
        final route = authProvider.getInitialRoute();
        Navigator.pushReplacementNamed(context, route);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final bool isSmall = screenSize.width < 800;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background image with blur
          ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 6.0, sigmaY: 6.0),
            child: Image.asset(
              'assets/images/mainback.jpg',
              fit: BoxFit.cover,
              filterQuality: FilterQuality.high,
            ),
          ),
          // Dark overlay for readability
          Container(
            color: Colors.black.withValues(alpha: 0.20),
          ),
          SafeArea(
            child: isSmall
                ? _buildMobileLayout()
                : _buildDesktopLayout(),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopLayout() {
    return Row(
      children: [
        // ─── Left: Branding ──────────────────────────────────────
        Expanded(
          flex: 1,
          child: Padding(
            padding: const EdgeInsets.all(40.0),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final floatOffset = math.sin(_controller.value * 2.0 * math.pi) * 6.0;
                return FadeTransition(
                  opacity: _fadeAnimation,
                  child: Transform.translate(
                    offset: Offset(0, floatOffset),
                    child: child,
                  ),
                );
              },
              child: const _BrandSection(),
            ),
          ),
        ),
        // ─── Right: Login Card ──────────────────────────────────
        Expanded(
          flex: 1,
          child: Center(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return FadeTransition(
                  opacity: _fadeAnimation,
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: ScaleTransition(
                      scale: _scaleAnimation,
                      child: child,
                    ),
                  ),
                );
              },
              child: const Padding(
                padding: EdgeInsets.all(24.0),
                child: _LoginCard(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final floatOffset = math.sin(_controller.value * 2.0 * math.pi) * 4.0;
              return FadeTransition(
                opacity: _fadeAnimation,
                child: Transform.translate(
                  offset: Offset(0, floatOffset),
                  child: child,
                ),
              );
            },
            child: const _BrandSection(compact: true),
          ),
          const SizedBox(height: 40),
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return FadeTransition(
                opacity: _fadeAnimation,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: child,
                ),
              );
            },
            child: const _LoginCard(),
          ),
        ],
      ),
    );
  }
}

// ─── Branding Section ──────────────────────────────────────────────
class _BrandSection extends StatelessWidget {
  final bool compact;
  const _BrandSection({this.compact = false});

  @override
  Widget build(BuildContext context) {
    final textColor = Colors.white;
    final muted = textColor.withValues(alpha: 0.85);

    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            'Lasay Retail Store',
            style: TextStyle(
              color: textColor,
              fontSize: 36,
              fontWeight: FontWeight.bold,
              shadows: const [
                Shadow(offset: Offset(0, 2), blurRadius: 6, color: Colors.black26),
              ],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Point of Sale System',
            style: TextStyle(
              color: muted,
              fontSize: 18,
              fontWeight: FontWeight.w300,
              shadows: const [
                Shadow(offset: Offset(0, 1), blurRadius: 4, color: Colors.black26),
              ],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Container(
            width: 60,
            height: 3,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryLight],
              ),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Secure • Reliable • Fast',
            style: TextStyle(
              color: textColor.withValues(alpha: 0.7),
              fontSize: 16,
              fontWeight: FontWeight.w400,
              shadows: const [
                Shadow(offset: Offset(0, 1), blurRadius: 4, color: Colors.black26),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Lasay Retail Store',
          style: TextStyle(
            color: textColor,
            fontSize: 56,
            fontWeight: FontWeight.bold,
            shadows: const [
              Shadow(offset: Offset(0, 2), blurRadius: 8, color: Colors.black26),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Point of Sale System',
          style: TextStyle(
            color: muted,
            fontSize: 26,
            fontWeight: FontWeight.w300,
            shadows: const [
              Shadow(offset: Offset(0, 1), blurRadius: 4, color: Colors.black26),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Container(
          width: 60,
          height: 3,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primary, AppColors.primaryLight],
            ),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 28),
        Text(
          'Secure • Reliable • Fast',
          style: TextStyle(
            color: textColor.withValues(alpha: 0.8),
            fontSize: 18,
            fontWeight: FontWeight.w400,
            shadows: const [
              Shadow(offset: Offset(0, 1), blurRadius: 4, color: Colors.black26),
            ],
          ),
        ),
        const Spacer(),
        Text(
          'v2.0.0 • Enterprise Retail POS',
          style: TextStyle(
            color: textColor.withValues(alpha: 0.4),
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}

// ─── Login Card ──────────────────────────────────────────────────────
class _LoginCard extends StatelessWidget {
  const _LoginCard();

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final maxWidth = screenWidth > 800 ? 440.0 : double.infinity;

    return Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      padding: const EdgeInsets.all(32.0), // Reduced from 40 to 32
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 40,
            offset: const Offset(0, 20),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _DottedPatternPainter(),
              ),
            ),
          ),
          const LoginForm(),
        ],
      ),
    );
  }
}

// ─── Dotted Pattern Painter ──────────────────────────────────────────
class _DottedPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey.withValues(alpha: 0.06)
      ..style = PaintingStyle.fill;

    const double spacing = 24.0;
    const double radius = 1.5;

    for (double x = spacing; x < size.width; x += spacing) {
      for (double y = spacing; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DottedPatternPainter oldDelegate) => false;
}