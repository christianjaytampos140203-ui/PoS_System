// lib/screens/auth/components/password_strength_indicator.dart
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimensions.dart';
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

    // Calculate width percentage based on strength.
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

    return Row(
      children: [
        Expanded(
          child: Container(
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.borderLight,
              borderRadius: BorderRadius.circular(AppDimensions.radiusXSmall),
            ),
            child: Container(
              width: widthPercent / 100,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(AppDimensions.radiusXSmall),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppDimensions.sm),
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}