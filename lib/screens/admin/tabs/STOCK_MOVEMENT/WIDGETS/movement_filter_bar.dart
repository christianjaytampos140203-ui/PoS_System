// lib/screens/admin/tabs/STOCK_MOVEMENT/widgets/movement_filter_bar.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:intl/intl.dart';

// Theme
import '../../../../../../theme/app_colors.dart';
import '../../../../../../theme/app_typography.dart';
import '../../../../../../theme/app_dimensions.dart';

/// Represents the current state of all filters.
class MovementFilterState {
  final String searchQuery;
  final String? movementType;
  final String? movementCategory; // 'inventory', 'system', null = all
  final String datePreset; // 'today', 'yesterday', 'last7', 'last30', 'custom'
  final DateTime? startDate;
  final DateTime? endDate;
  final String? quantitySign; // 'positive', 'negative', null = all

  const MovementFilterState({
    this.searchQuery = '',
    this.movementType,
    this.movementCategory,
    this.datePreset = 'all',
    this.startDate,
    this.endDate,
    this.quantitySign,
  });

  MovementFilterState copyWith({
    String? searchQuery,
    String? movementType,
    String? movementCategory,
    String? datePreset,
    DateTime? startDate,
    DateTime? endDate,
    String? quantitySign,
  }) {
    return MovementFilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      movementType: movementType ?? this.movementType,
      movementCategory: movementCategory ?? this.movementCategory,
      datePreset: datePreset ?? this.datePreset,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      quantitySign: quantitySign ?? this.quantitySign,
    );
  }

  bool get isDefault =>
      searchQuery.isEmpty &&
      movementType == null &&
      movementCategory == null &&
      datePreset == 'all' &&
      startDate == null &&
      endDate == null &&
      quantitySign == null;
}

class MovementFilterBar extends StatefulWidget {
  final MovementFilterState initialFilter;
  final ValueChanged<MovementFilterState> onFilterChanged;
  final VoidCallback? onClear;

  const MovementFilterBar({
    super.key,
    this.initialFilter = const MovementFilterState(),
    required this.onFilterChanged,
    this.onClear,
  });

  @override
  State<MovementFilterBar> createState() => _MovementFilterBarState();
}

class _MovementFilterBarState extends State<MovementFilterBar> {
  late MovementFilterState _filterState;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  // Movement types – removed 'restock' and 'return'
  static const List<String> _movementTypes = [
    'created',
    'sale',
    'adjustment',
    'archive',
    'unarchive',
  ];

