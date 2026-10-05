// lib/screens/admin/tabs/stock_movement/widgets/movement_summary.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

// Theme
import '../../../../../../theme/app_colors.dart';
import '../../../../../../theme/app_typography.dart';
import '../../../../../../theme/app_dimensions.dart';

/// A collapsible summary section displaying KPI cards for stock movements.
class MovementSummary extends StatefulWidget {
  final int totalMovements;
  final int additions;
  final int deductions;
  final int netChange;
  final int adjustments;
  final int archives;
  final bool isLoading;

  const MovementSummary({
    super.key,
    required this.totalMovements,
    required this.additions,
    required this.deductions,
    required this.netChange,
    required this.adjustments,
    required this.archives,
    this.isLoading = false,
  });

  @override
  State<MovementSummary> createState() => _MovementSummaryState();
}

class _MovementSummaryState extends State<MovementSummary> {
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ─── Toggle bar ──────────────────────────────────────────────
        GestureDetector(
          onTap: () => setState(() => _isExpanded = !_isExpanded),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: AppDimensions.sm),
            child: Row(
              children: [
                AnimatedRotation(
                  duration: const Duration(milliseconds: 200),
                  turns: _isExpanded ? 0.0 : -0.25,
                  child: Icon(
                    PhosphorIcons.caretDown,
                    size: AppDimensions.iconMedium,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Text(
                  'Movement Summary',
                  style: AppTypography.titleMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${widget.totalMovements} movements',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        // ─── Cards (animated) ─────────────────────────────────────────
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: _isExpanded ? 1.0 : 0.0,
            child: _isExpanded
                ? Padding(
                    padding: const EdgeInsets.only(top: AppDimensions.sm),
                    child: _buildSummaryCards(),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCards() {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < AppDimensions.breakpointTablet;
    final crossAxisCount = isSmall ? 2 : 3;

    final items = [
      _SummaryItem(
        title: 'Total Movements',
        value: '${widget.totalMovements}',
        icon: PhosphorIcons.clockCounterClockwise,
        color: AppColors.primary,
      ),
      _SummaryItem(
        title: 'Additions',
        value: '+${widget.additions}',
        icon: PhosphorIcons.plusCircle,
        color: AppColors.success,
      ),
      _SummaryItem(
        title: 'Deductions',
        value: '-${widget.deductions}',
        icon: PhosphorIcons.minusCircle,
        color: AppColors.error,
      ),
      _SummaryItem(
        title: 'Net Change',
        value: '${widget.netChange >= 0 ? '+' : ''}${widget.netChange}',
        icon: PhosphorIcons.arrowsLeftRight,
        color: widget.netChange >= 0 ? AppColors.success : AppColors.error,
      ),
      _SummaryItem(
        title: 'Adjustments',
        value: '${widget.adjustments}',
        icon: PhosphorIcons.scales,
        color: AppColors.warning,
      ),
      _SummaryItem(
        title: 'Archives',
        value: '${widget.archives}',
        icon: PhosphorIcons.archive,
        color: AppColors.primaryLight,
      ),
    ];

    return Wrap(
      spacing: AppDimensions.md,
      runSpacing: AppDimensions.md,
      children: items.map((item) => _buildSummaryCard(item, isSmall)).toList(),
    );
  }

  // ─── Minimalist Summary Card ──────────────────────────────────
  Widget _buildSummaryCard(_SummaryItem item, bool isSmall) {
    final cardWidth = isSmall ? 140.0 : 180.0;
    return SizedBox(
      width: cardWidth,
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
          side: BorderSide(color: AppColors.border.withValues(alpha: 0.4), width: 0.5),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
            horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(
                item.icon,
                size: isSmall ? AppDimensions.iconSmall : 20,
                color: item.color.withValues(alpha: 0.6),
              ),
              const SizedBox(width: AppDimensions.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.value,
                      style: AppTypography.headingSmall.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: isSmall ? 16 : 20,
                        color: AppColors.textPrimary,
                        height: 1.1,
                      ),
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                    ),
                    Text(
                      item.title,
                      style: AppTypography.caption.copyWith(
                        fontSize: isSmall ? 9 : 11,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.3,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryItem {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _SummaryItem({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });
}