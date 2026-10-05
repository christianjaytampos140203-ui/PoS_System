// lib/screens/admin/tabs/SALES/WIDGETS/sales_filter_bar.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/models/cashier_status.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class SalesFilterBar extends StatelessWidget {
  final TextEditingController searchController;
  final String? selectedCashierId;
  final List<CashierStatus> cashiers;
  final bool loadingCashiers;
  final DateTime? fromDate;
  final DateTime? toDate;
  final String selectedPreset;
  final ValueChanged<String?> onCashierChanged;
  final Function(String preset, DateTime? from, DateTime? to) onDatePresetChanged;
  final VoidCallback onAdvancedFilters;
  final VoidCallback onClearFilters;
  final bool hasFilters;
  final bool isSmall;

  const SalesFilterBar({
    super.key,
    required this.searchController,
    required this.selectedCashierId,
    required this.cashiers,
    required this.loadingCashiers,
    required this.fromDate,
    required this.toDate,
    required this.selectedPreset,
    required this.onCashierChanged,
    required this.onDatePresetChanged,
    required this.onAdvancedFilters,
    required this.onClearFilters,
    required this.hasFilters,
    required this.isSmall,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(isSmall ? AppDimensions.sm : AppDimensions.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Row 1: Search + Cashier + Buttons
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 700;
              if (isNarrow) {
                return Column(
                  children: [
                    _buildSearchRow(),
                    const SizedBox(height: AppDimensions.xs),
                    Row(
                      children: [
                        Expanded(child: _buildCashierDropdown()),
                        const SizedBox(width: AppDimensions.sm),
                        _buildActionButtons(),
                      ],
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(flex: 2, child: _buildSearchRow()),
                  const SizedBox(width: AppDimensions.md),
                  _buildCashierDropdown(),
                  const SizedBox(width: AppDimensions.md),
                  _buildActionButtons(),
                ],
              );
            },
          ),
          const SizedBox(height: AppDimensions.sm),
          // Row 2: Date presets as chips
          _buildDatePresetChips(context),
        ],
      ),
    );
  }

  Widget _buildSearchRow() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.2)),
      ),
      child: TextField(
        controller: searchController,
        decoration: InputDecoration(
          hintText: isSmall ? 'Search Order ID...' : 'Search by Order ID...',
          prefixIcon: Icon(
            PhosphorIcons.magnifyingGlass,
            size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
            color: AppColors.textSecondary,
          ),
          suffixIcon: searchController.text.isNotEmpty
              ? IconButton(
                  icon: Icon(
                    PhosphorIcons.x,
                    size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                  ),
                  onPressed: () {
                    searchController.clear();
                  },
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
      ),
    );
  }

  Widget _buildCashierDropdown() {
    if (loadingCashiers) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        ),
        child: const Center(
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    final allOption = CashierStatus(
      id: '',
      displayName: 'All Cashiers',
      avatarUrl: null,
      lastActivity: null,
      todaySalesCount: 0,
      todayRevenue: 0,
    );
    final items = [allOption, ...cashiers];

    return Container(
      padding: EdgeInsets.symmetric(horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.3)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedCashierId ?? '',
          items: items.map((cashier) {
            final isActive = cashier.isActive;
            final label = cashier.id.isEmpty ? 'All Cashiers' : cashier.displayName;
            return DropdownMenuItem<String>(
              value: cashier.id,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (cashier.id.isNotEmpty)
                    Container(
                      width: 6,
                      height: 6,
                      margin: const EdgeInsets.only(right: 6),
                      decoration: BoxDecoration(
                        color: isActive ? AppColors.success : AppColors.border,
                        shape: BoxShape.circle,
                      ),
                    ),
                  Text(
                    label,
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: isSmall ? 12 : 13,
                      color: AppColors.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (cashier.id.isNotEmpty)
                    Text(
                      isActive ? ' ●' : ' ○',
                      style: AppTypography.bodySmall.copyWith(
                        color: isActive ? AppColors.success : AppColors.textMuted,
                      ),
                    ),
                ],
              ),
            );
          }).toList(),
          onChanged: (value) {
            onCashierChanged(value!.isEmpty ? null : value);
          },
          icon: Icon(PhosphorIcons.caretDown, size: isSmall ? 14 : 16, color: AppColors.textSecondary),
          style: AppTypography.bodyMedium.copyWith(
            fontSize: isSmall ? 12 : 13,
            color: AppColors.textPrimary,
          ),
          dropdownColor: AppColors.surface,
          elevation: AppDimensions.elevationLow.toInt(),
          borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Advanced Filters (icon + text)
        TextButton.icon(
          onPressed: onAdvancedFilters,
          icon: Icon(
            PhosphorIcons.funnel,
            size: isSmall ? 16 : 18,
            color: AppColors.textSecondary,
          ),
          label: Text(
            'Advanced',
            style: AppTypography.labelMedium.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
        const SizedBox(width: AppDimensions.xs),
        // Clear Filters
        if (hasFilters)
          TextButton.icon(
            onPressed: onClearFilters,
            icon: Icon(
              PhosphorIcons.xCircle,
              size: isSmall ? 16 : 18,
              color: AppColors.textMuted,
            ),
            label: Text(
              'Clear',
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          )
        else
          const SizedBox(width: 8), // placeholder
      ],
    );
  }

  Widget _buildDatePresetChips(BuildContext context) {
    final presets = [
      'Today',
      'Yesterday',
      'This Week',
      'Last Week',
      'This Month',
      'Last Month',
      'This Year',
      'Custom',
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: presets.map((preset) {
          final isSelected = selectedPreset == preset;
          return Padding(
            padding: const EdgeInsets.only(right: AppDimensions.xs),
            child: ChoiceChip(
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isSelected)
                    Icon(
                      PhosphorIcons.check,
                      size: isSmall ? 12 : 14,
                      color: Colors.white,
                    ),
                  const SizedBox(width: 4),
                  Text(
                    preset,
                    style: AppTypography.labelMedium.copyWith(
                      fontSize: isSmall ? 10 : 12,
                      color: isSelected ? Colors.white : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              selected: isSelected,
              onSelected: (_) {
                if (preset == 'Custom') {
                  _selectCustomDateRange(context);
                  return;
                }
                final range = _getDateRangeForPreset(preset);
                onDatePresetChanged(preset, range.$1, range.$2);
              },
              selectedColor: AppColors.primary,
              backgroundColor: AppColors.surfaceVariant,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                side: BorderSide(
                  color: isSelected ? AppColors.primary : AppColors.border,
                  width: 1,
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─── Date range helpers ────────────────────────────────────────────

  (DateTime?, DateTime?) _getDateRangeForPreset(String preset) {
    final now = DateTime.now();
    switch (preset) {
      case 'Today':
        final today = DateTime(now.year, now.month, now.day);
        return (today, today);
      case 'Yesterday':
        final yesterday = now.subtract(const Duration(days: 1));
        final day = DateTime(yesterday.year, yesterday.month, yesterday.day);
        return (day, day);
      case 'This Week':
        final start = now.subtract(Duration(days: now.weekday - 1));
        final startDay = DateTime(start.year, start.month, start.day);
        return (startDay, now);
      case 'Last Week':
        final start = now.subtract(Duration(days: now.weekday - 1 + 7));
        final end = now.subtract(Duration(days: now.weekday));
        return (start, end);
      case 'This Month':
        final start = DateTime(now.year, now.month, 1);
        return (start, now);
      case 'Last Month':
        final lastMonth = now.month == 1
            ? DateTime(now.year - 1, 12, 1)
            : DateTime(now.year, now.month - 1, 1);
        final end = DateTime(now.year, now.month, 1).subtract(const Duration(days: 1));
        return (lastMonth, end);
      case 'This Year':
        final start = DateTime(now.year, 1, 1);
        return (start, now);
      default:
        return (null, null);
    }
  }

  Future<void> _selectCustomDateRange(BuildContext context) async {
    final from = await showDatePicker(
      context: context,
      initialDate: fromDate ?? DateTime.now().subtract(const Duration(days: 30)),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (from != null) {
      final to = await showDatePicker(
        context: context,
        initialDate: toDate ?? from,
        firstDate: from,
        lastDate: DateTime.now(),
      );
      if (to != null) {
        onDatePresetChanged('Custom', from, to);
      }
    }
  }
}