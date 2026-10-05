import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/models/product.dart';
import 'package:retail_pos/models/product_variant.dart';
import 'package:retail_pos/providers/category_provider.dart';
import 'package:retail_pos/providers/supplier_provider.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

// Models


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
    final categoryProvider = Provider.of<CategoryProvider>(context);
    final supplierProvider = Provider.of<SupplierProvider>(context);

    // Determine archived status
    final isCategoryArchived = _isCategoryArchived(categoryProvider);
    final isSupplierArchived = _isSupplierArchived(supplierProvider);

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
      ),
      elevation: AppDimensions.elevationHigh,
      backgroundColor: AppColors.surface,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 600,
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ─── Header ──────────────────────────────────────────────
            _buildHeader(context, isCategoryArchived, isSupplierArchived),
            // ─── Body ──────────────────────────────────────────────────
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.lg,
                  vertical: AppDimensions.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoSection(isCategoryArchived, isSupplierArchived),
                    const SizedBox(height: AppDimensions.md),
                    const Divider(color: AppColors.border),
                    const SizedBox(height: AppDimensions.md),
                    _buildVariantSection(hasVariants),
                  ],
                ),
              ),
            ),
            // ─── Actions ──────────────────────────────────────────────
            _buildActions(context),
          ],
        ),
      ),
    );
  }

  // ─── Helpers to check archived status ─────────────────────────────
  bool _isCategoryArchived(CategoryProvider provider) {
    if (product.category == null || product.category!.isEmpty) return false;
    try {
      final cat = provider.categories.firstWhere((c) => c.name == product.category);
      return cat.isArchived;
    } catch (_) {
      return false;
    }
  }

  bool _isSupplierArchived(SupplierProvider provider) {
    if (product.supplierName == null || product.supplierName!.isEmpty) return false;
    try {
      final sup = provider.suppliers.firstWhere((s) => s.name == product.supplierName);
      return sup.isArchived;
    } catch (_) {
      return false;
    }
  }

  // ─── Header Widget ──────────────────────────────────────────────────
  Widget _buildHeader(BuildContext context, bool isCategoryArchived, bool isSupplierArchived) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.md),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusXLarge)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Colors.white24,
              shape: BoxShape.circle,
            ),
            child: Icon(
              PhosphorIcons.eye,
              color: Colors.white,
              size: AppDimensions.iconMedium,
            ),
          ),
          const SizedBox(width: AppDimensions.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Product Details',
                  style: AppTypography.headingMedium.copyWith(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (product.isArchived)
                  Text(
                    'This product is archived',
                    style: AppTypography.caption.copyWith(
                      color: Colors.white70,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ),
          if (product.isArchived)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
              ),
              child: Text(
                'Archived',
                style: AppTypography.labelSmall.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 11,
                ),
              ),
            ),
          IconButton(
            icon: const Icon(PhosphorIcons.x, color: Colors.white70),
            onPressed: () => Navigator.pop(context),
            splashRadius: 20,
          ),
        ],
      ),
    );
  }

  // ─── Info Section ──────────────────────────────────────────────────
  Widget _buildInfoSection(bool isCategoryArchived, bool isSupplierArchived) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'General Information',
          style: AppTypography.labelLarge.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: AppDimensions.sm),
        Container(
          padding: const EdgeInsets.all(AppDimensions.sm),
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
          ),
          child: Column(
            children: [
              _buildInfoRow('Name', product.name),
              _buildInfoRow('Barcode', product.barcode ?? '—'),
              _buildInfoRow('Price', '₱${product.price.toStringAsFixed(2)}'),
              _buildInfoRow('Stock', product.stock.toString()),
              _buildInfoRow('Unit', product.unitType.toUpperCase()),
              _buildInfoRow('Reorder Level', product.reorderLevel.toString()),
              _buildInfoRow(
                'Category',
                product.category ?? '—',
                isArchived: isCategoryArchived,
              ),
              _buildInfoRow(
                'Supplier',
                product.supplierName ?? '—',
                isArchived: isSupplierArchived,
              ),
              _buildInfoRow('Has Variants', product.variants.isNotEmpty ? 'Yes' : 'No'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value, {bool isArchived = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              '$label:',
              style: AppTypography.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.bodyMedium.copyWith(
                color: isArchived ? Colors.grey.shade600 : AppColors.textPrimary,
                fontSize: 13,
                decoration: isArchived ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Variant Section ───────────────────────────────────────────────
  Widget _buildVariantSection(bool hasVariants) {
    if (!hasVariants) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppDimensions.md),
          child: Text(
            'No variants available',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ),
      );
    }

    final activeVariants = product.variants.where((v) => !v.isArchived).length;
    final archivedVariants = product.variants.length - activeVariants;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              PhosphorIcons.cube,
              size: AppDimensions.iconSmall,
              color: AppColors.primary,
            ),
            const SizedBox(width: AppDimensions.sm),
            Text(
              'Variants (${product.variants.length})',
              style: AppTypography.labelLarge.copyWith(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
              ),
              child: Text(
                '$activeVariants active',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.success,
                  fontWeight: FontWeight.w600,
                  fontSize: 10,
                ),
              ),
            ),
            if (archivedVariants > 0) ...[
              const SizedBox(width: AppDimensions.xs),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                ),
                child: Text(
                  '$archivedVariants archived',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.error,
                    fontWeight: FontWeight.w600,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppDimensions.sm),
        ...product.variants.map((variant) => _buildVariantCard(variant)),
      ],
    );
  }

  Widget _buildVariantCard(ProductVariant variant) {
    final isArchived = variant.isArchived;
    return Card(
      elevation: AppDimensions.elevationLow,
      margin: const EdgeInsets.only(bottom: AppDimensions.xs),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        side: BorderSide(
          color: isArchived ? Colors.grey.shade300 : AppColors.border,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Text(
                        variant.variantName,
                        style: AppTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          color: isArchived ? Colors.grey.shade600 : AppColors.textPrimary,
                          decoration: isArchived ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      if (isArchived) ...[
                        const SizedBox(width: AppDimensions.xs),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                          ),
                          child: Text(
                            'Archived',
                            style: AppTypography.labelSmall.copyWith(
                              color: Colors.grey.shade700,
                              fontWeight: FontWeight.w600,
                              fontSize: 9,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (variant.isDefault)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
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
            const SizedBox(height: 4),
            Wrap(
              spacing: AppDimensions.xs,
              runSpacing: 2,
              children: [
                _buildVariantChip('SKU', variant.sku ?? '—'),
                _buildVariantChip('Barcode', variant.barcode ?? '—'),
                _buildVariantChip('Price', '₱${variant.price.toStringAsFixed(2)}'),
                _buildVariantChip('Stock', variant.stock.toString()),
                _buildVariantChip('Unit', variant.unitType.toUpperCase()),
                _buildVariantChip('Reorder', variant.reorderLevel.toString()),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVariantChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.borderLight,
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: AppTypography.caption.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
              fontSize: 10,
            ),
          ),
          Text(
            value,
            style: AppTypography.caption.copyWith(
              color: AppColors.textPrimary,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Actions ────────────────────────────────────────────────────────
  Widget _buildActions(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(AppDimensions.lg, AppDimensions.sm, AppDimensions.lg, AppDimensions.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(AppDimensions.radiusXLarge)),
        border: Border(
          top: BorderSide(color: AppColors.border.withValues(alpha: 0.3)),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
              ),
            ),
            child: const Text('Close'),
          ),
          const SizedBox(width: AppDimensions.sm),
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
                elevation: AppDimensions.elevationLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                ),
              ),
            ),
        ],
      ),
    );
  }
}