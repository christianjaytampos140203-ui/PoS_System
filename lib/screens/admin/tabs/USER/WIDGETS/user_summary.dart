// lib/admin/users/widgets/summary/users_summary.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class UsersSummary extends StatelessWidget {
  final int total;
  final int admins;
  final int cashiers;
  final int locked;
  final bool isSmall;

  const UsersSummary({
    super.key,
    required this.total,
    required this.admins,
    required this.cashiers,
    required this.locked,
    required this.isSmall,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      _SummaryItem(
        title: 'Total Users',
        value: '$total',
        icon: PhosphorIcons.users,
        color: AppColors.primary,
      ),
      _SummaryItem(
        title: 'Admins',
        value: '$admins',
        icon: PhosphorIcons.userCircle,
        color: AppColors.info,
      ),
      _SummaryItem(
        title: 'Cashiers',
        value: '$cashiers',
        icon: PhosphorIcons.user,
        color: AppColors.success,
      ),
      _SummaryItem(
        title: 'Locked',
        value: '$locked',
        icon: PhosphorIcons.lock,
        color: AppColors.error,
      ),
    ];

    return _ResponsiveSummaryGrid(
      children: items.map((item) => _buildSummaryCard(item)).toList(),
    );
  }

  Widget _buildSummaryCard(_SummaryItem item) {
    final color = item.color;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        side: BorderSide(
          color: AppColors.border.withValues(alpha: 0.4),
          width: 0.5,
        ),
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
              color: color.withValues(alpha: 0.6),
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

class _ResponsiveSummaryGrid extends StatelessWidget {
  final List<Widget> children;

  const _ResponsiveSummaryGrid({required this.children});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    int crossAxisCount = 4;
    if (screenWidth < 700) crossAxisCount = 2;
    if (screenWidth < 450) crossAxisCount = 1;

    return LayoutBuilder(
      builder: (context, constraints) {
        final spacing = AppDimensions.md;
        final width = (constraints.maxWidth - (crossAxisCount - 1) * spacing) / crossAxisCount;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: children.map((child) => SizedBox(width: width, child: child)).toList(),
        );
      },
    );
  }
}