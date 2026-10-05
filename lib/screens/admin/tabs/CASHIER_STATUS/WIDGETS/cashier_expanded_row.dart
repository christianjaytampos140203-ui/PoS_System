// lib/screens/admin/tabs/CASHIER_STATUS/WIDGETS/cashier_expanded_row.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:retail_pos/models/cashier_session_status.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class CashierExpandedRow extends StatelessWidget {
  final CashierSessionStatus status;

  const CashierExpandedRow({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Session Details',
          style: AppTypography.titleMedium.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: AppDimensions.xs),
        Wrap(
          spacing: AppDimensions.md,
          runSpacing: AppDimensions.xs,
          children: [
            _infoChip('Session Start', _formatDate(status.sessionStart)),
            _infoChip('Session End', status.sessionEnd != null ? _formatDate(status.sessionEnd) : 'Active'),
            _infoChip('Duration', status.sessionDurationFormatted),
            _infoChip('Last Login', status.formattedLastLogin),
            // ─── Show full date/time for Last Activity ──────────
            _infoChip('Last Activity', status.formattedLastActivityFull),
          ],
        ),
        const Divider(height: AppDimensions.md),
        Text(
          'Performance',
          style: AppTypography.titleMedium.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: AppDimensions.xs),
        Wrap(
          spacing: AppDimensions.md,
          runSpacing: AppDimensions.xs,
          children: [
            _infoChip('Today\'s Sales', '${status.todaySalesCount}'),
            _infoChip('Today\'s Revenue', '₱${status.todayRevenue.toStringAsFixed(2)}'),
            _infoChip('Average Basket', status.averageBasket),
          ],
        ),
      ],
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'N/A';
    return DateFormat('MMM d, yyyy • h:mm a').format(date);
  }

  Widget _infoChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: AppTypography.labelSmall.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: AppTypography.labelSmall.copyWith(
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}