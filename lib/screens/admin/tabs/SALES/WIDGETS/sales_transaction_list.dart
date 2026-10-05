// lib/screens/admin/tabs/SALES/WIDGETS/sales_transaction_list.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/models/sale.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class SalesTransactionsList extends StatelessWidget {
  final List<Map<String, dynamic>> filteredData;
  final bool isLoading;
  final Future<void> Function() onRefresh;
  final void Function(Map<String, dynamic>) onTapSale;
  final bool isSmall;

  const SalesTransactionsList({
    super.key,
    required this.filteredData,
    required this.isLoading,
    required this.onRefresh,
    required this.onTapSale,
    required this.isSmall,
  });

  @override
  Widget build(BuildContext context) {
    if (filteredData.isEmpty && !isLoading) {
      return _buildEmptyState();
    }
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppColors.primary,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: AppDimensions.xs),
        itemCount: filteredData.length,
        itemBuilder: (context, index) {
          final data = filteredData[index];
          final sale = data['sale'] as Sale;
          final cashierName = data['cashier_display_name'] ?? data['cashier_email'] ?? 'Unknown';
          final items = data['items'] as List<Map<String, dynamic>>;
          return _buildSaleCard(
            sale,
            cashierName,
            items.length,
            isSmall,
            onTap: () => onTapSale(data),
          );
        },
      ),
    );
  }

  Widget _buildSaleCard(Sale sale, String cashierName, int itemCount, bool isSmall, {required VoidCallback onTap}) {
    final paymentColor = _getPaymentColor(sale.paymentMethod);
    return Card(
      elevation: AppDimensions.elevationLow,
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.04),
      margin: const EdgeInsets.symmetric(vertical: AppDimensions.xs),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        side: BorderSide(color: AppColors.border.withValues(alpha: 0.3)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        onTap: onTap,
        hoverColor: AppColors.primary.withValues(alpha: 0.04),
        splashColor: AppColors.primary.withValues(alpha: 0.08),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
            border: Border(
              left: BorderSide(color: paymentColor, width: 4),
            ),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.md,
            vertical: AppDimensions.sm,
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: paymentColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _getPaymentIcon(sale.paymentMethod),
                  size: isSmall ? 14 : 18,
                  color: paymentColor,
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#${sale.id.substring(0, 8).toUpperCase()}',
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: isSmall ? 13 : 14,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          DateFormat('MMM dd, HH:mm').format(sale.createdAt.toLocal()),
                          style: AppTypography.caption.copyWith(
                            fontSize: isSmall ? 10 : 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.textMuted,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          cashierName,
                          style: AppTypography.caption.copyWith(
                            fontSize: isSmall ? 10 : 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                ),
                child: Text(
                  '$itemCount items',
                  style: AppTypography.labelSmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.info,
                    fontSize: isSmall ? 9 : 10,
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Text(
                '₱${sale.total.toStringAsFixed(2)}',
                style: AppTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                  fontSize: isSmall ? 14 : 16,
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Icon(
                PhosphorIcons.caretRight,
                size: isSmall ? 14 : 18,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getPaymentColor(String method) {
    switch (method.toLowerCase()) {
      case 'cash':
        return AppColors.success;
      case 'card':
        return AppColors.primary;
      case 'gcash':
        return AppColors.info;
      default:
        return AppColors.secondary;
    }
  }

  IconData _getPaymentIcon(String method) {
    switch (method.toLowerCase()) {
      case 'cash':
        return PhosphorIcons.coin;
      case 'card':
        return PhosphorIcons.creditCard;
      case 'gcash':
        return PhosphorIcons.phone;
      default:
        return PhosphorIcons.circle;
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.borderLight.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
            child: Icon(
              PhosphorIcons.receipt,
              size: 80,
              color: AppColors.textMuted.withValues(alpha: 0.4),
            ),
          ),
          const SizedBox(height: AppDimensions.md),
          Text(
            'No sales match your filters.',
            style: AppTypography.headingMedium.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          Text(
            'Try adjusting your search, date range, or cashier filter.',
            style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}