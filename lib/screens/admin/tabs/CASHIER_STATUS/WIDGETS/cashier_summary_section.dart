// lib/screens/admin/tabs/CASHIER_STATUS/WIDGETS/cashier_summary_section.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:provider/provider.dart';
import 'package:retail_pos/screens/admin/tabs/CASHIER_STATUS/WIDGETS/cashier_status_controller.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class CashierSummarySection extends StatelessWidget {
  const CashierSummarySection({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CashierStatusController>();
    final isSmall = MediaQuery.of(context).size.width < AppDimensions.breakpointMobile;

    final items = [
      _SummaryItem(
        title: 'Online',
        value: '${controller.onlineCashiers}',
        icon: PhosphorIcons.circleFill,
        color: AppColors.success,
      ),
      _SummaryItem(
        title: 'Idle',
        value: '${controller.idleCashiers}',
        icon: PhosphorIcons.pause,
        color: AppColors.warning,
      ),
      _SummaryItem(
        title: 'Offline',
        value: '${controller.offlineCashiers}',
        icon: PhosphorIcons.power,
        color: AppColors.textMuted,
      ),
      _SummaryItem(
        title: 'Working Hours',
        value: _formatDuration(controller.totalWorkingHours),
        icon: PhosphorIcons.clock,
        color: AppColors.info,
      ),
      _SummaryItem(
        title: 'Revenue',
        value: '₱${controller.totalRevenue.toStringAsFixed(2)}',
        icon: PhosphorIcons.coin,
        color: AppColors.primary,
      ),
    ];

    // Use the same card width as other tabs (140 small, 180 larger)
    final cardWidth = isSmall ? 140.0 : 180.0;

    return Wrap(
      spacing: AppDimensions.md,
      runSpacing: AppDimensions.md,
      children: items.map((item) => _buildSummaryCard(item, cardWidth, isSmall)).toList(),
    );
  }

  Widget _buildSummaryCard(_SummaryItem item, double width, bool isSmall) {
    return SizedBox(
      width: width,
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

  String _formatDuration(Duration d) {
    if (d.inDays > 0) return '${d.inDays}d ${d.inHours % 24}h';
    if (d.inHours > 0) return '${d.inHours}h ${d.inMinutes % 60}m';
    if (d.inMinutes > 0) return '${d.inMinutes}m';
    return '<1m';
  }
}

class _SummaryItem {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  _SummaryItem({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });
}