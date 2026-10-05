// lib/admin/users/widgets/header/users_header.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class UsersHeader extends StatelessWidget {
  final bool isSmall;
  final VoidCallback onRefresh;
  final VoidCallback onAddUser;
  final VoidCallback onLogoutAll;
  final Function(String, bool) onToggleColumn;
  final Set<String> visibleColumns;

  const UsersHeader({
    super.key,
    required this.isSmall,
    required this.onRefresh,
    required this.onAddUser,
    required this.onLogoutAll,
    required this.onToggleColumn,
    required this.visibleColumns,
  });

  @override
  Widget build(BuildContext context) {
    final columnOptions = {
      'avatar': 'Avatar',
      'displayName': 'Name',
      'email': 'Email',
      'role': 'Role',
      'phone': 'Phone',
      'lastLogin': 'Last Login',
      'createdAt': 'Created',
      'failedAttempts': 'Failed',
      'actions': 'Actions',
    };

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Title section
        Row(

        ),
        // Actions
        Row(
          children: [
            // Column visibility dropdown
            PopupMenuButton<String>(
              icon: Icon(
                PhosphorIcons.eye,
                size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                color: AppColors.textSecondary,
              ),
              tooltip: 'Toggle columns',
              onSelected: (value) {
                // Toggle visibility
                onToggleColumn(value, !visibleColumns.contains(value));
              },
              itemBuilder: (context) {
                return columnOptions.entries.map((entry) {
                  final isVisible = visibleColumns.contains(entry.key);
                  return PopupMenuItem<String>(
                    value: entry.key,
                    child: Row(
                      children: [
                        Icon(
                          isVisible ? PhosphorIcons.eye : PhosphorIcons.eyeSlash,
                          size: 16,
                          color: isVisible ? AppColors.primary : AppColors.textMuted,
                        ),
                        const SizedBox(width: 8),
                        Text(entry.value),
                      ],
                    ),
                  );
                }).toList();
              },
              elevation: AppDimensions.elevationMedium,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
              ),
            ),
            const SizedBox(width: AppDimensions.xs),
            IconButton(
              icon: Icon(
                PhosphorIcons.arrowsClockwise,
                size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                color: AppColors.textSecondary,
              ),
              onPressed: onRefresh,
              tooltip: 'Refresh',
            ),
            const SizedBox(width: AppDimensions.xs),
            IconButton(
              icon: Icon(
                PhosphorIcons.signOut,
                size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                color: AppColors.error,
              ),
              onPressed: onLogoutAll,
              tooltip: 'Logout from all devices',
            ),
            const SizedBox(width: AppDimensions.xs),
            ElevatedButton.icon(
              onPressed: onAddUser,
              icon: Icon(PhosphorIcons.userPlus, size: isSmall ? 16 : AppDimensions.iconMedium),
              label: Text(isSmall ? 'Add' : 'Add User'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: AppDimensions.elevationLow,
                padding: EdgeInsets.symmetric(
                  horizontal: isSmall ? AppDimensions.md : AppDimensions.lg,
                  vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                ),
                textStyle: AppTypography.buttonText.copyWith(
                  fontSize: isSmall ? 12 : 14,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}