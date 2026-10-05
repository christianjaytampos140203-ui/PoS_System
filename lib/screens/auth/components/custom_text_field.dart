// lib/screens/auth/components/custom_text_field.dart
import 'package:flutter/material.dart';
import 'package:retail_pos/screens/responsive/responsive_widgets.dart';
import '../../../theme/app_typography.dart';

class CustomTextField extends StatefulWidget {
  final TextEditingController controller;
  final String labelText;
  final String? hintText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final String? Function(String?)? validator;
  final bool enabled;
  final void Function(String)? onFieldSubmitted;
  final void Function(String)? onChanged;

  const CustomTextField({
    super.key,
    required this.controller,
    required this.labelText,
    this.hintText,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.validator,
    this.enabled = true,
    this.onFieldSubmitted,
    this.onChanged,
  });

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField> {
  final FocusNode _focusNode = FocusNode();
  bool _hasFocus = false;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      setState(() {
        _hasFocus = _focusNode.hasFocus;
      });
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color primaryColor = theme.colorScheme.primary;
    final Color errorColor = theme.colorScheme.error;
    final Color onSurfaceColor = theme.colorScheme.onSurface;

    final double borderRadius = ResponsiveValue<double>(
      smallMobile: 10,
      largeMobile: 12,
      tablet: 14,
      smallDesktop: 14,
      desktop: 14,
      ultraWide: 16,
    ).resolve(context);

    final EdgeInsets contentPadding = ResponsiveValue<EdgeInsets>(
      smallMobile: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      largeMobile: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      tablet: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      smallDesktop: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      desktop: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      ultraWide: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
    ).resolve(context);

    final double iconSize = ResponsiveValue<double>(
      smallMobile: 18,
      largeMobile: 20,
      tablet: 22,
      smallDesktop: 22,
      desktop: 22,
      ultraWide: 24,
    ).resolve(context);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: _hasFocus
              ? [
                  BoxShadow(
                    color: primaryColor.withValues(alpha: 0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: TextFormField(
          controller: widget.controller,
          focusNode: _focusNode,
          obscureText: widget.obscureText,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          validator: widget.validator,
          enabled: widget.enabled,
          onFieldSubmitted: widget.onFieldSubmitted,
          onChanged: widget.onChanged,
          style: AppTypography.bodyLarge.copyWith(
            color: onSurfaceColor,
          ),
          decoration: InputDecoration(
            labelText: widget.labelText,
            labelStyle: AppTypography.labelLarge.copyWith(
              color: _hasFocus
                  ? primaryColor
                  : widget.controller.text.isNotEmpty
                      ? onSurfaceColor
                      : onSurfaceColor.withValues(alpha: 0.6),
            ),
            floatingLabelBehavior: FloatingLabelBehavior.auto,
            hintText: widget.hintText,
            hintStyle: AppTypography.bodyMedium.copyWith(
              color: onSurfaceColor.withValues(alpha: 0.4),
            ),
            prefixIcon: widget.prefixIcon != null
                ? Icon(
                    widget.prefixIcon,
                    color: _hasFocus
                        ? primaryColor
                        : widget.controller.text.isNotEmpty
                            ? onSurfaceColor
                            : onSurfaceColor.withValues(alpha: 0.4),
                    size: iconSize,
                  )
                : null,
            suffixIcon: widget.suffixIcon,
            filled: true,
            fillColor: widget.enabled
                ? onSurfaceColor.withValues(alpha: 0.05)
                : onSurfaceColor.withValues(alpha: 0.02),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(borderRadius),
              borderSide: BorderSide(
                color: _isHovered && !_hasFocus
                    ? primaryColor.withValues(alpha: 0.3)
                    : onSurfaceColor.withValues(alpha: 0.15),
                width: _isHovered && !_hasFocus ? 1.5 : 1.0,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(borderRadius),
              borderSide: BorderSide(
                color: primaryColor,
                width: 2,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(borderRadius),
              borderSide: BorderSide(
                color: errorColor.withValues(alpha: 0.5),
                width: 1.5,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(borderRadius),
              borderSide: BorderSide(
                color: errorColor,
                width: 2,
              ),
            ),
            contentPadding: contentPadding,
            errorStyle: AppTypography.bodySmall.copyWith(
              color: errorColor,
              fontWeight: FontWeight.w500,
            ),
            errorMaxLines: 2,
          ),
        ),
      ),
    );
  }
}