// lib/admin/users/widgets/filters/users_filter_bar.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class UsersFilterBar extends StatelessWidget {
  final TextEditingController searchController;
  final String roleFilter;
  final String statusFilter;
  final ValueChanged<String> onRoleChanged;
  final ValueChanged<String> onStatusChanged;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearFilters;
  final bool hasActiveFilters;
  final bool isSmall;

  const UsersFilterBar({
    super.key,
    required this.searchController,
    required this.roleFilter,
    required this.statusFilter,
    required this.onRoleChanged,
    required this.onStatusChanged,
    required this.onSearchChanged,
    required this.onClearFilters,
    required this.hasActiveFilters,
    required this.isSmall,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
        vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(color: AppColors.border.withAlpha(60)),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow.withAlpha(5),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 700;
          if (isNarrow) {
            return Column(
              children: [
                _buildSearchField(),
                const SizedBox(height: AppDimensions.xs),
                Row(
                  children: [
                    Expanded(child: _buildRoleDropdown()),
                    const SizedBox(width: AppDimensions.sm),
                    Expanded(child: _buildStatusDropdown()),
                  ],
                ),
                if (hasActiveFilters) ...[
                  const SizedBox(height: AppDimensions.xs),
                  _buildFilterChips(),
                ],
              ],
            );
          }
          return Column(
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: _buildSearchField(),
                  ),
                  const SizedBox(width: AppDimensions.md),
                  _buildRoleDropdown(),
                  const SizedBox(width: AppDimensions.md),
                  _buildStatusDropdown(),
                  const Spacer(),
                  if (hasActiveFilters)
                    TextButton.icon(
                      onPressed: onClearFilters,
                      icon: const Icon(PhosphorIcons.x, size: 16),
                      label: const Text('Clear all'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        padding: EdgeInsets.zero,
                      ),
                    ),
                ],
              ),
              if (hasActiveFilters) ...[
                const SizedBox(height: AppDimensions.xs),
                _buildFilterChips(),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildSearchField() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
      ),
      child: TextField(
        controller: searchController,
        decoration: InputDecoration(
          hintText: 'Search by name or email...',
          prefixIcon: Icon(
            PhosphorIcons.magnifyingGlass,
            color: AppColors.textSecondary,
            size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
          ),
          suffixIcon: searchController.text.isNotEmpty
              ? IconButton(
                  icon: Icon(PhosphorIcons.x, size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium, color: AppColors.textMuted),
                  onPressed: () {
                    searchController.clear();
                    onSearchChanged('');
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
        onChanged: onSearchChanged,
      ),
    );
  }

  Widget _buildRoleDropdown() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(color: AppColors.border.withAlpha(60)),
      ),
      child: DropdownButton<String>(
        value: roleFilter,
        items: ['All', 'admin', 'cashier'].map((role) {
          return DropdownMenuItem(
            value: role,
            child: Text(
              role == 'All' ? 'All Roles' : role.toUpperCase(),
              style: AppTypography.bodyMedium.copyWith(
                fontSize: isSmall ? 12 : 14,
                color: AppColors.textPrimary,
              ),
            ),
          );
        }).toList(),
        onChanged: (value) => onRoleChanged(value!),
        underline: const SizedBox.shrink(),
        icon: Icon(PhosphorIcons.caretDown, size: isSmall ? 14 : 16, color: AppColors.textSecondary),
        dropdownColor: AppColors.surface,
        elevation: AppDimensions.elevationLow.toInt(),
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
      ),
    );
  }

  Widget _buildStatusDropdown() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(color: AppColors.border.withAlpha(60)),
      ),
      child: DropdownButton<String>(
        value: statusFilter,
        items: ['All', 'Active', 'Locked'].map((status) {
          return DropdownMenuItem(
            value: status,
            child: Text(
              status,
              style: AppTypography.bodyMedium.copyWith(
                fontSize: isSmall ? 12 : 14,
                color: AppColors.textPrimary,
              ),
            ),
          );
        }).toList(),
        onChanged: (value) => onStatusChanged(value!),
        underline: const SizedBox.shrink(),
        icon: Icon(PhosphorIcons.caretDown, size: isSmall ? 14 : 16, color: AppColors.textSecondary),
        dropdownColor: AppColors.surface,
        elevation: AppDimensions.elevationLow.toInt(),
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
      ),
    );
  }

  Widget _buildFilterChips() {
    final List<Widget> chips = [];
    if (roleFilter != 'All') {
      chips.add(_buildChip('Role: ${roleFilter.toUpperCase()}', () {
        onRoleChanged('All');
        onSearchChanged(searchController.text);
      }));
    }
    if (statusFilter != 'All') {
      chips.add(_buildChip('Status: $statusFilter', () {
        onStatusChanged('All');
        onSearchChanged(searchController.text);
      }));
    }
    if (searchController.text.isNotEmpty) {
      chips.add(_buildChip('Search: "${searchController.text}"', () {
        searchController.clear();
        onSearchChanged('');
      }));
    }
    if (chips.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: AppDimensions.xs,
      runSpacing: AppDimensions.xs,
      children: chips,
    );
  }

  Widget _buildChip(String label, VoidCallback onDeleted) {
    return Chip(
      label: Text(label, style: AppTypography.labelMedium),
      onDeleted: onDeleted,
      deleteIcon: Icon(PhosphorIcons.x, size: 14),
      backgroundColor: AppColors.surfaceVariant,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
        side: BorderSide(color: AppColors.border.withAlpha(60)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4),
    );
  }
}