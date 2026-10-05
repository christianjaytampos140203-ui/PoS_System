// lib/screens/cashier/receipt_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/screens/responsive/responsive_widgets.dart';

// Theme
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../theme/app_dimensions.dart';

// Models & Providers
import '../../models/sale.dart';
import '../../providers/cart_provider.dart';
import 'widgets/print_service.dart';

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

    final subtotalFromItems = items.fold(0.0, (sum, item) => sum + (item.product.price * item.quantity));
    final subtotal = subtotalFromItems > 0 ? subtotalFromItems : sale.subtotal;

    final discountAmount = sale.discountAmount ?? 0.0;
    final taxAmount = sale.taxAmount ?? 0.0;
    final total = (sale.total > 0) ? sale.total : (subtotal - discountAmount + taxAmount);

    final double maxWidth = ResponsiveValue<double>(
      smallMobile: double.infinity,
      largeMobile: double.infinity,
      tablet: 480,
      smallDesktop: 480,
      desktop: 480,
      ultraWide: 520,
    ).resolve(context);

    final EdgeInsets padding = ResponsiveValue<EdgeInsets>(
      smallMobile: const EdgeInsets.all(AppDimensions.md),
      largeMobile: const EdgeInsets.all(AppDimensions.lg),
      tablet: const EdgeInsets.all(AppDimensions.lg),
      smallDesktop: const EdgeInsets.all(AppDimensions.lg),
      desktop: const EdgeInsets.all(AppDimensions.lg),
      ultraWide: const EdgeInsets.all(AppDimensions.xl),
    ).resolve(context);

    final double borderRadius = ResponsiveValue<double>(
      smallMobile: AppDimensions.radiusLarge,
      largeMobile: AppDimensions.radiusXLarge,
      tablet: AppDimensions.radiusXLarge,
      smallDesktop: AppDimensions.radiusXLarge,
      desktop: AppDimensions.radiusXLarge,
      ultraWide: AppDimensions.radiusXXLarge,
    ).resolve(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Receipt',
          style: AppTypography.headingSmall.copyWith(
            fontSize: ResponsiveValue<double>(
              smallMobile: 16,
              largeMobile: 18,
              tablet: 20,
              smallDesktop: 20,
              desktop: 20,
              ultraWide: 22,
            ).resolve(context),
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        backgroundColor: AppColors.surface,
        elevation: AppDimensions.elevationNone,
        leading: IconButton(
          icon: const Icon(PhosphorIcons.x, color: AppColors.textSecondary),
          onPressed: () => _goBackToDashboard(context),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.md),
          child: Container(
            constraints: BoxConstraints(maxWidth: maxWidth),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(borderRadius),
              boxShadow: [
                BoxShadow(
                  color: AppColors.cardShadow.withValues(alpha: 0.06),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Store Header
                Center(
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(AppDimensions.md),
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.2),
                              blurRadius: AppDimensions.elevationHigh,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(
                          PhosphorIcons.storefront,
                          size: ResponsiveValue<double>(
                            smallMobile: 28,
                            largeMobile: 30,
                            tablet: 32,
                            smallDesktop: 32,
                            desktop: 32,
                            ultraWide: 36,
                          ).resolve(context),
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.sm),
                      Text(
                        'Retail POS',
                        style: AppTypography.headingMedium.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                          fontSize: ResponsiveValue<double>(
                            smallMobile: 18,
                            largeMobile: 20,
                            tablet: 22,
                            smallDesktop: 22,
                            desktop: 22,
                            ultraWide: 24,
                          ).resolve(context),
                        ),
                      ),
                      Text(
                        'Receipt',
                        style: AppTypography.bodyMedium.copyWith(
                          fontSize: ResponsiveValue<double>(
                            smallMobile: 12,
                            largeMobile: 13,
                            tablet: 13,
                            smallDesktop: 13,
                            desktop: 13,
                            ultraWide: 14,
                          ).resolve(context),
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.md),
                      Wrap(
                        spacing: AppDimensions.sm,
                        runSpacing: AppDimensions.xs,
                        alignment: WrapAlignment.center,
                        children: [
                          _buildInfoChip(context, 'Order', '#${sale.id.substring(0, 8).toUpperCase()}'),
                          _buildInfoChip(context, 'Date', DateFormat('dd MMM yyyy, HH:mm').format(sale.createdAt)),
                          _buildInfoChip(context, 'Payment', sale.paymentMethod.toUpperCase()),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.md),
                const Divider(color: AppColors.border, height: 1),
                const SizedBox(height: AppDimensions.md),

                // Items List
                Row(
                  children: [
                    Icon(
                      PhosphorIcons.list,
                      size: ResponsiveValue<double>(
                        smallMobile: AppDimensions.iconSmall,
                        largeMobile: AppDimensions.iconSmall,
                        tablet: AppDimensions.iconMedium,
                        smallDesktop: AppDimensions.iconMedium,
                        desktop: AppDimensions.iconMedium,
                        ultraWide: AppDimensions.iconMedium,
                      ).resolve(context),
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: AppDimensions.xs),
                    Text(
                      'Items',
                      style: AppTypography.labelLarge.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                        fontSize: ResponsiveValue<double>(
                          smallMobile: 12,
                          largeMobile: 13,
                          tablet: 14,
                          smallDesktop: 14,
                          desktop: 14,
                          ultraWide: 15,
                        ).resolve(context),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${items.length} item${items.length > 1 ? 's' : ''}',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textMuted,
                        fontSize: ResponsiveValue<double>(
                          smallMobile: 10,
                          largeMobile: 11,
                          tablet: 11,
                          smallDesktop: 11,
                          desktop: 11,
                          ultraWide: 12,
                        ).resolve(context),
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

                      final double nameFontSize = ResponsiveValue<double>(
                        smallMobile: 13,
                        largeMobile: 14,
                        tablet: 14,
                        smallDesktop: 14,
                        desktop: 14,
                        ultraWide: 15,
                      ).resolve(context);

                      final double priceFontSize = ResponsiveValue<double>(
                        smallMobile: 13,
                        largeMobile: 14,
                        tablet: 14,
                        smallDesktop: 14,
                        desktop: 14,
                        ultraWide: 15,
                      ).resolve(context);

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: AppDimensions.xxs),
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
                                      fontSize: nameFontSize,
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
                                        fontSize: ResponsiveValue<double>(
                                          smallMobile: 10,
                                          largeMobile: 11,
                                          tablet: 11,
                                          smallDesktop: 11,
                                          desktop: 11,
                                          ultraWide: 12,
                                        ).resolve(context),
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
                              padding: const EdgeInsets.symmetric(horizontal: AppDimensions.xs, vertical: AppDimensions.xxs),
                              decoration: BoxDecoration(
                                color: AppColors.borderLight,
                                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                              ),
                              child: Text(
                                '×${item.quantity}',
                                style: AppTypography.labelSmall.copyWith(
                                  color: isVariantArchived ? Colors.grey.shade500 : AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: ResponsiveValue<double>(
                                    smallMobile: 11,
                                    largeMobile: 11,
                                    tablet: 12,
                                    smallDesktop: 12,
                                    desktop: 12,
                                    ultraWide: 13,
                                  ).resolve(context),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppDimensions.md),
                            Text(
                              formatter.format(item.total),
                              style: AppTypography.bodyMedium.copyWith(
                                fontWeight: FontWeight.w600,
                                color: isVariantArchived ? Colors.grey.shade500 : AppColors.textPrimary,
                                fontSize: priceFontSize,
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

                // Totals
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
                      _totalRow(context, 'Subtotal', formatter.format(subtotal)),
                      if (discountAmount > 0)
                        _totalRow(context, 'Discount', '-${formatter.format(discountAmount)}',
                            color: AppColors.error),
                      if (taxAmount > 0)
                        _totalRow(context, 'Tax (12%)', formatter.format(taxAmount),
                            color: AppColors.textSecondary),
                      const Divider(color: AppColors.border, height: 1),
                      const SizedBox(height: AppDimensions.xs),
                      _totalRow(
                        context,
                        'Total',
                        formatter.format(total),
                        isBold: true,
                        fontSize: ResponsiveValue<double>(
                          smallMobile: 16,
                          largeMobile: 17,
                          tablet: 18,
                          smallDesktop: 18,
                          desktop: 18,
                          ultraWide: 20,
                        ).resolve(context),
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: AppDimensions.xs),
                      const Divider(color: AppColors.border, height: 1),
                      const SizedBox(height: AppDimensions.xs),
                      _totalRow(context, 'Amount Paid', formatter.format(sale.paidAmount),
                          color: AppColors.textSecondary),
                      _totalRow(context, 'Change', formatter.format(sale.changeAmount),
                          isBold: true, color: AppColors.success),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.md),

                // Footer Message
                Center(
                  child: Text(
                    'Thank you for your purchase!',
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: ResponsiveValue<double>(
                        smallMobile: 13,
                        largeMobile: 14,
                        tablet: 14,
                        smallDesktop: 14,
                        desktop: 14,
                        ultraWide: 15,
                      ).resolve(context),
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
                      fontSize: ResponsiveValue<double>(
                        smallMobile: 10,
                        largeMobile: 11,
                        tablet: 12,
                        smallDesktop: 12,
                        desktop: 12,
                        ultraWide: 13,
                      ).resolve(context),
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.md),

                // ─── UPDATED: Only Receipt & Done buttons, both prominent ──
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          try {
                            await PrintService.printReceipt(
                              sale: sale,
                              items: items,
                              subtotal: subtotal,
                              discount: discountAmount,
                              tax: taxAmount,
                              total: total,
                              paid: sale.paidAmount,
                              change: sale.changeAmount,
                            );
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Print failed: ${e.toString()}'),
                                backgroundColor: AppColors.error,
                                duration: const Duration(seconds: 3),
                              ),
                            );
                          }
                        },
                        icon: Icon(
                          PhosphorIcons.receipt,
                          size: ResponsiveValue<double>(
                            smallMobile: AppDimensions.iconSmall,
                            largeMobile: AppDimensions.iconSmall,
                            tablet: AppDimensions.iconMedium,
                            smallDesktop: AppDimensions.iconMedium,
                            desktop: AppDimensions.iconMedium,
                            ultraWide: AppDimensions.iconMedium,
                          ).resolve(context),
                          color: Colors.white,
                        ),
                        label: Text(
                          'Receipt',
                          style: AppTypography.buttonText.copyWith(
                            fontSize: ResponsiveValue<double>(
                              smallMobile: 13,
                              largeMobile: 14,
                              tablet: 14,
                              smallDesktop: 14,
                              desktop: 14,
                              ultraWide: 15,
                            ).resolve(context),
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(
                            vertical: ResponsiveValue<double>(
                              smallMobile: AppDimensions.md,
                              largeMobile: AppDimensions.md,
                              tablet: AppDimensions.md,
                              smallDesktop: AppDimensions.md,
                              desktop: AppDimensions.md,
                              ultraWide: AppDimensions.md,
                            ).resolve(context),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                          ),
                          elevation: AppDimensions.elevationLow,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.md),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _goBackToDashboard(context),
                        icon: Icon(
                          PhosphorIcons.check,
                          size: ResponsiveValue<double>(
                            smallMobile: AppDimensions.iconSmall,
                            largeMobile: AppDimensions.iconSmall,
                            tablet: AppDimensions.iconMedium,
                            smallDesktop: AppDimensions.iconMedium,
                            desktop: AppDimensions.iconMedium,
                            ultraWide: AppDimensions.iconMedium,
                          ).resolve(context),
                          color: Colors.white,
                        ),
                        label: Text(
                          'Done',
                          style: AppTypography.buttonText.copyWith(
                            fontSize: ResponsiveValue<double>(
                              smallMobile: 13,
                              largeMobile: 14,
                              tablet: 14,
                              smallDesktop: 14,
                              desktop: 14,
                              ultraWide: 15,
                            ).resolve(context),
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.success,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(
                            vertical: ResponsiveValue<double>(
                              smallMobile: AppDimensions.md,
                              largeMobile: AppDimensions.md,
                              tablet: AppDimensions.md,
                              smallDesktop: AppDimensions.md,
                              desktop: AppDimensions.md,
                              ultraWide: AppDimensions.md,
                            ).resolve(context),
                          ),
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
                      fontSize: ResponsiveValue<double>(
                        smallMobile: 10,
                        largeMobile: 11,
                        tablet: 11,
                        smallDesktop: 11,
                        desktop: 11,
                        ultraWide: 12,
                      ).resolve(context),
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

  Widget _buildInfoChip(BuildContext context, String label, String value) {
    final double fontSize = ResponsiveValue<double>(
      smallMobile: 10,
      largeMobile: 11,
      tablet: 11,
      smallDesktop: 11,
      desktop: 11,
      ultraWide: 12,
    ).resolve(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm, vertical: AppDimensions.xs),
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
              fontSize: fontSize,
            ),
          ),
          Text(
            value,
            style: AppTypography.caption.copyWith(
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
              fontSize: fontSize,
            ),
          ),
        ],
      ),
    );
  }

  Widget _totalRow(
    BuildContext context,
    String label,
    String value, {
    bool isBold = false,
    double fontSize = 14,
    Color color = AppColors.textPrimary,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppDimensions.xxs),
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