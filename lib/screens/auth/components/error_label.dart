// lib/screens/auth/components/error_label.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/screens/responsive/responsive_widgets.dart';
import '../../../theme/app_typography.dart';

class ErrorLabel extends StatelessWidget {
  final String message;

  const ErrorLabel({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color errorColor = theme.colorScheme.error;

    final double borderRadius = ResponsiveValue<double>(
      smallMobile: 6,
      largeMobile: 8,
      tablet: 10,
      smallDesktop: 10,
      desktop: 10,
      ultraWide: 12,
    ).resolve(context);

    final EdgeInsets padding = ResponsiveValue<EdgeInsets>(
      smallMobile: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      largeMobile: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      tablet: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      smallDesktop: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      desktop: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ultraWide: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    ).resolve(context);

    final double iconSize = ResponsiveValue<double>(
      smallMobile: 16,
      largeMobile: 18,
      tablet: 18,
      smallDesktop: 18,
      desktop: 18,
      ultraWide: 20,
    ).resolve(context);

    final double fontSize = ResponsiveValue<double>(
      smallMobile: 13,
      largeMobile: 14,
      tablet: 14,
      smallDesktop: 14,
      desktop: 14,
      ultraWide: 15,
    ).resolve(context);

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: errorColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: errorColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(
            PhosphorIcons.warning,
            color: errorColor,
            size: iconSize,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: AppTypography.bodyMedium.copyWith(
                color: errorColor,
                fontWeight: FontWeight.w500,
                fontSize: fontSize,
              ),
            ),
          ),
        ],
      ),
    );
  }
}