  @override
  void initState() {
    super.initState();
    _filterState = widget.initialFilter;
    _searchController.text = _filterState.searchQuery;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _updateFilter([MovementFilterState? newState]) {
    final updated = newState ?? _filterState;
    _filterState = updated;
    widget.onFilterChanged(updated);
    setState(() {});
  }

  void _clearFilters() {
    final cleared = const MovementFilterState();
    _filterState = cleared;
    _searchController.clear();
    widget.onClear?.call();
    widget.onFilterChanged(cleared);
    setState(() {});
  }

  // ─── Custom date range using two separate pickers (exactly like Sales) ──
  Future<void> _selectCustomDateRange() async {
    final from = await showDatePicker(
      context: context,
      initialDate: _filterState.startDate ?? DateTime.now().subtract(const Duration(days: 30)),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (from == null) return;

    final to = await showDatePicker(
      context: context,
      initialDate: _filterState.endDate ?? from,
      firstDate: from,
      lastDate: DateTime.now(),
    );
    if (to == null) return;

    _updateFilter(_filterState.copyWith(
      datePreset: 'custom',
      startDate: from,
      endDate: to,
    ));
  }

  // ─── Date range helpers for presets ────────────────────────────
  (DateTime?, DateTime?) _getDateRangeForPreset(String preset) {
    final now = DateTime.now();
    switch (preset) {
      case 'today':
        final today = DateTime(now.year, now.month, now.day);
        return (today, today);
      case 'yesterday':
        final yesterday = now.subtract(const Duration(days: 1));
        final day = DateTime(yesterday.year, yesterday.month, yesterday.day);
        return (day, day);
      case 'thisWeek':
        final start = now.subtract(Duration(days: now.weekday - 1));
        final startDay = DateTime(start.year, start.month, start.day);
        return (startDay, now);
      case 'lastWeek':
        final start = now.subtract(Duration(days: now.weekday - 1 + 7));
        final end = now.subtract(Duration(days: now.weekday));
        return (start, end);
      case 'thisMonth':
        final start = DateTime(now.year, now.month, 1);
        return (start, now);
      case 'lastMonth':
        final lastMonth = now.month == 1
            ? DateTime(now.year - 1, 12, 1)
            : DateTime(now.year, now.month - 1, 1);
        final end = DateTime(now.year, now.month, 1).subtract(const Duration(days: 1));
        return (lastMonth, end);
      case 'thisYear':
        final start = DateTime(now.year, 1, 1);
        return (start, now);
      default:
        return (null, null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < 700;
    final isNarrow = screenWidth < 900;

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ─── Row 1: Search + Type + Sign (with Clear button) ──────
          if (isNarrow)
            Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                        ),
                        child: _buildSearchField(isSmall),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.md),
                    _buildClearButton(isSmall),
                  ],
                ),
                const SizedBox(height: AppDimensions.sm),
                Row(
                  children: [
                    Expanded(child: _buildTypeDropdown(isSmall)),
                    const SizedBox(width: AppDimensions.md),
                    Expanded(child: _buildQuantitySignDropdown(isSmall)),
                  ],
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                    ),
                    child: _buildSearchField(isSmall),
                  ),
                ),
                const SizedBox(width: AppDimensions.md),
                _buildTypeDropdown(isSmall),
                const SizedBox(width: AppDimensions.md),
                _buildQuantitySignDropdown(isSmall),
                const SizedBox(width: AppDimensions.md),
                _buildClearButton(isSmall),
              ],
            ),
          const SizedBox(height: AppDimensions.md),

          // ─── Row 2: Date Preset Chips (centered) ──────────────────
          _buildDatePresetChips(isSmall),
        ],
      ),
    );
  }

  // ─── Search Field ──────────────────────────────────────────────────
  Widget _buildSearchField(bool isSmall) {
    return TextField(
      controller: _searchController,
      focusNode: _searchFocusNode,
      decoration: InputDecoration(
        hintText: isSmall ? 'Search...' : 'Search by product, type, user...',
        prefixIcon: Icon(
          PhosphorIcons.magnifyingGlass,
          size: AppDimensions.iconSmall,
          color: AppColors.textSecondary,
        ),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: Icon(PhosphorIcons.x, size: AppDimensions.iconSmall, color: AppColors.textMuted),
                onPressed: () {
                  _searchController.clear();
                  _updateFilter(_filterState.copyWith(searchQuery: ''));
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
      onChanged: (value) {
        _updateFilter(_filterState.copyWith(searchQuery: value.trim()));
      },
    );
  }

  // ─── Movement Type Dropdown ───────────────────────────────────────
  Widget _buildTypeDropdown(bool isSmall) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.3)),
      ),
      child: DropdownButton<String>(
        value: _filterState.movementType,
        hint: Row(
          children: [
            Icon(PhosphorIcons.list, size: isSmall ? 14 : 16, color: AppColors.textSecondary),
            const SizedBox(width: 4),
            Text(
              'Type',
              style: AppTypography.bodySmall.copyWith(
                fontSize: isSmall ? 11 : 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        items: [
          const DropdownMenuItem(value: null, child: Text('All Types')),
          ..._movementTypes.map((t) => DropdownMenuItem(
                value: t,
                child: Text(t.toUpperCase()),
              )),
        ],
        onChanged: (value) {
          _updateFilter(_filterState.copyWith(movementType: value));
        },
        underline: Container(),
        icon: Icon(PhosphorIcons.caretDown, size: isSmall ? 14 : 16, color: AppColors.textSecondary),
        style: AppTypography.bodyMedium.copyWith(
          fontSize: isSmall ? 12 : 14,
          color: AppColors.textPrimary,
        ),
        dropdownColor: AppColors.surface,
        elevation: AppDimensions.elevationLow.toInt(),
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
      ),
    );
  }

  // ─── Quantity Sign Dropdown ──────────────────────────────────────
  Widget _buildQuantitySignDropdown(bool isSmall) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.3)),
      ),
      child: DropdownButton<String>(
        value: _filterState.quantitySign,
        hint: Row(
          children: [
            Icon(PhosphorIcons.arrowsLeftRight, size: isSmall ? 14 : 16, color: AppColors.textSecondary),
            const SizedBox(width: 4),
            Text(
              'Sign',
              style: AppTypography.bodySmall.copyWith(
                fontSize: isSmall ? 11 : 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        items: const [
          DropdownMenuItem(value: null, child: Text('All')),
          DropdownMenuItem(value: 'positive', child: Text('Positive (+)')),
          DropdownMenuItem(value: 'negative', child: Text('Negative (−)')),
        ],
        onChanged: (value) {
          _updateFilter(_filterState.copyWith(quantitySign: value));
        },
        underline: Container(),
        icon: Icon(PhosphorIcons.caretDown, size: isSmall ? 14 : 16, color: AppColors.textSecondary),
        style: AppTypography.bodyMedium.copyWith(
          fontSize: isSmall ? 12 : 14,
          color: AppColors.textPrimary,
        ),
        dropdownColor: AppColors.surface,
        elevation: AppDimensions.elevationLow.toInt(),
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
      ),
    );
  }

  // ─── Clear Button ─────────────────────────────────────────────────
  Widget _buildClearButton(bool isSmall) {
    final hasFilters = !_filterState.isDefault;
    return TextButton.icon(
      onPressed: hasFilters ? _clearFilters : null,
      icon: Icon(PhosphorIcons.x, size: isSmall ? 14 : 16, color: hasFilters ? AppColors.error : AppColors.textMuted),
      label: Text(
        'Clear',
        style: AppTypography.labelMedium.copyWith(
          fontSize: isSmall ? 11 : 13,
          color: hasFilters ? AppColors.error : AppColors.textMuted,
        ),
      ),
      style: TextButton.styleFrom(
        foregroundColor: hasFilters ? AppColors.error : AppColors.textMuted,
        padding: EdgeInsets.symmetric(
          horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
          vertical: AppDimensions.xs,
        ),
      ),
    );
  }

  // ─── Date Preset Chips – now properly centered ──────────────────
  Widget _buildDatePresetChips(bool isSmall) {
    final presets = [
      'today',
      'yesterday',
      'thisWeek',
      'lastWeek',
      'thisMonth',
      'lastMonth',
      'thisYear',
      'custom',
    ];
    final labels = {
      'today': 'Today',
      'yesterday': 'Yesterday',
      'thisWeek': 'This Week',
      'lastWeek': 'Last Week',
      'thisMonth': 'This Month',
      'lastMonth': 'Last Month',
      'thisYear': 'This Year',
      'custom': 'Custom',
    };

    // Center the row and allow scrolling when overflow
    return Center(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: presets.map((preset) {
            final isSelected = _filterState.datePreset == preset;
            return Padding(
              padding: const EdgeInsets.only(right: AppDimensions.xs),
              child: ChoiceChip(
                label: Text(
                  labels[preset]!,
                  style: AppTypography.labelMedium.copyWith(
                    fontSize: isSmall ? 10 : 12,
                    color: isSelected ? Colors.white : AppColors.textSecondary,
                  ),
                ),
                selected: isSelected,
                onSelected: (_) {
                  if (preset == 'custom') {
                    _selectCustomDateRange();
                    return;
                  }
                  final range = _getDateRangeForPreset(preset);
                  _updateFilter(_filterState.copyWith(
                    datePreset: preset,
                    startDate: range.$1,
                    endDate: range.$2,
                  ));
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
      ),
    );
  }
}