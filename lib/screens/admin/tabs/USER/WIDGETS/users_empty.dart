// lib/admin/users/widgets/states/users_empty.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class UsersEmpty extends StatelessWidget {
  final bool hasFilters;
  final VoidCallback onClearFilters;

  const UsersEmpty({
    super.key,
    required this.hasFilters,
    required this.onClearFilters,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(AppDimensions.lg),
            decoration: BoxDecoration(
              color: AppColors.borderLight.withAlpha(130),
              shape: BoxShape.circle,
            ),
            child: Icon(
              PhosphorIcons.users,
              size: 80,
              color: AppColors.textMuted.withAlpha(100),
            ),
          ),
          const SizedBox(height: AppDimensions.md),
          Text(
            hasFilters ? 'No users match your filters.' : 'No users found.',
            style: AppTypography.headingMedium.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          if (hasFilters)
            TextButton.icon(
              onPressed: onClearFilters,
              icon: Icon(PhosphorIcons.x, size: 16, color: AppColors.primary),
              label: Text(
                'Clear Filters',
                style: AppTypography.labelMedium.copyWith(
                  color: AppColors.primary,
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
              ),
            ),
        ],
      ),
    );
  }
}