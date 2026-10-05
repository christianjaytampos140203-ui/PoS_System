// lib/screens/cashier/widgets/receipt_dialog.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/providers/cart_provider.dart';
import 'package:retail_pos/screens/responsive/responsive_widgets.dart';

import '../../../models/sale.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../theme/app_dimensions.dart';
import 'print_service.dart';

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

    final double dialogWidth = ResponsiveValue<double>(
      smallMobile: double.infinity,
      largeMobile: 480,
      tablet: 520,
      smallDesktop: 540,
      desktop: 540,
      ultraWide: 580,
    ).resolve(context);

    final EdgeInsets padding = ResponsiveValue<EdgeInsets>(
      smallMobile: const EdgeInsets.all(AppDimensions.md),
      largeMobile: const EdgeInsets.all(AppDimensions.md),
      tablet: const EdgeInsets.all(AppDimensions.lg),
      smallDesktop: const EdgeInsets.all(AppDimensions.lg),
      desktop: const EdgeInsets.all(AppDimensions.lg),
      ultraWide: const EdgeInsets.all(AppDimensions.lg),
    ).resolve(context);

    final double borderRadius = ResponsiveValue<double>(
      smallMobile: AppDimensions.radiusLarge,
      largeMobile: AppDimensions.radiusXLarge,
      tablet: AppDimensions.radiusXLarge,
      smallDesktop: AppDimensions.radiusXLarge,
      desktop: AppDimensions.radiusXLarge,
      ultraWide: AppDimensions.radiusXXLarge,
    ).resolve(context);

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      insetPadding: const EdgeInsets.all(AppDimensions.md),
      elevation: AppDimensions.elevationHigh,
      child: Container(
        width: dialogWidth,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(borderRadius),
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
            // Header
            _buildHeader(context),
            // Body
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  padding.horizontal,
                  padding.vertical,
                  padding.horizontal,
                  AppDimensions.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoChips(context),
                    const SizedBox(height: AppDimensions.md),
                    _buildItemsSection(context, formatter),
                    const SizedBox(height: AppDimensions.md),
                    _buildTotalsSection(context, formatter),
                    const SizedBox(height: AppDimensions.sm),
                    _buildFooterMessage(context),
                  ],
                ),
              ),
            ),
            // Actions Footer (UPDATED: removed Invoice, enhanced Receipt)
            _buildActions(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final double fontSize = ResponsiveValue<double>(
      smallMobile: 16,
      largeMobile: 17,
      tablet: 18,
      smallDesktop: 18,
      desktop: 18,
      ultraWide: 20,
    ).resolve(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(AppDimensions.md, AppDimensions.md, AppDimensions.md, AppDimensions.md),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusLarge),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppDimensions.sm),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
            ),
            child: Icon(
              PhosphorIcons.receipt,
              color: Colors.white,
              size: ResponsiveValue<double>(
                smallMobile: AppDimensions.iconSmall,
                largeMobile: AppDimensions.iconSmall,
                tablet: AppDimensions.iconMedium,
                smallDesktop: AppDimensions.iconMedium,
                desktop: AppDimensions.iconMedium,
                ultraWide: AppDimensions.iconMedium,
              ).resolve(context),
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
                    fontSize: fontSize,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'Order #${sale.id.substring(0, 8).toUpperCase()}',
                  style: AppTypography.bodySmall.copyWith(
                    color: Colors.white70,
                    fontSize: ResponsiveValue<double>(
                      smallMobile: 12,
                      largeMobile: 13,
                      tablet: 13,
                      smallDesktop: 13,
                      desktop: 13,
                      ultraWide: 14,
                    ).resolve(context),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppDimensions.md, vertical: AppDimensions.xs),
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
                  size: AppDimensions.iconSmall,
                ),
                const SizedBox(width: AppDimensions.xs),
                Text(
                  'Paid',
                  style: AppTypography.labelSmall.copyWith(
                    color: Colors.white,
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
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChips(BuildContext context) {
    final double fontSize = ResponsiveValue<double>(
      smallMobile: 10,
      largeMobile: 11,
      tablet: 11,
      smallDesktop: 11,
      desktop: 11,
      ultraWide: 12,
    ).resolve(context);

    return Wrap(
      spacing: AppDimensions.sm,
      runSpacing: AppDimensions.xs,
      children: [
        _buildInfoChip(context, 'Date', DateFormat('dd MMM yyyy, HH:mm').format(sale.createdAt)),
        _buildInfoChip(context, 'Payment', sale.paymentMethod.toUpperCase()),
        _buildInfoChip(context, 'Cashier', 'Retail POS'),
      ],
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

  Widget _buildItemsSection(BuildContext context, NumberFormat formatter) {
    final double fontSize = ResponsiveValue<double>(
      smallMobile: 12,
      largeMobile: 13,
      tablet: 14,
      smallDesktop: 14,
      desktop: 14,
      ultraWide: 15,
    ).resolve(context);

    final double itemFontSize = ResponsiveValue<double>(
      smallMobile: 13,
      largeMobile: 13,
      tablet: 14,
      smallDesktop: 14,
      desktop: 14,
      ultraWide: 15,
    ).resolve(context);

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
                'Order Items',
                style: AppTypography.labelLarge.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  fontSize: fontSize,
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
                  padding: const EdgeInsets.symmetric(vertical: AppDimensions.xxs),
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
                                fontSize: itemFontSize,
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
                                  fontSize: ResponsiveValue<double>(
                                    smallMobile: 10,
                                    largeMobile: 10,
                                    tablet: 11,
                                    smallDesktop: 11,
                                    desktop: 11,
                                    ultraWide: 12,
                                  ).resolve(context),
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
                        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.xs, vertical: AppDimensions.xxs),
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
                          color: isVariantArchived
                              ? Colors.grey.shade500
                              : AppColors.textPrimary,
                          fontSize: itemFontSize,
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
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildTotalsSection(BuildContext context, NumberFormat formatter) {
    final double fontSize = ResponsiveValue<double>(
      smallMobile: 13,
      largeMobile: 13,
      tablet: 14,
      smallDesktop: 14,
      desktop: 14,
      ultraWide: 15,
    ).resolve(context);

    final double totalFontSize = ResponsiveValue<double>(
      smallMobile: 16,
      largeMobile: 17,
      tablet: 18,
      smallDesktop: 18,
      desktop: 18,
      ultraWide: 20,
    ).resolve(context);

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
          _totalRow(context, 'Subtotal', formatter.format(subtotal)),
          if (discount > 0)
            _totalRow(context, 'Discount', '-${formatter.format(discount)}',
                color: AppColors.error),
          if (tax > 0)
            _totalRow(context, 'Tax (12%)', formatter.format(tax),
                color: AppColors.textSecondary),
          const Divider(color: AppColors.border, height: 1),
          const SizedBox(height: AppDimensions.xs),
          _totalRow(context, 'Total', formatter.format(total),
              isBold: true, fontSize: totalFontSize, color: AppColors.primary),
          const SizedBox(height: AppDimensions.xs),
          const Divider(color: AppColors.border, height: 1),
          const SizedBox(height: AppDimensions.xs),
          _totalRow(context, 'Amount Paid', formatter.format(paid),
              color: AppColors.textSecondary),
          _totalRow(context, 'Change', formatter.format(change),
              isBold: true, color: AppColors.success),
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

  Widget _buildFooterMessage(BuildContext context) {
    return Center(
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
    );
  }

  // ─── UPDATED: Only Receipt and Done, both clearly visible ────────
  Widget _buildActions(BuildContext context) {
    final double fontSize = ResponsiveValue<double>(
      smallMobile: 13,
      largeMobile: 14,
      tablet: 14,
      smallDesktop: 14,
      desktop: 14,
      ultraWide: 15,
    ).resolve(context);

    final double iconSize = ResponsiveValue<double>(
      smallMobile: AppDimensions.iconSmall,
      largeMobile: AppDimensions.iconSmall,
      tablet: AppDimensions.iconMedium,
      smallDesktop: AppDimensions.iconMedium,
      desktop: AppDimensions.iconMedium,
      ultraWide: AppDimensions.iconMedium,
    ).resolve(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(AppDimensions.md, AppDimensions.md, AppDimensions.md, AppDimensions.md),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.border.withValues(alpha: 0.3)),
        ),
      ),
      child: Row(
        children: [
          // ─── Receipt Button (prominent) ───────────────────────────
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () async {
                try {
                  await PrintService.printReceipt(
                    sale: sale,
                    items: items,
                    subtotal: subtotal,
                    discount: discount,
                    tax: tax,
                    total: total,
                    paid: paid,
                    change: change,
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
                size: iconSize,
                color: Colors.white,
              ),
              label: Text(
                'Receipt',
                style: AppTypography.buttonText.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: fontSize,
                  color: Colors.white,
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
          const SizedBox(width: AppDimensions.md),
          // ─── Done Button ──────────────────────────────────────────
          Expanded(
            child: ElevatedButton.icon(
              onPressed: onDone,
              icon: Icon(
                PhosphorIcons.check,
                size: iconSize,
                color: Colors.white,
              ),
              label: Text(
                'Done',
                style: AppTypography.buttonText.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: fontSize,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.success,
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
    );
  }
}