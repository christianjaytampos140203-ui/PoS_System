// lib/screens/auth/components/primary_button.dart
import 'package:flutter/material.dart';
import 'package:retail_pos/screens/responsive/responsive_widgets.dart';
import '../../../theme/app_typography.dart';

class PrimaryButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final bool isLoading;
  final String label;
  final bool isFullWidth;
  final double? height;

  const PrimaryButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
    required this.label,
    this.isFullWidth = true,
    this.height,
  });

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final bool isDisabled = widget.onPressed == null || widget.isLoading;
    final ThemeData theme = Theme.of(context);

    final double buttonHeight = widget.height ?? ResponsiveValue<double>(
      smallMobile: 48,
      largeMobile: 50,
      tablet: 54,
      smallDesktop: 54,
      desktop: 54,
      ultraWide: 56,
    ).resolve(context);

    final double borderRadius = ResponsiveValue<double>(
      smallMobile: 12,
      largeMobile: 14,
      tablet: 16,
      smallDesktop: 16,
      desktop: 16,
      ultraWide: 18,
    ).resolve(context);

    final double scale = _isPressed ? 0.98 : (_isHovered && !isDisabled ? 1.01 : 1.0);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        child: AnimatedScale(
          scale: scale,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            height: buttonHeight,
            width: widget.isFullWidth ? double.infinity : null,
            decoration: BoxDecoration(
              gradient: isDisabled
                  ? LinearGradient(
                      colors: [
                        theme.colorScheme.onSurface.withValues(alpha: 0.1),
                        theme.colorScheme.onSurface.withValues(alpha: 0.05),
                      ],
                    )
                  : LinearGradient(
                      colors: _isPressed
                          ? [theme.colorScheme.primary, theme.colorScheme.secondary]
                          : [theme.colorScheme.primary, theme.colorScheme.primary.withValues(alpha: 0.8)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
              borderRadius: BorderRadius.circular(borderRadius),
              boxShadow: _isHovered && !isDisabled && !_isPressed
                  ? [
                      BoxShadow(
                        color: theme.colorScheme.primary.withValues(alpha: 0.35),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ]
                  : null,
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: widget.onPressed,
                borderRadius: BorderRadius.circular(borderRadius),
                highlightColor: Colors.transparent,
                splashColor: Colors.white.withValues(alpha: 0.15),
                child: Center(
                  child: widget.isLoading
                      ? SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.8,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isDisabled ? theme.colorScheme.onSurface : Colors.white,
                            ),
                          ),
                        )
                      : Text(
                          widget.label,
                          style: AppTypography.buttonText.copyWith(
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}