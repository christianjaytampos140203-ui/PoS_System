import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

// Theme
import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../theme/app_dimensions.dart';

// Models & Providers
import '../../../models/product.dart';
import '../../../providers/cart_provider.dart';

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

    String stockLabel;
    Color stockColor;
    if (!canInteract) {
      stockLabel = 'Out of Stock';
      stockColor = AppColors.error;
    } else if (isVariantProduct) {
      stockLabel = '${activeVariants.length} variants';
      stockColor = AppColors.primary;
    } else if (isLowStock) {
      stockLabel = 'Low Stock ($availableStock left)';
      stockColor = AppColors.warning;
    } else {
      stockLabel = 'In Stock ($availableStock)';
      stockColor = AppColors.success;
    }

    return MouseRegion(
      cursor: canInteract ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: canInteract
            ? () {
                if (isVariantProduct) {
                  _showVariantPicker(context, product);
                } else {
                  context.read<CartProvider>().addItem(product);
                  _showCompactSnackbar(context, '${product.name} added');
                }
              }
            : null,
        child: Card(
          elevation: 1,
          shadowColor: AppColors.cardShadow.withValues(alpha: 0.06),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
            side: BorderSide(
              color: !canInteract
                  ? AppColors.border
                  : AppColors.border.withValues(alpha: 0.4),
              width: !canInteract ? 1.5 : 1,
            ),
          ),
          color: !canInteract
              ? AppColors.surface.withValues(alpha: 0.6)
              : AppColors.surface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              // ─── Image ──────────────────────────────────────────────
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppDimensions.radiusMedium),
                ),
                child: AspectRatio(
                  aspectRatio: 1.4 / 1,
                  child: _buildProductImage(),
                ),
              ),
              // ─── Details ───────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.md,
                  AppDimensions.sm,
                  AppDimensions.md,
                  AppDimensions.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            product.name,
                            style: AppTypography.bodyMedium.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: !canInteract
                                  ? AppColors.textMuted
                                  : AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isVariantProduct)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'VARIANTS',
                              style: AppTypography.labelSmall.copyWith(
                                fontSize: 8,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (product.category != null && product.category!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        product.category!,
                        style: AppTypography.caption.copyWith(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 4),
                    // Stock Indicator
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          margin: const EdgeInsets.only(right: 4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: !canInteract
                                ? AppColors.error
                                : isVariantProduct
                                    ? AppColors.primary
                                    : isLowStock
                                        ? AppColors.warning
                                        : AppColors.success,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            stockLabel,
                            style: AppTypography.caption.copyWith(
                              fontSize: 11,
                              fontWeight: !canInteract || isVariantProduct || isLowStock
                                  ? FontWeight.w500
                                  : FontWeight.normal,
                              color: stockColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    // Price & Action Button
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '₱${product.price.toStringAsFixed(2)}',
                          style: AppTypography.headingSmall.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: !canInteract
                                ? AppColors.textMuted
                                : AppColors.primary,
                          ),
                        ),
                        SizedBox(
                          height: 26,
                          child: OutlinedButton(
                            onPressed: canInteract
                                ? isVariantProduct
                                    ? () => _showVariantPicker(context, product)
                                    : () {
                                        context.read<CartProvider>().addItem(product);
                                        _showCompactSnackbar(context, '${product.name} added');
                                      }
                                : null,
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(
                                color: canInteract
                                    ? (isVariantProduct
                                        ? AppColors.primary
                                        : AppColors.primary.withValues(alpha: 0.25))
                                    : AppColors.border,
                                width: canInteract && isVariantProduct ? 1.5 : 1.2,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppDimensions.md,
                              ),
                              foregroundColor: canInteract
                                  ? AppColors.primary
                                  : AppColors.textMuted,
                            ),
                            child: Text(
                              !canInteract
                                  ? 'Out'
                                  : isVariantProduct
                                      ? 'Select'
                                      : 'Add',
                              style: AppTypography.labelSmall.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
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

  void _showVariantPicker(BuildContext context, Product product) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        child: _VariantPickerDialog(product: product),
      ),
    );
  }

  void _showCompactSnackbar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Center(
          child: Container(
            width: 180,
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.md,
              vertical: AppDimensions.sm,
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
                const SizedBox(width: AppDimensions.sm),
                Flexible(
                  child: Text(
                    message,
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: 13,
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
        margin: const EdgeInsets.only(bottom: 80, left: 16, right: 16),
        padding: EdgeInsets.zero,
        backgroundColor: message.contains('out of stock')
            ? AppColors.error.withValues(alpha: 0.9)
            : AppColors.primary.withValues(alpha: 0.9),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        duration: const Duration(milliseconds: 900),
        elevation: 0,
      ),
    );
  }

  Widget _buildProductImage() {
    final imageUrl = product.imageUrl;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      return Image.network(
        imageUrl,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                    : null,
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
      );
    }
    return _buildPlaceholder();
  }

  Widget _buildPlaceholder() {
    return Container(
      color: AppColors.borderLight,
      child: Center(
        child: Icon(
          PhosphorIcons.image,
          size: AppDimensions.iconLarge,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────
// Variant Picker Dialog
// ──────────────────────────────────────────────────────────────────────
class _VariantPickerDialog extends StatelessWidget {
  final Product product;

  const _VariantPickerDialog({required this.product});

  @override
  Widget build(BuildContext context) {
    final cartProvider = context.watch<CartProvider>();
    final baseStock = product.stock;
    final baseAvailable = cartProvider.getAvailableStock(product, variant: null);
    final activeVariants = product.activeVariants;

    int totalInCart = 0;
    for (final item in cartProvider.items) {
      if (item.product.id == product.id) {
        totalInCart += item.quantity;
      }
    }

    return Container(
      width: 420,
      constraints: const BoxConstraints(maxHeight: 520),
      padding: const EdgeInsets.all(AppDimensions.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // ─── Product header ────────────────────────────────────────
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: product.imageUrl != null && product.imageUrl!.isNotEmpty
                    ? Image.network(
                        product.imageUrl!,
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _placeholder(56),
                      )
                    : _placeholder(56),
              ),
              const SizedBox(width: AppDimensions.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: AppTypography.headingSmall.copyWith(fontSize: 18),
                    ),
                    if (product.category != null)
                      Text(
                        product.category!,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    Text(
                      'Total Stock: ${product.totalStock}',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    if (activeVariants.isNotEmpty)
                      Text(
                        '${activeVariants.length} active variant${activeVariants.length > 1 ? 's' : ''}',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    if (totalInCart > 0)
                      Text(
                        '$totalInCart in cart',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.success,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(PhosphorIcons.x, size: 20),
                onPressed: () => Navigator.pop(context),
                color: AppColors.textMuted,
              ),
            ],
          ),
          const Divider(height: AppDimensions.lg),
          // ─── Base product option ────────────────────────────────────
          Text('Base Product', style: AppTypography.headingSmall),
          const SizedBox(height: AppDimensions.xs),
          _buildOptionTile(
            context: context,
            cartProvider: cartProvider,
            title: product.name,
            price: product.price,
            stock: baseStock,
            available: baseAvailable,
            isBase: true,
            imageUrl: product.imageUrl,
            onAdd: () {
              cartProvider.addItem(product, variant: null);
              _showCompactSnackbar(context, '${product.name} added to cart');
            },
          ),
          if (activeVariants.isNotEmpty) ...[
            const SizedBox(height: AppDimensions.md),
            const Divider(height: 1),
            const SizedBox(height: AppDimensions.md),
            // ─── Variant list ──────────────────────────────────────────
            Text('Variants', style: AppTypography.headingSmall),
            const SizedBox(height: AppDimensions.sm),
            Expanded(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: activeVariants.length,
                separatorBuilder: (_, _) => const Divider(height: 8),
                itemBuilder: (context, index) {
                  final variant = activeVariants[index];
                  final available = cartProvider.getAvailableStock(product, variant: variant);
                  return _buildOptionTile(
                    context: context,
                    cartProvider: cartProvider,
                    title: variant.variantName,
                    price: variant.price,
                    stock: variant.stock,
                    available: available,
                    isBase: false,
                    isDefault: variant.isDefault,
                    imageUrl: variant.imageUrl,
                    onAdd: () {
                      cartProvider.addItem(product, variant: variant);
                      _showCompactSnackbar(context, '${variant.variantName} added to cart');
                    },
                  );
                },
              ),
            ),
          ] else if (baseStock == 0) ...[
            const SizedBox(height: AppDimensions.md),
            Container(
              padding: const EdgeInsets.all(AppDimensions.md),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(PhosphorIcons.warning, color: AppColors.warning, size: 20),
                  const SizedBox(width: AppDimensions.sm),
                  Expanded(
                    child: Text(
                      'No active variants available and base product is out of stock.',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppDimensions.sm),
          Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                  ),
                  child: const Text('Close'),
                ),
                const SizedBox(width: AppDimensions.md),
                if (totalInCart > 0)
                  ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(PhosphorIcons.check, size: 16),
                    label: Text('Done ($totalInCart items)'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusMedium,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionTile({
    required BuildContext context,
    required CartProvider cartProvider,
    required String title,
    required double price,
    required int stock,
    required int available,
    required bool isBase,
    bool isDefault = false,
    String? imageUrl,
    required VoidCallback onAdd,
  }) {
    final isOutOfStock = available <= 0;

    // ─── Build leading widget ──────────────────────────────────
    Widget leading;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      leading = ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Image.network(
            imageUrl,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return Container(
                width: 40,
                height: 40,
                color: AppColors.borderLight,
                child: const Center(
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              );
            },
            errorBuilder: (context, error, stackTrace) {
              return Container(
                width: 40,
                height: 40,
                color: AppColors.borderLight,
                child: Icon(
                  PhosphorIcons.image,
                  size: 20,
                  color: AppColors.error.withValues(alpha: 0.5),
                ),
              );
            },
          ),
        ),
      );
    } else {
      leading = _defaultAvatar(title, isBase, isDefault);
    }

    return ListTile(
      leading: leading,
      title: Row(
        children: [
          Flexible(
            child: Text(
              title,
              style: AppTypography.bodyMedium.copyWith(
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (isBase)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Base',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 9,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          if (isDefault && !isBase)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Default',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 9,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
      subtitle: Text(
        '₱${price.toStringAsFixed(2)}  •  Stock: $available',
        style: AppTypography.bodySmall,
      ),
      trailing: ElevatedButton(
        onPressed: isOutOfStock
            ? null
            : () {
                onAdd();
              },
        style: ElevatedButton.styleFrom(
          backgroundColor: isOutOfStock ? AppColors.border : AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(60, 32),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
          ),
        ),
        child: Text(isOutOfStock ? 'Out' : 'Add'),
      ),
    );
  }

  Widget _defaultAvatar(String title, bool isBase, bool isDefault) {
    return CircleAvatar(
      radius: 20,
      backgroundColor: isBase
          ? AppColors.primary
          : isDefault
              ? AppColors.primary
              : AppColors.borderLight,
      child: Text(
        title.substring(0, 1).toUpperCase(),
        style: TextStyle(
          color: isBase || isDefault ? Colors.white : AppColors.textSecondary,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _placeholder(double size) {
    return Container(
      width: size,
      height: size,
      color: AppColors.borderLight,
      child: const Icon(PhosphorIcons.image, color: AppColors.textMuted),
    );
  }

  void _showCompactSnackbar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Center(
          child: Container(
            width: 180,
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.md,
              vertical: AppDimensions.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  PhosphorIcons.checkCircle,
                  color: Colors.white,
                  size: AppDimensions.iconSmall,
                ),
                const SizedBox(width: AppDimensions.sm),
                Flexible(
                  child: Text(
                    message,
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: 13,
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
        margin: const EdgeInsets.only(bottom: 80, left: 16, right: 16),
        padding: EdgeInsets.zero,
        backgroundColor: AppColors.primary.withValues(alpha: 0.9),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        duration: const Duration(milliseconds: 900),
        elevation: 0,
      ),
    );
  }
}