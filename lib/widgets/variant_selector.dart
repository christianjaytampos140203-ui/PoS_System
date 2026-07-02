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
    return Container(
      padding: const EdgeInsets.all(AppDimensions.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (product.imageUrl != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                  child: Image.network(product.imageUrl!, width: 48, height: 48, fit: BoxFit.cover),
                ),
              const SizedBox(width: AppDimensions.md),
              Expanded(
                child: Text(
                  product.name,
                  style: AppTypography.headingSmall,
                ),
              ),
              IconButton(
                icon: const Icon(PhosphorIcons.x, color: AppColors.textSecondary),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.md),
          Text(
            'Select a variant',
            style: AppTypography.labelLarge.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppDimensions.md),
          ...product.variants.map((variant) {
            return _buildVariantTile(context, variant);
          }),
        ],
      ),
    );
  }

  Widget _buildVariantTile(BuildContext context, ProductVariant variant) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: AppDimensions.sm),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        side: BorderSide(color: AppColors.border),
      ),
      child: ListTile(
        title: Text(variant.variantName, style: AppTypography.bodyMedium.copyWith(fontWeight: FontWeight.w500)),
        subtitle: Text(
          '₱${variant.price.toStringAsFixed(2)}  |  Stock: ${variant.stock}  |  Unit: ${variant.unitType.toUpperCase()}',
          style: AppTypography.bodySmall,
        ),
        trailing: variant.stock > 0
            ? ElevatedButton.icon(
                onPressed: () {
                  // Add this variant to cart
                  // We need to create a temporary product with the variant's price/unit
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
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${variantProduct.name} added to cart'),
                      duration: const Duration(milliseconds: 800),
                      backgroundColor: AppColors.primary.withValues(alpha: 0.9),
                    ),
                  );
                },
                icon: const Icon(PhosphorIcons.plus, size: 16),
                label: const Text('Add'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: AppDimensions.md),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimensions.radiusSmall)),
                ),
              )
            : OutlinedButton(
                onPressed: null,
                child: Text('Out of Stock', style: AppTypography.bodySmall.copyWith(color: AppColors.textMuted)),
              ),
      ),
    );
  }
}