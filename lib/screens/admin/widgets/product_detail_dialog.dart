import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/models/product_variant.dart';

// Models
import '../../../models/product.dart';

// Theme
import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../theme/app_dimensions.dart';

class ProductDetailDialog extends StatelessWidget {
  final Product product;
  final VoidCallback? onEdit;

  const ProductDetailDialog({
    super.key,
    required this.product,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final hasVariants = product.hasVariants && product.variants.isNotEmpty;

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
      ),
      titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
      contentPadding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
      actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
      title: Row(
        children: [
          Icon(PhosphorIcons.eye, color: AppColors.primary),
          const SizedBox(width: AppDimensions.sm),
          Text('Product Details', style: AppTypography.headingMedium),
          const Spacer(),
          IconButton(
            icon: const Icon(PhosphorIcons.x, color: AppColors.textSecondary),
            onPressed: () => Navigator.pop(context),
            splashRadius: 20,
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // ─── Product Info (catalog + own inventory) ──────────
            _infoRow('Name', product.name),
            _infoRow('Barcode', product.barcode ?? '—'),
            _infoRow('Price', '₱${product.price.toStringAsFixed(2)}'), // own price
            _infoRow('Stock', product.stock.toString()),              // own stock
            _infoRow('Unit', product.unitType.toUpperCase()),
            _infoRow('Reorder Level', product.reorderLevel.toString()),
            _infoRow('Category', product.category ?? '—'),
            _infoRow('Supplier', product.supplierName ?? '—'),
            _infoRow('Has Variants', hasVariants ? 'Yes' : 'No'),
            
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),

            // ─── Variants Section ──────────────────────────────────
            if (hasVariants) ...[
              Text(
                'Variants (${product.variants.length})',
                style: AppTypography.labelLarge.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              ...product.variants.map((variant) => _buildVariantCard(variant)),
            ] else ...[
              Text(
                'No variants',
                style: AppTypography.bodyMedium.copyWith(color: AppColors.textMuted),
              ),
            ],
          ],
        ),
      ),
      actions: [
        if (onEdit != null)
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              onEdit!();
            },
            icon: const Icon(PhosphorIcons.pencil, size: AppDimensions.iconSmall),
            label: const Text('Edit Product'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
              ),
            ),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
          child: const Text('Close'),
        ),
      ],
    );
  }

  // ─── Helper: Info Row ──────────────────────────────────────────
  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: AppTypography.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Helper: Variant Card ──────────────────────────────────────
  Widget _buildVariantCard(ProductVariant variant) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: AppDimensions.sm),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
        side: BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    variant.variantName,
                    style: AppTypography.bodyMedium.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                if (variant.isDefault)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                    ),
                    child: Text(
                      'Default',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            _variantInfoRow('SKU', variant.sku ?? '—'),
            _variantInfoRow('Barcode', variant.barcode ?? '—'),
            _variantInfoRow('Price', '₱${variant.price.toStringAsFixed(2)}'),
            _variantInfoRow('Stock', variant.stock.toString()),
            _variantInfoRow('Unit', variant.unitType.toUpperCase()),
            _variantInfoRow('Reorder Level', variant.reorderLevel.toString()),
          ],
        ),
      ),
    );
  }

  Widget _variantInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: AppTypography.bodySmall.copyWith(
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}