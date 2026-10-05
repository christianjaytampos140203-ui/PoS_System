// lib/admin/users/widgets/table/users_bulk_actions.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class UsersBulkActions extends StatelessWidget {
  final int selectedCount;
  final VoidCallback onDeselectAll;
  final ValueChanged<String> onChangeRole;
  final VoidCallback onDelete;

  const UsersBulkActions({
    super.key,
    required this.selectedCount,
    required this.onDeselectAll,
    required this.onChangeRole,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.md,
        vertical: AppDimensions.sm,
      ),
      margin: const EdgeInsets.only(bottom: AppDimensions.sm),
      decoration: BoxDecoration(
        color: AppColors.primary.withAlpha(8),
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(color: AppColors.primary.withAlpha(30)),
      ),
      child: Wrap(
        alignment: WrapAlignment.start,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppDimensions.md,
        runSpacing: AppDimensions.xs,
        children: [
          Text(
            '$selectedCount selected',
            style: AppTypography.bodyMedium.copyWith(fontWeight: FontWeight.w600),
          ),
          const VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
          DropdownButton<String>(
            hint: const Text('Change Role'),
            items: const [
              DropdownMenuItem(value: 'admin', child: Text('Admin')),
              DropdownMenuItem(value: 'cashier', child: Text('Cashier')),
            ],
            onChanged: (value) {
              if (value != null) onChangeRole(value);
            },
            underline: const SizedBox.shrink(),
            icon: Icon(PhosphorIcons.caretDown, size: 16),
            style: AppTypography.bodyMedium,
          ),
          const VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
          TextButton.icon(
            onPressed: onDelete,
            icon: Icon(PhosphorIcons.trash, size: 16, color: AppColors.error),
            label: Text(
              'Delete',
              style: AppTypography.bodyMedium.copyWith(color: AppColors.error),
            ),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.error,
            ),
          ),
          const Spacer(),
          TextButton(
            onPressed: onDeselectAll,
            child: const Text('Deselect all'),
          ),
        ],
      ),
    );
  }
}