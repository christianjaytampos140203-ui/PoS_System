import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

// Theme
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../theme/app_dimensions.dart';

// Models & Providers
import '../../models/sale.dart';
import '../../providers/cart_provider.dart';

class ReceiptScreen extends StatelessWidget {
  final Sale sale;
  final List<CartItem> items;

  const ReceiptScreen({
    super.key,
    required this.sale,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(locale: 'en_PH', symbol: '₱', decimalDigits: 2);

    // ─── Compute subtotal from items ──────────────────────────────
    final subtotalFromItems = items.fold(0.0, (sum, item) => sum + (item.product.price * item.quantity));
    final subtotal = subtotalFromItems > 0 ? subtotalFromItems : sale.subtotal;

    final discountAmount = sale.discountAmount ?? 0.0;
    final taxAmount = sale.taxAmount ?? 0.0;
    final total = (sale.total > 0) ? sale.total : (subtotal - discountAmount + taxAmount);

    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < 500;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Receipt',
          style: AppTypography.headingSmall.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        backgroundColor: AppColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(PhosphorIcons.x, color: AppColors.textSecondary),
          onPressed: () => _goBackToDashboard(context),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.lg),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 480),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
              boxShadow: [
                BoxShadow(
                  color: AppColors.cardShadow.withValues(alpha: 0.06),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            padding: EdgeInsets.all(isSmall ? AppDimensions.md : AppDimensions.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ─── Store Header ──────────────────────────────────
                Center(
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.2),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(
                          PhosphorIcons.storefront,
                          size: 32,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.sm),
                      Text(
                        'Retail POS',
                        style: AppTypography.headingMedium.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Receipt',
                        style: AppTypography.bodyMedium.copyWith(
                          fontSize: 13,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.md),
                      // Order ID & Date chips
                      Wrap(
                        spacing: AppDimensions.sm,
                        runSpacing: AppDimensions.xs,
                        alignment: WrapAlignment.center,
                        children: [
                          _buildInfoChip('Order', '#${sale.id.substring(0, 8).toUpperCase()}'),
                          _buildInfoChip('Date', DateFormat('dd MMM yyyy, HH:mm').format(sale.createdAt)),
                          _buildInfoChip('Payment', sale.paymentMethod.toUpperCase()),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.md),
                const Divider(color: AppColors.border, height: 1),
                const SizedBox(height: AppDimensions.md),

                // ─── Items List ────────────────────────────────────
                Row(
                  children: [
                    Icon(
                      PhosphorIcons.list,
                      size: AppDimensions.iconSmall,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: AppDimensions.xs),
                    Text(
                      'Items',
                      style: AppTypography.labelLarge.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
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
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                    border: Border.all(
                      color: AppColors.border.withValues(alpha: 0.2),
                    ),
                  ),
                  padding: const EdgeInsets.all(AppDimensions.sm),
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const Divider(color: AppColors.border, height: 1),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final product = item.product;
                      final variant = item.variant;
                      final isVariantArchived = variant?.isArchived ?? false;

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    product.name,
                                    style: AppTypography.bodyMedium.copyWith(
                                      color: isVariantArchived ? Colors.grey.shade500 : AppColors.textPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      decoration: isVariantArchived ? TextDecoration.lineThrough : null,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (variant != null)
                                    Text(
                                      variant.variantName,
                                      style: AppTypography.caption.copyWith(
                                        color: isVariantArchived ? Colors.grey.shade500 : AppColors.primary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        decoration: isVariantArchived ? TextDecoration.lineThrough : null,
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
                                  color: isVariantArchived ? Colors.grey.shade500 : AppColors.textSecondary,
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
                                color: isVariantArchived ? Colors.grey.shade500 : AppColors.textPrimary,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppDimensions.md),
                const Divider(color: AppColors.border, height: 1),
                const SizedBox(height: AppDimensions.sm),

                // ─── Totals ────────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(AppDimensions.sm),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                    border: Border.all(
                      color: AppColors.border.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Column(
                    children: [
                      _totalRow('Subtotal', formatter.format(subtotal)),
                      if (discountAmount > 0)
                        _totalRow(
                          'Discount',
                          '-${formatter.format(discountAmount)}',
                          color: AppColors.error,
                        ),
                      if (taxAmount > 0)
                        _totalRow(
                          'Tax (12%)',
                          formatter.format(taxAmount),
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
                        formatter.format(sale.paidAmount),
                        color: AppColors.textSecondary,
                      ),
                      _totalRow(
                        'Change',
                        formatter.format(sale.changeAmount),
                        isBold: true,
                        color: AppColors.success,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.md),

                // ─── Footer Message ────────────────────────────────
                Center(
                  child: Text(
                    'Thank you for your purchase!',
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.xs),
                Center(
                  child: Text(
                    'Payment Method: ${sale.paymentMethod.toUpperCase()}',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.md),

                // ─── Actions ──────────────────────────────────────
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('Print function coming soon'),
                              duration: const Duration(seconds: 1),
                              backgroundColor: AppColors.primary.withValues(alpha: 0.9),
                            ),
                          );
                        },
                        icon: const Icon(PhosphorIcons.printer, size: AppDimensions.iconSmall),
                        label: Text(
                          'Print',
                          style: AppTypography.buttonText.copyWith(fontSize: 14),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: BorderSide(color: AppColors.border),
                          padding: const EdgeInsets.symmetric(vertical: AppDimensions.md),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.md),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _goBackToDashboard(context),
                        icon: const Icon(PhosphorIcons.check, size: AppDimensions.iconSmall),
                        label: Text(
                          'Done',
                          style: AppTypography.buttonText.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: AppDimensions.md),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                          ),
                          elevation: AppDimensions.elevationLow,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.sm),
                Center(
                  child: Text(
                    '© ${DateTime.now().year} Retail POS',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── Info Chip ──────────────────────────────────────────────────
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

  // ─── Total Row ──────────────────────────────────────────────────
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

  void _goBackToDashboard(BuildContext context) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }
}