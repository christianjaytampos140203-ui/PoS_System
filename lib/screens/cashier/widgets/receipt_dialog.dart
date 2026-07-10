import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/providers/cart_provider.dart';
import '../../../models/sale.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../theme/app_dimensions.dart';

class ReceiptDialog extends StatelessWidget {
  final Sale sale;
  final List<CartItem> items;
  final double subtotal;
  final double discount;
  final double tax;
  final double total;
  final double paid;
  final double change;
  final VoidCallback onDone;

  const ReceiptDialog({
    super.key,
    required this.sale,
    required this.items,
    required this.subtotal,
    required this.discount,
    required this.tax,
    required this.total,
    required this.paid,
    required this.change,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(locale: 'en_PH', symbol: '₱', decimalDigits: 2);
    final screenWidth = MediaQuery.of(context).size.width;
    final isLargeScreen = screenWidth > 600;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
      ),
      insetPadding: const EdgeInsets.all(AppDimensions.md),
      elevation: AppDimensions.elevationHigh,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        width: isLargeScreen ? 540 : double.infinity,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
          boxShadow: [
            BoxShadow(
              color: AppColors.cardShadow.withValues(alpha: 0.08),
              blurRadius: 30,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Header ──────────────────────────────────────────────
            _buildHeader(),
            // ─── Body ──────────────────────────────────────────────────
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.lg,
                  AppDimensions.md,
                  AppDimensions.lg,
                  AppDimensions.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoChips(),
                    const SizedBox(height: AppDimensions.md),
                    _buildItemsSection(formatter),
                    const SizedBox(height: AppDimensions.md),
                    _buildTotalsSection(formatter),
                    const SizedBox(height: AppDimensions.sm),
                    _buildFooterMessage(),
                  ],
                ),
              ),
            ),
            // ─── Actions Footer ──────────────────────────────────────
            _buildActions(context),
          ],
        ),
      ),
    );
  }

  // ─── Header ──────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.lg,
        AppDimensions.md,
        AppDimensions.lg,
        AppDimensions.md,
      ),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusXLarge),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
            ),
            child: Icon(
              PhosphorIcons.receipt,
              color: Colors.white,
              size: AppDimensions.iconMedium,
            ),
          ),
          const SizedBox(width: AppDimensions.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Order Confirmed',
                  style: AppTypography.headingMedium.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'Order #${sale.id.substring(0, 8).toUpperCase()}',
                  style: AppTypography.bodySmall.copyWith(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.md,
              vertical: AppDimensions.xs,
            ),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  PhosphorIcons.checkCircle,
                  color: Colors.white,
                  size: 16,
                ),
                const SizedBox(width: 4),
                Text(
                  'Paid',
                  style: AppTypography.labelSmall.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Info Chips ──────────────────────────────────────────────────
  Widget _buildInfoChips() {
    return Wrap(
      spacing: AppDimensions.sm,
      runSpacing: AppDimensions.xs,
      children: [
        _buildInfoChip('Date', DateFormat('dd MMM yyyy, HH:mm').format(sale.createdAt)),
        _buildInfoChip('Payment', sale.paymentMethod.toUpperCase()),
        _buildInfoChip('Cashier', 'Retail POS'),
      ],
    );
  }

  Widget _buildInfoChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: AppTypography.caption.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
          Text(
            value,
            style: AppTypography.caption.copyWith(
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Items Section ──────────────────────────────────────────────
  Widget _buildItemsSection(NumberFormat formatter) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.2),
        ),
      ),
      padding: const EdgeInsets.all(AppDimensions.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                PhosphorIcons.list,
                size: AppDimensions.iconSmall,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppDimensions.xs),
              Text(
                'Order Items',
                style: AppTypography.labelLarge.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  fontSize: 14,
                ),
              ),
              const Spacer(),
              Text(
                '${items.length} item${items.length > 1 ? 's' : ''}',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.sm),
          ...items.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
            final product = item.product;
            final variant = item.variant;
            final isLast = index == items.length - 1;
            final isVariantArchived = variant?.isArchived ?? false;

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.name,
                              style: AppTypography.bodyMedium.copyWith(
                                color: isVariantArchived
                                    ? Colors.grey.shade500
                                    : AppColors.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                decoration: isVariantArchived
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (variant != null)
                              Text(
                                variant.variantName,
                                style: AppTypography.caption.copyWith(
                                  color: isVariantArchived
                                      ? Colors.grey.shade500
                                      : AppColors.primary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  decoration: isVariantArchived
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.borderLight,
                          borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                        ),
                        child: Text(
                          '×${item.quantity}',
                          style: AppTypography.labelSmall.copyWith(
                            color: isVariantArchived
                                ? Colors.grey.shade500
                                : AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.md),
                      Text(
                        formatter.format(item.total),
                        style: AppTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          color: isVariantArchived
                              ? Colors.grey.shade500
                              : AppColors.textPrimary,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isLast)
                  const Divider(
                    color: AppColors.border,
                    height: AppDimensions.sm,
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }

  // ─── Totals Section ─────────────────────────────────────────────
  Widget _buildTotalsSection(NumberFormat formatter) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.2),
        ),
      ),
      padding: const EdgeInsets.all(AppDimensions.md),
      child: Column(
        children: [
          _totalRow('Subtotal', formatter.format(subtotal)),
          if (discount > 0)
            _totalRow(
              'Discount',
              '-${formatter.format(discount)}',
              color: AppColors.error,
            ),
          if (tax > 0)
            _totalRow(
              'Tax (12%)',
              formatter.format(tax),
              color: AppColors.textSecondary,
            ),
          const Divider(color: AppColors.border, height: 1),
          const SizedBox(height: AppDimensions.xs),
          _totalRow(
            'Total',
            formatter.format(total),
            isBold: true,
            fontSize: 18,
            color: AppColors.primary,
          ),
          const SizedBox(height: AppDimensions.xs),
          const Divider(color: AppColors.border, height: 1),
          const SizedBox(height: AppDimensions.xs),
          _totalRow(
            'Amount Paid',
            formatter.format(paid),
            color: AppColors.textSecondary,
          ),
          _totalRow(
            'Change',
            formatter.format(change),
            isBold: true,
            color: AppColors.success,
          ),
        ],
      ),
    );
  }

  Widget _totalRow(
    String label,
    String value, {
    bool isBold = false,
    double fontSize = 14,
    Color color = AppColors.textPrimary,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTypography.bodyMedium.copyWith(
              fontSize: fontSize,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              color: isBold ? AppColors.textPrimary : color,
            ),
          ),
          Text(
            value,
            style: AppTypography.bodyMedium.copyWith(
              fontSize: fontSize,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              color: isBold ? AppColors.primary : color,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Footer Message ─────────────────────────────────────────────
  Widget _buildFooterMessage() {
    return Center(
      child: Text(
        'Thank you for your purchase!',
        style: AppTypography.bodyMedium.copyWith(
          fontSize: 14,
          color: AppColors.textSecondary,
          fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  // ─── Actions Footer ─────────────────────────────────────────────
  Widget _buildActions(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.lg,
        AppDimensions.md,
        AppDimensions.lg,
        AppDimensions.md,
      ),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.border.withValues(alpha: 0.3)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Print function coming soon'),
                    duration: Duration(seconds: 1),
                  ),
                );
              },
              icon: Icon(PhosphorIcons.printer, size: AppDimensions.iconSmall),
              label: Text(
                'Print',
                style: AppTypography.buttonText.copyWith(
                  fontSize: 14,
                ),
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                ),
                side: BorderSide(color: AppColors.border),
                foregroundColor: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppDimensions.md),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: onDone,
              icon: Icon(
                PhosphorIcons.check,
                size: AppDimensions.iconSmall,
                color: Colors.white,
              ),
              label: Text(
                'Done',
                style: AppTypography.buttonText.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                ),
                elevation: AppDimensions.elevationLow,
              ),
            ),
          ),
        ],
      ),
    );
  }
}