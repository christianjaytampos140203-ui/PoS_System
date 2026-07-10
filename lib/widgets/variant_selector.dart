import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:provider/provider.dart';
import '../models/product.dart';
import '../models/product_variant.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/app_dimensions.dart';
import '../providers/cart_provider.dart';

class VariantSelector extends StatelessWidget {
  final Product product;

  const VariantSelector({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < 500;
    final horizontalPadding = isSmall ? AppDimensions.md : AppDimensions.lg;
    final verticalPadding = isSmall ? AppDimensions.md : AppDimensions.lg;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: verticalPadding,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusXLarge),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ─── Header ──────────────────────────────────────────────
          Row(
            children: [
              // Product thumbnail
              ClipRRect(
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                child: product.imageUrl != null && product.imageUrl!.isNotEmpty
                    ? Image.network(
                        product.imageUrl!,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _buildPlaceholder(48),
                      )
                    : _buildPlaceholder(48),
              ),
              const SizedBox(width: AppDimensions.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: AppTypography.headingSmall.copyWith(
                        fontSize: isSmall ? 16 : 18,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${product.variants.length} variants available',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              // Close button
              Container(
                decoration: BoxDecoration(
                  color: AppColors.borderLight,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(PhosphorIcons.x, size: 18, color: AppColors.textSecondary),
                  onPressed: () => Navigator.pop(context),
                  splashRadius: 18,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.md),

          // ─── Title ────────────────────────────────────────────────
          Text(
            'Select a variant',
            style: AppTypography.labelLarge.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppDimensions.md),

          // ─── Variant List ────────────────────────────────────────
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const BouncingScrollPhysics(),
              itemCount: product.variants.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
              itemBuilder: (context, index) {
                final variant = product.variants[index];
                return _buildVariantTile(context, variant, isSmall);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVariantTile(BuildContext context, ProductVariant variant, bool isSmall) {
    final isInStock = variant.stock > 0;
    final isDefault = variant.isDefault;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        side: BorderSide(
          color: isDefault ? AppColors.primary.withValues(alpha: 0.3) : AppColors.border,
          width: isDefault ? 1.5 : 1,
        ),
      ),
      color: isDefault ? AppColors.primary.withValues(alpha: 0.04) : AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.md,
          vertical: AppDimensions.sm,
        ),
        child: Row(
          children: [
            // ─── Variant info ──────────────────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          variant.variantName,
                          style: AppTypography.bodyMedium.copyWith(
                            fontWeight: isDefault ? FontWeight.w600 : FontWeight.w500,
                            fontSize: isSmall ? 13 : 14,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (isDefault)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                          ),
                          child: Text(
                            'Default',
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                              fontSize: 9,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        '₱${variant.price.toStringAsFixed(2)}',
                        style: AppTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                          fontSize: isSmall ? 13 : 14,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      Text(
                        '·',
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      Text(
                        'Stock: ${variant.stock}',
                        style: AppTypography.bodySmall.copyWith(
                          color: isInStock ? AppColors.textSecondary : AppColors.error,
                          fontWeight: isInStock ? FontWeight.w400 : FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      Text(
                        '·',
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      Text(
                        variant.unitType.toUpperCase(),
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ─── Add button ──────────────────────────────────────
            if (isInStock)
              ElevatedButton.icon(
                onPressed: () {
                  // Add variant to cart
                  final variantProduct = Product(
                    id: product.id,
                    name: '${product.name} (${variant.variantName})',
                    barcode: variant.barcode,
                    price: variant.price,
                    stock: variant.stock,
                    unitType: variant.unitType,
                    reorderLevel: variant.reorderLevel,
                    category: product.category,
                    imageUrl: product.imageUrl,
                    isArchived: false,
                    supplierId: product.supplierId,
                    supplierName: product.supplierName,
                    hasVariants: false,
                    variants: [],
                    createdAt: product.createdAt,
                    updatedAt: product.updatedAt,
                  );
                  context.read<CartProvider>().addItem(variantProduct);
                  Navigator.pop(context);
                  _showSmallSnackbar(context, '${variantProduct.name} added');
                },
                icon: const Icon(PhosphorIcons.plus, size: 16),
                label: Text(
                  'Add',
                  style: AppTypography.labelSmall.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.md,
                    vertical: AppDimensions.xs,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
                  ),
                  elevation: 0,
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.md,
                  vertical: AppDimensions.xs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
                  border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
                ),
                child: Text(
                  'Out of Stock',
                  style: AppTypography.labelSmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.error,
                    fontSize: 11,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ─── Placeholder ──────────────────────────────────────────────────
  Widget _buildPlaceholder(double size) {
    return Container(
      width: size,
      height: size,
      color: AppColors.borderLight,
      child: Icon(
        PhosphorIcons.image,
        color: AppColors.textMuted,
        size: size * 0.5,
      ),
    );
  }

  // ─── Small Snackbar (top, compact) ─────────────────────────────
  void _showSmallSnackbar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Center(
          child: Container(
            width: 160,
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.sm,
              vertical: AppDimensions.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  PhosphorIcons.checkCircle,
                  color: Colors.white,
                  size: 14,
                ),
                const SizedBox(width: 4),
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
        margin: const EdgeInsets.only(top: 80, left: 16, right: 16),
        padding: EdgeInsets.zero,
        backgroundColor: AppColors.primary.withValues(alpha: 0.9),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        duration: const Duration(milliseconds: 800),
        elevation: 0,
      ),
    );
  }
}