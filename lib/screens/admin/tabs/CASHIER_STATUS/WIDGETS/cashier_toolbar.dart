// lib/screens/admin/tabs/CASHIER_STATUS/WIDGETS/cashier_toolbar.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:provider/provider.dart';
import 'package:retail_pos/screens/admin/tabs/CASHIER_STATUS/WIDGETS/cashier_status_controller.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class CashierToolbar extends StatelessWidget {
  const CashierToolbar({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CashierStatusController>();
    final isSmall = MediaQuery.of(context).size.width < AppDimensions.breakpointMobile;

    // Check if any filter is active (search, status filter, date picker)
    final hasFilters =
        controller.searchQuery.isNotEmpty ||
        controller.statusFilter != 'All' ||
        controller.selectedDate != _today();

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
        vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.3),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // ─── Search Field ──────────────────────────────────────────
          Expanded(
            flex: 2,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                border: Border.all(color: AppColors.border.withValues(alpha: 0.2)),
              ),
              child: TextField(
                decoration: InputDecoration(
                  hintText: isSmall ? 'Search...' : 'Search cashier...',
                  prefixIcon: Icon(
                    PhosphorIcons.magnifyingGlass,
                    size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                    color: AppColors.textSecondary,
                  ),
                  suffixIcon: controller.searchQuery.isNotEmpty
                      ? IconButton(
                          icon: Icon(
                            PhosphorIcons.x,
                            size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                          ),
                          onPressed: () => controller.setSearchQuery(''),
                          splashRadius: 20,
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
                    vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
                  ),
                  hintStyle: AppTypography.bodyMedium.copyWith(
                    fontSize: isSmall ? 12 : 14,
                    color: AppColors.textMuted,
                  ),
                ),
                onChanged: controller.setSearchQuery,
              ),
            ),
          ),
          const SizedBox(width: AppDimensions.md),

          // ─── Status Dropdown ────────────────────────────────────────
          Container(
            padding: EdgeInsets.symmetric(horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
              border: Border.all(color: AppColors.border.withValues(alpha: 0.3)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: controller.statusFilter,
                hint: Row(
                  children: [
                    Icon(PhosphorIcons.funnel, size: isSmall ? 14 : 16, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Text(
                      'Status',
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: isSmall ? 11 : 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                items: const [
                  DropdownMenuItem(value: 'All', child: Text('All')),
                  DropdownMenuItem(value: 'Online', child: Text('Online')),
                  DropdownMenuItem(value: 'Idle', child: Text('Idle')),
                  DropdownMenuItem(value: 'Offline', child: Text('Offline')),
                  DropdownMenuItem(value: 'Disconnected', child: Text('Disconnected')),
                  DropdownMenuItem(value: 'Never logged in', child: Text('Never logged in')),
                ],
                onChanged: (value) => controller.setStatusFilter(value ?? 'All'),
                icon: Icon(PhosphorIcons.caretDown, size: isSmall ? 14 : 16, color: AppColors.textSecondary),
                style: AppTypography.bodyMedium.copyWith(
                  fontSize: isSmall ? 12 : 14,
                  color: AppColors.textPrimary,
                ),
                dropdownColor: AppColors.surface,
                elevation: AppDimensions.elevationLow.toInt(),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
              ),
            ),
          ),
          const SizedBox(width: AppDimensions.md),

          // ─── Date Picker Button ────────────────────────────────────
          OutlinedButton.icon(
            onPressed: () => _pickDate(context, controller),
            icon: Icon(
              PhosphorIcons.calendar,
              size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
              color: controller.selectedDate != _today() ? AppColors.primary : AppColors.textSecondary,
            ),
            label: Text(
              DateFormat('MMM d, yyyy').format(controller.selectedDate),
              style: AppTypography.bodyMedium.copyWith(
                fontSize: isSmall ? 11 : 13,
                color: controller.selectedDate != _today() ? AppColors.primary : AppColors.textSecondary,
              ),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
              side: BorderSide(color: AppColors.border.withValues(alpha: 0.5)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
              ),
              padding: EdgeInsets.symmetric(
                horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
                vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
              ),
              backgroundColor: AppColors.surface,
              elevation: 0,
            ),
          ),

          // ─── Clear Button (only when filters are active) ───────────
          if (hasFilters) const SizedBox(width: AppDimensions.md),
          if (hasFilters)
            TextButton.icon(
              onPressed: () {
                controller.setSearchQuery('');
                controller.setStatusFilter('All');
                controller.setDate(_today());
              },
              icon: Icon(
                PhosphorIcons.x,
                size: isSmall ? 14 : 16,
                color: AppColors.error,
              ),
              label: Text(
                'Clear',
                style: AppTypography.labelMedium.copyWith(
                  fontSize: isSmall ? 11 : 13,
                  color: AppColors.error,
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.error,
                padding: EdgeInsets.symmetric(
                  horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
                  vertical: AppDimensions.xs,
                ),
              ),
            ),
        ],
      ),
    );
  }

  DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> _pickDate(BuildContext context, CashierStatusController controller) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: controller.selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      controller.setDate(picked);
    }
  }
}