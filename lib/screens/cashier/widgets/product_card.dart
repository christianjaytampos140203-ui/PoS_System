// lib/screens/cashier/widgets/product_card.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/screens/responsive/responsive_widgets.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../theme/app_dimensions.dart';
import '../../../models/product.dart';
import '../../../providers/cart_provider.dart';
import 'quantity_picker.dart';
import 'variant_picker.dart';

class ProductCard extends StatelessWidget {
  final Product product;
  final int availableStock;

  const ProductCard({
    super.key,
    required this.product,
    required this.availableStock,
  });

  @override
  Widget build(BuildContext context) {
    final isVariantProduct = product.hasVariants && product.variants.isNotEmpty;
    final activeVariants = product.activeVariants;
    final hasActiveVariants = activeVariants.isNotEmpty;
    final hasBaseStock = product.stock > 0;

    final isEffectivelyOutOfStock = isVariantProduct && !hasActiveVariants && !hasBaseStock;
    final isOutOfStock = !isVariantProduct && availableStock <= 0;
    final isLowStock = !isVariantProduct && availableStock <= product.reorderLevel && availableStock > 0;
    final bool canInteract = !(isOutOfStock || isEffectivelyOutOfStock);
    final bool isArchived = product.isArchived;

    // ─── Stock status (base & total) ──────────────────────────────
    String stockLabel;
    Color stockColor;
    IconData stockIcon;

    // For variant products, we want to show base status if base is out/low
    if (isArchived) {
      stockLabel = 'Archived';
      stockColor = AppColors.textMuted;
      stockIcon = PhosphorIcons.archive;
    } else if (isVariantProduct) {
      // Show base stock status
      if (product.isBaseOutOfStock) {
        stockLabel = 'Base: Out of Stock';
        stockColor = AppColors.error;
        stockIcon = PhosphorIcons.xCircle;
      } else if (product.isBaseLowStock) {
        stockLabel = 'Base: Low Stock (${product.stock})';
        stockColor = AppColors.warning;
        stockIcon = PhosphorIcons.warning;
      } else {
        // If base is fine, show variant count
        stockLabel = '${activeVariants.length} variant${activeVariants.length > 1 ? 's' : ''}';
        stockColor = AppColors.primary;
        stockIcon = PhosphorIcons.cube;
      }
    } else if (isOutOfStock) {
      stockLabel = 'Out of Stock';
      stockColor = AppColors.error;
      stockIcon = PhosphorIcons.xCircle;
    } else if (isLowStock) {
      stockLabel = '$availableStock left';
      stockColor = AppColors.warning;
      stockIcon = PhosphorIcons.warning;
    } else {
      stockLabel = 'In Stock';
      stockColor = AppColors.success;
      stockIcon = PhosphorIcons.checkCircle;
    }

    // ─── Responsive values ────────────────────────────────────────
    final double cardRadius = ResponsiveValue<double>(
      smallMobile: AppDimensions.radiusMedium,
      largeMobile: AppDimensions.radiusMedium,
      tablet: AppDimensions.radiusLarge,
      smallDesktop: AppDimensions.radiusLarge,
      desktop: AppDimensions.radiusLarge,
      ultraWide: AppDimensions.radiusLarge,
    ).resolve(context);

    final double imageSize = ResponsiveValue<double>(
      smallMobile: 120,
      largeMobile: 130,
      tablet: 140,
      smallDesktop: 140,
      desktop: 140,
      ultraWide: 150,
    ).resolve(context);

    final EdgeInsets padding = ResponsiveValue<EdgeInsets>(
      smallMobile: const EdgeInsets.all(AppDimensions.sm),
      largeMobile: const EdgeInsets.all(AppDimensions.sm),
      tablet: const EdgeInsets.all(AppDimensions.md),
      smallDesktop: const EdgeInsets.all(AppDimensions.md),
      desktop: const EdgeInsets.all(AppDimensions.md),
      ultraWide: const EdgeInsets.all(AppDimensions.md),
    ).resolve(context);

    final double nameFontSize = ResponsiveValue<double>(
      smallMobile: 13,
      largeMobile: 14,
      tablet: 14,
      smallDesktop: 14,
      desktop: 14,
      ultraWide: 15,
    ).resolve(context);

    final double priceFontSize = ResponsiveValue<double>(
      smallMobile: 16,
      largeMobile: 17,
      tablet: 18,
      smallDesktop: 18,
      desktop: 18,
      ultraWide: 19,
    ).resolve(context);

    final double buttonHeight = ResponsiveValue<double>(
      smallMobile: 28,
      largeMobile: 30,
      tablet: 32,
      smallDesktop: 32,
      desktop: 32,
      ultraWide: 34,
    ).resolve(context);

    return MouseRegion(
      cursor: canInteract && !isArchived ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: canInteract && !isArchived
            ? () {
                if (isVariantProduct) {
                  _showVariantPicker(context, product);
                } else {
                  _showQuantityPicker(context, product);
                }
              }
            : null,
        child: Card(
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(cardRadius),
            side: BorderSide(
              color: isArchived
                  ? AppColors.border
                  : !canInteract
                      ? AppColors.border
                      : AppColors.border.withValues(alpha: 0.2),
              width: 1,
            ),
          ),
          color: isArchived
              ? AppColors.surface.withValues(alpha: 0.6)
              : !canInteract
                  ? AppColors.surface.withValues(alpha: 0.7)
                  : AppColors.surface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              // ─── Image ────────────────────────────────────────────
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(cardRadius - 1),
                    ),
                    child: Container(
                      height: imageSize,
                      width: double.infinity,
                      color: AppColors.surfaceAlt,
                      child: _buildProductImage(context),
                    ),
                  ),
                  // ─── Stock badge (for non‑variant or variant with base issues) ──
                  if (!isArchived) ...[
                    // If variant product and base is out or low, show base badge
                    if (isVariantProduct && (product.isBaseOutOfStock || product.isBaseLowStock))
                      Positioned(
                        bottom: AppDimensions.xs,
                        left: AppDimensions.xs,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppDimensions.xs,
                            vertical: AppDimensions.xxs,
                          ),
                          decoration: BoxDecoration(
                            color: product.isBaseOutOfStock
                                ? AppColors.error.withValues(alpha: 0.9)
                                : AppColors.warning.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusXSmall,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                product.isBaseOutOfStock
                                    ? PhosphorIcons.xCircle
                                    : PhosphorIcons.warning,
                                size: 10,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                product.isBaseOutOfStock
                                    ? 'Base Out'
                                    : 'Base Low',
                                style: AppTypography.labelXSmall.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    // For non‑variant products, show the usual stock badge
                    if (!isVariantProduct)
                      Positioned(
                        bottom: AppDimensions.xs,
                        left: AppDimensions.xs,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppDimensions.xs,
                            vertical: AppDimensions.xxs,
                          ),
                          decoration: BoxDecoration(
                            color: stockColor.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusXSmall,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                stockIcon,
                                size: 10,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                stockLabel,
                                style: AppTypography.labelXSmall.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                  // ─── Variant count badge ──────────────────────────
                  if (isVariantProduct && !isArchived && activeVariants.isNotEmpty)
                    Positioned(
                      top: AppDimensions.xs,
                      right: AppDimensions.xs,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDimensions.xs,
                          vertical: AppDimensions.xxs,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusXSmall,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              PhosphorIcons.cube,
                              size: 10,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              '${activeVariants.length}',
                              style: AppTypography.labelXSmall.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  // ─── Archived badge ──────────────────────────────
                  if (isArchived)
                    Positioned(
                      top: AppDimensions.xs,
                      right: AppDimensions.xs,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDimensions.sm,
                          vertical: AppDimensions.xs,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.textMuted.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusSmall,
                          ),
                        ),
                        child: Text(
                          'Archived',
                          style: AppTypography.labelSmall.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 9,
                          ),
                        ),
                      ),
                    ),
                ],
              ),

              // ─── Content ──────────────────────────────────────────
              Padding(
                padding: padding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ─── Product name ──────────────────────────────
                    Text(
                      product.name,
                      style: AppTypography.productName.copyWith(
                        fontSize: nameFontSize,
                        color: isArchived
                            ? AppColors.textMuted
                            : !canInteract
                                ? AppColors.textMuted
                                : AppColors.textPrimary,
                        decoration: isArchived ? TextDecoration.lineThrough : null,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),

                    // ─── Category ──────────────────────────────────
                    if (product.category != null && product.category!.isNotEmpty) ...[
                      const SizedBox(height: AppDimensions.xxs),
                      Text(
                        product.category!,
                        style: AppTypography.productCategory.copyWith(
                          decoration: isArchived ? TextDecoration.lineThrough : null,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],

                    // ─── Stock info ──────────────────────────────────
                    if (!isArchived) ...[
                      const SizedBox(height: AppDimensions.xxs),
                      // For variant products, show base stock separately
                      if (isVariantProduct) ...[
                        Row(
                          children: [
                            Icon(
                              product.isBaseOutOfStock
                                  ? PhosphorIcons.xCircle
                                  : product.isBaseLowStock
                                      ? PhosphorIcons.warning
                                      : PhosphorIcons.checkCircle,
                              size: 12,
                              color: product.isBaseOutOfStock
                                  ? AppColors.error
                                  : product.isBaseLowStock
                                      ? AppColors.warning
                                      : AppColors.success,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Base: ${product.stock} ${product.unitType}',
                              style: AppTypography.productStock.copyWith(
                                color: product.isBaseOutOfStock
                                    ? AppColors.error
                                    : product.isBaseLowStock
                                        ? AppColors.warning
                                        : AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Total: $availableStock',
                              style: AppTypography.productStock.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        // Show variant stock issues if any
                        if (product.hasLowStockVariants || product.hasOutOfStockVariants)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              product.hasOutOfStockVariants
                                  ? 'Some variants out of stock'
                                  : 'Some variants low on stock',
                              style: AppTypography.caption.copyWith(
                                color: product.hasOutOfStockVariants
                                    ? AppColors.error
                                    : AppColors.warning,
                                fontSize: 10,
                              ),
                            ),
                          ),
                      ] else ...[
                        // Non‑variant: show available stock
                        Text(
                          'Stock: $availableStock',
                          style: AppTypography.productStock.copyWith(
                            color: (availableStock <= product.reorderLevel && availableStock > 0)
                                ? AppColors.warning
                                : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ],

                    const SizedBox(height: AppDimensions.sm),

                    // ─── Price & Action ─────────────────────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          '₱${product.price.toStringAsFixed(2)}',
                          style: AppTypography.productPrice.copyWith(
                            fontSize: priceFontSize,
                            color: isArchived
                                ? AppColors.textMuted
                                : !canInteract
                                    ? AppColors.textMuted
                                    : AppColors.primary,
                            decoration: isArchived ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        if (isArchived)
                          _buildStatusButton(
                            context,
                            'Archived',
                            AppColors.textMuted,
                            buttonHeight,
                          )
                        else if (!canInteract)
                          _buildStatusButton(
                            context,
                            'Out of Stock',
                            AppColors.error,
                            buttonHeight,
                          )
                        else if (isVariantProduct)
                          _buildActionButton(
                            context: context,
                            label: 'Select',
                            onPressed: () => _showVariantPicker(context, product),
                            height: buttonHeight,
                          )
                        else
                          _buildActionButton(
                            context: context,
                            label: 'Add',
                            onPressed: () {
                              context.read<CartProvider>().addItem(product);
                              _showCompactSnackbar(context, '${product.name} added');
                            },
                            height: buttonHeight,
                          ),
                      ],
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

  // ─── Helper methods ──────────────────────────────────────────────────

  void _showQuantityPicker(BuildContext context, Product product) {
    showDialog(
      context: context,
      builder: (_) => QuantityPicker(
        product: product,
        availableStock: availableStock,
      ),
    );
  }

  void _showVariantPicker(BuildContext context, Product product) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        elevation: AppDimensions.elevationHigh,
        child: VariantPicker(product: product),
      ),
    );
  }

  Widget _buildActionButton({
    required BuildContext context,
    required String label,
    required VoidCallback onPressed,
    required double height,
  }) {
    return SizedBox(
      height: height,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.md,
            vertical: AppDimensions.xxs,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
          ),
          elevation: AppDimensions.elevationNone,
          textStyle: AppTypography.labelSmall.copyWith(
            fontSize: ResponsiveValue<double>(
              smallMobile: 10,
              largeMobile: 10,
              tablet: 11,
              smallDesktop: 11,
              desktop: 11,
              ultraWide: 12,
            ).resolve(context),
            fontWeight: FontWeight.w600,
          ),
        ),
        child: Text(label),
      ),
    );
  }

  Widget _buildStatusButton(
    BuildContext context,
    String label,
    Color color,
    double height,
  ) {
    return SizedBox(
      height: height,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.md,
          vertical: AppDimensions.xxs,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Center(
          child: Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              fontSize: ResponsiveValue<double>(
                smallMobile: 10,
                largeMobile: 10,
                tablet: 11,
                smallDesktop: 11,
                desktop: 11,
                ultraWide: 12,
              ).resolve(context),
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ),
    );
  }

  void _showCompactSnackbar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Center(
          child: Container(
            width: ResponsiveValue<double>(
              smallMobile: 120,
              largeMobile: 140,
              tablet: 150,
              smallDesktop: 150,
              desktop: 150,
              ultraWide: 160,
            ).resolve(context),
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.sm,
              vertical: AppDimensions.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  message.contains('out of stock')
                      ? PhosphorIcons.warning
                      : PhosphorIcons.checkCircle,
                  color: Colors.white,
                  size: AppDimensions.iconSmall,
                ),
                const SizedBox(width: AppDimensions.xs),
                Flexible(
                  child: Text(
                    message,
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.only(
          top: AppDimensions.xl3,
          left: AppDimensions.md,
          right: AppDimensions.md,
        ),
        padding: EdgeInsets.zero,
        backgroundColor: message.contains('out of stock')
            ? AppColors.error.withValues(alpha: 0.9)
            : AppColors.primary.withValues(alpha: 0.9),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            ResponsiveValue<double>(
              smallMobile: AppDimensions.radiusMedium,
              largeMobile: AppDimensions.radiusLarge,
              tablet: AppDimensions.radiusLarge,
              smallDesktop: AppDimensions.radiusLarge,
              desktop: AppDimensions.radiusLarge,
              ultraWide: AppDimensions.radiusLarge,
            ).resolve(context),
          ),
        ),
        duration: const Duration(milliseconds: 900),
        elevation: AppDimensions.elevationNone,
      ),
    );
  }

  Widget _buildProductImage(BuildContext context) {
    final imageUrl = product.imageUrl;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      return Image.network(
        imageUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded /
                        loadingProgress.expectedTotalBytes!
                    : null,
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) =>
            _buildPlaceholder(context),
      );
    }
    return _buildPlaceholder(context);
  }

  Widget _buildPlaceholder(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: AppColors.surfaceAlt,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              PhosphorIcons.image,
              size: ResponsiveValue<double>(
                smallMobile: 24,
                largeMobile: 28,
                tablet: 32,
                smallDesktop: 32,
                desktop: 32,
                ultraWide: 36,
              ).resolve(context),
              color: AppColors.textMuted,
            ),
            const SizedBox(height: AppDimensions.xs),
            Text(
              'No image',
              style: AppTypography.caption.copyWith(
                color: AppColors.textMuted,
                fontSize: ResponsiveValue<double>(
                  smallMobile: 9,
                  largeMobile: 10,
                  tablet: 10,
                  smallDesktop: 10,
                  desktop: 10,
                  ultraWide: 11,
                ).resolve(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}