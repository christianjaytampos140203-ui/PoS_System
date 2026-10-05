// lib/screens/auth/components/password_strength_indicator.dart
import 'package:flutter/material.dart';
import 'package:retail_pos/screens/responsive/responsive_widgets.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';

enum PasswordStrength { none, weak, medium, strong }

class PasswordStrengthIndicator extends StatelessWidget {
  final PasswordStrength strength;

  const PasswordStrengthIndicator({super.key, required this.strength});

  @override
  Widget build(BuildContext context) {
    final colors = {
      PasswordStrength.weak: AppColors.error,
      PasswordStrength.medium: AppColors.warning,
      PasswordStrength.strong: AppColors.success,
    };
    final labels = {
      PasswordStrength.weak: 'Weak',
      PasswordStrength.medium: 'Medium',
      PasswordStrength.strong: 'Strong',
    };

    final color = colors[strength] ?? AppColors.border;
    final label = labels[strength] ?? '';

    double widthPercent;
    switch (strength) {
      case PasswordStrength.weak:
        widthPercent = 33.3;
        break;
      case PasswordStrength.medium:
        widthPercent = 66.6;
        break;
      case PasswordStrength.strong:
        widthPercent = 100;
        break;
      default:
        widthPercent = 0;
    }

    final double barHeight = ResponsiveValue<double>(
      smallMobile: 3,
      largeMobile: 4,
      tablet: 4,
      smallDesktop: 4,
      desktop: 4,
      ultraWide: 5,
    ).resolve(context);

    final double labelFontSize = ResponsiveValue<double>(
      smallMobile: 10,
      largeMobile: 11,
      tablet: 12,
      smallDesktop: 12,
      desktop: 12,
      ultraWide: 13,
    ).resolve(context);

    return Row(
      children: [
        Expanded(
          child: Container(
            height: barHeight,
            decoration: BoxDecoration(
              color: AppColors.borderLight,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Container(
              width: widthPercent / 100,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            fontWeight: FontWeight.w600,
            color: color,
            fontSize: labelFontSize,
          ),
        ),
      ],
    );
  }
}