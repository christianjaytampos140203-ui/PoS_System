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

    // ─── Use sale.subtotal as fallback if items calculation fails ──
    final subtotal = subtotalFromItems > 0 ? subtotalFromItems : sale.subtotal;

    // ─── Use sale's discount/tax (fallback to 0) ──────────────────
    final discountAmount = sale.discountAmount ?? 0.0;
    final taxAmount = sale.taxAmount ?? 0.0;

    // ─── Total: use sale.total if available, otherwise compute ────
    final total = (sale.total > 0) ? sale.total : (subtotal - discountAmount + taxAmount);

    debugPrint('📄 Receipt: items=${items.length}, subtotal=$subtotal, discount=$discountAmount, tax=$taxAmount, total=$total');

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
            constraints: const BoxConstraints(maxWidth: 420),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
              boxShadow: [
                BoxShadow(
                  color: AppColors.cardShadow.withValues(alpha: 0.06),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            padding: const EdgeInsets.all(AppDimensions.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ─── Store Header ──────────────────────────────────
                Center(
                  child: Column(
                    children: [
                      Icon(
                        PhosphorIcons.storefront,
                        size: 32,
                        color: AppColors.primary,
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
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.sm),
                      Text(
                        'Order #${sale.id.substring(0, 8).toUpperCase()}',
                        style: AppTypography.bodyMedium.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.sm),
                      Text(
                        DateFormat('dd MMM yyyy, HH:mm').format(sale.createdAt),
                        style: AppTypography.bodyMedium.copyWith(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.md),
                const Divider(color: AppColors.border, height: 1),
                const SizedBox(height: AppDimensions.md),

                // ─── Items List ────────────────────────────────────
                Text(
                  'Items',
                  style: AppTypography.labelLarge.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppDimensions.sm),
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const Divider(color: AppColors.border, height: 1),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final product = item.product;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(
                              product.name,
                              style: AppTypography.bodyMedium.copyWith(
                                color: AppColors.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: AppDimensions.sm),
                          Text(
                            '× ${item.quantity}',
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(width: AppDimensions.md),
                          Text(
                            formatter.format(product.price * item.quantity),
                            style: AppTypography.bodyMedium.copyWith(
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppDimensions.md),
                const Divider(color: AppColors.border, height: 1),
                const SizedBox(height: AppDimensions.sm),

                // ─── Totals ────────────────────────────────────────
                _totalRow('Subtotal', formatter.format(subtotal)),
                if (discountAmount > 0)
                  _totalRow(
                    'Discount',
                    '-${formatter.format(discountAmount)}',
                    color: AppColors.error,
                  ),
                if (taxAmount > 0)
                  _totalRow('Tax (12%)', formatter.format(taxAmount)),
                const SizedBox(height: AppDimensions.sm),
                const Divider(color: AppColors.border, height: 1),
                const SizedBox(height: AppDimensions.sm),
                _totalRow(
                  'Total',
                  formatter.format(total),
                  isBold: true,
                  fontSize: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(height: AppDimensions.sm),
                _totalRow('Paid', formatter.format(sale.paidAmount)),
                _totalRow(
                  'Change',
                  formatter.format(sale.changeAmount),
                  color: AppColors.success,
                ),

                const SizedBox(height: AppDimensions.lg),
                const Divider(color: AppColors.border, height: 1),
                const SizedBox(height: AppDimensions.md),

                // ─── Footer ────────────────────────────────────────
                Center(
                  child: Text(
                    'Thank you for your purchase!',
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.sm),
                Center(
                  child: Text(
                    'Payment Method: ${sale.paymentMethod.toUpperCase()}',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textMuted,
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
                        label: const Text('Print'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: BorderSide(color: AppColors.border),
                          padding: const EdgeInsets.symmetric(vertical: AppDimensions.md),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                          ),
                          textStyle: AppTypography.buttonText.copyWith(
                            fontSize: 14,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.md),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _goBackToDashboard(context),
                        icon: const Icon(PhosphorIcons.check, size: AppDimensions.iconSmall),
                        label: const Text('Done'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: AppDimensions.md),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                          ),
                          textStyle: AppTypography.buttonText.copyWith(fontSize: 14),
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

  // ─── Helper ──────────────────────────────────────────────────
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
              fontWeight: isBold ? FontWeight.bold : FontWeight.w400,
              color: isBold ? AppColors.textPrimary : color,
            ),
          ),
          Text(
            value,
            style: AppTypography.bodyMedium.copyWith(
              fontSize: fontSize,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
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