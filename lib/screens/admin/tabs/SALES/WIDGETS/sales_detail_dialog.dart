// lib/screens/admin/tabs/SALES/WIDGETS/sales_detail_dialog.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/models/sale.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class SalesDetailDialog extends StatelessWidget {
  final Map<String, dynamic> data;

  const SalesDetailDialog({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final sale = data['sale'] as Sale;
    final cashierName = data['cashier_display_name'] ?? data['cashier_email'] ?? 'Unknown';
    final items = data['items'] as List<Map<String, dynamic>>;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
      ),
      elevation: AppDimensions.elevationHigh,
      child: Container(
        width: 600,
        constraints: const BoxConstraints(maxHeight: 700),
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                      ),
                      child: Icon(
                        PhosphorIcons.receipt,
                        color: AppColors.primary,
                        size: AppDimensions.iconMedium,
                      ),
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    Text(
                      'Order #${sale.id.substring(0, 8).toUpperCase()}',
                      style: AppTypography.headingMedium.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: Icon(PhosphorIcons.x, size: AppDimensions.iconMedium, color: AppColors.textSecondary),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.md),

            // Info chips
            Wrap(
              spacing: AppDimensions.sm,
              runSpacing: AppDimensions.xs,
              children: [
                _buildInfoChip('Date', DateFormat('MMM dd, yyyy HH:mm').format(sale.createdAt.toLocal())),
                _buildInfoChip('Cashier', cashierName),
                _buildInfoChip('Payment', sale.paymentMethod.toUpperCase()),
                _buildInfoChip('Total', '₱${sale.total.toStringAsFixed(2)}'),
                _buildInfoChip('Paid', '₱${(sale.paidAmount ?? 0).toStringAsFixed(2)}'),
                _buildInfoChip('Change', '₱${(sale.changeAmount ?? 0).toStringAsFixed(2)}'),
                if (sale.discountAmount != null && sale.discountAmount! > 0)
                  _buildInfoChip('Discount', '-₱${sale.discountAmount!.toStringAsFixed(2)}'),
                if (sale.taxAmount != null && sale.taxAmount! > 0)
                  _buildInfoChip('Tax', '₱${sale.taxAmount!.toStringAsFixed(2)}'),
              ],
            ),
            const Divider(color: AppColors.border, height: AppDimensions.md),

            // Items
            Row(
              children: [
                Icon(PhosphorIcons.list, color: AppColors.primary, size: AppDimensions.iconSmall),
                const SizedBox(width: AppDimensions.sm),
                Text(
                  'Items (${items.length})',
                  style: AppTypography.labelLarge.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),
            Flexible(
              child: SingleChildScrollView(
                child: Table(
                  columnWidths: const {
                    0: FlexColumnWidth(3),
                    1: FixedColumnWidth(50),
                    2: FixedColumnWidth(80),
                  },
                  border: TableBorder(
                    horizontalInside: BorderSide(
                      color: AppColors.border.withValues(alpha: 0.2),
                      width: 1,
                    ),
                  ),
                  children: [
                    TableRow(
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                      children: [
                        _tableHeader('Product'),
                        _tableHeader('Qty', align: Alignment.center),
                        _tableHeader('Total', align: Alignment.centerRight),
                      ],
                    ),
                    ...items.asMap().entries.map((entry) {
                      final index = entry.key;
                      final item = entry.value;
                      final isEven = index % 2 == 0;
                      return TableRow(
                        decoration: BoxDecoration(
                          color: isEven ? AppColors.surface : AppColors.surfaceVariant,
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item['product_name'] ?? 'Unknown', style: AppTypography.bodyMedium),
                                if (item['variant_name'] != null)
                                  Text(
                                    '(${item['variant_name']})',
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w500,
                                      fontSize: 11,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                            child: Text('× ${item['quantity']}', style: AppTypography.bodyMedium),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                            child: Text(
                              '₱${(item['unit_price'] * item['quantity']).toStringAsFixed(2)}',
                              style: AppTypography.bodyMedium.copyWith(
                                fontWeight: FontWeight.w500,
                                color: AppColors.textPrimary,
                              ),
                              textAlign: TextAlign.right,
                            ),
                          ),
                        ],
                      );
                    }),
                  ],
                ),
              ),
            ),
            const Divider(color: AppColors.border, height: AppDimensions.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Grand Total',
                  style: AppTypography.headingSmall.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '₱${sale.total.toStringAsFixed(2)}',
                  style: AppTypography.headingSmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.md),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: AppTypography.labelMedium.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: AppTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tableHeader(String text, {Alignment align = Alignment.centerLeft}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: Align(
        alignment: align,
        child: Text(
          text,
          style: AppTypography.caption.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}