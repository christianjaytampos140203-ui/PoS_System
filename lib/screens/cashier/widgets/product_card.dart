// lib/screens/cashier/widgets/product_card.dart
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
    final isArchived = product.isArchived;

    // ─── Stock Label ──────────────────────────────────────────────────
    String stockLabel;
    Color stockColor;
    if (isArchived) {
      stockLabel = 'Archived';
      stockColor = AppColors.textMuted;
    } else if (!canInteract) {
      stockLabel = 'Out of Stock';
      stockColor = AppColors.error;
    } else if (isVariantProduct) {
      if (!hasBaseStock && hasActiveVariants) {
        stockLabel = 'Base out of stock, variants available';
        stockColor = AppColors.warning;
      } else {
        stockLabel = '${activeVariants.length} variant${activeVariants.length > 1 ? 's' : ''}';
        stockColor = AppColors.primary;
      }
    } else if (isLowStock) {
      stockLabel = 'Low Stock ($availableStock left)';
      stockColor = AppColors.warning;
    } else {
      stockLabel = 'In Stock ($availableStock)';
      stockColor = AppColors.success;
    }

    // ─── Button Logic ──────────────────────────────────────────────────
    String buttonLabel = 'Add';
    VoidCallback? buttonAction;
    if (isArchived) {
      buttonLabel = 'Archived';
    } else if (!canInteract) {
      buttonLabel = 'Out';
    } else if (isVariantProduct) {
      buttonLabel = 'Select';
      buttonAction = () => _showVariantPicker(context, product);
    } else {
      buttonAction = () {
        context.read<CartProvider>().addItem(product);
        _showCompactSnackbar(context, '${product.name} added');
      };
    }

    return MouseRegion(
      cursor: canInteract && !isArchived ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: canInteract && !isArchived
            ? () {
                if (isVariantProduct) {
                  _showVariantPicker(context, product);
                } else {
                  // ─── NEW: Open quantity picker instead of adding one ──
                  _showQuantityPicker(context, product);
                }
              }
            : null,
        child: Card(
          elevation: AppDimensions.elevationLow,
          shadowColor: AppColors.cardShadow.withValues(alpha: 0.06),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
            side: BorderSide(
              color: isArchived
                  ? AppColors.border
                  : !canInteract
                      ? AppColors.border
                      : AppColors.border.withValues(alpha: 0.4),
              width: isArchived ? 1.5 : 1,
            ),
          ),
          color: isArchived
              ? AppColors.surface.withValues(alpha: 0.5)
              : !canInteract
                  ? AppColors.surface.withValues(alpha: 0.6)
                  : AppColors.surface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              // ─── Image ──────────────────────────────────────────────
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppDimensions.radiusMedium - 1),
                    ),
                    child: AspectRatio(
                      aspectRatio: 1.4 / 1,
                      child: _buildProductImage(),
                    ),
                  ),
                  if (isArchived)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade800.withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              PhosphorIcons.archive,
                              size: 12,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Archived',
                              style: AppTypography.labelSmall.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 9,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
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
                    // ─── Name & Variant Badge ──────────────────────
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            product.name,
                            style: AppTypography.bodyMedium.copyWith(
                              fontSize: 14,
                              fontWeight: isArchived ? FontWeight.w400 : FontWeight.w600,
                              color: isArchived
                                  ? AppColors.textMuted
                                  : !canInteract
                                      ? AppColors.textMuted
                                      : AppColors.textPrimary,
                              decoration: isArchived ? TextDecoration.lineThrough : null,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isVariantProduct && !isArchived)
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
                    // ─── Category ────────────────────────────────────
                    if (product.category != null && product.category!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        product.category!,
                        style: AppTypography.caption.copyWith(
                          fontSize: 11,
                          color: isArchived ? AppColors.textMuted : AppColors.textSecondary,
                          decoration: isArchived ? TextDecoration.lineThrough : null,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 4),
                    // ─── Stock Indicator ─────────────────────────────
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          margin: const EdgeInsets.only(right: 4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isArchived
                                ? AppColors.textMuted
                                : !canInteract
                                    ? AppColors.error
                                    : isVariantProduct
                                        ? (hasBaseStock ? AppColors.primary : AppColors.warning)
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
                              fontWeight: isArchived
                                  ? FontWeight.normal
                                  : !canInteract || isVariantProduct || isLowStock
                                      ? FontWeight.w500
                                      : FontWeight.normal,
                              color: isArchived ? AppColors.textMuted : stockColor,
                              decoration: isArchived ? TextDecoration.lineThrough : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    // ─── Price & Action Button ──────────────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '₱${product.price.toStringAsFixed(2)}',
                          style: AppTypography.headingSmall.copyWith(
                            fontSize: 16,
                            fontWeight: isArchived ? FontWeight.w400 : FontWeight.bold,
                            color: isArchived
                                ? AppColors.textMuted
                                : !canInteract
                                    ? AppColors.textMuted
                                    : AppColors.primary,
                            decoration: isArchived ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        // ─── Action Button ────────────────────────────
                        if (isArchived)
                          _buildStatusButton('Archived', Colors.grey.shade500)
                        else if (!canInteract)
                          _buildStatusButton('Out of Stock', AppColors.error)
                        else if (isVariantProduct)
                          _buildActionButton(
                            label: 'Select',
                            isVariant: true,
                            onPressed: () => _showVariantPicker(context, product),
                          )
                        else
                          _buildActionButton(
                            label: 'Add',
                            isVariant: false,
                            onPressed: () {
                              context.read<CartProvider>().addItem(product);
                              _showCompactSnackbar(context, '${product.name} added');
                            },
                          ),
                      ],
                    ),
                    // ─── NEW: Tap hint (optional) ─────────────────────
                    if (!isArchived && canInteract && !isVariantProduct)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          'Tap card for quantity',
                          style: AppTypography.caption.copyWith(
                            fontSize: 8,
                            color: AppColors.textMuted,
                          ),
                        ),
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

  // ─── Show Quantity Picker ────────────────────────────────────────────
  void _showQuantityPicker(BuildContext context, Product product) {
    showDialog(
      context: context,
      builder: (_) => _QuantityPickerDialog(
        product: product,
        availableStock: availableStock,
      ),
    );
  }

  // ─── Action Button ────────────────────────────────────────────────
  Widget _buildActionButton({
    required String label,
    required bool isVariant,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      height: 30,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: AppDimensions.md, vertical: 4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
          ),
          elevation: 0,
          textStyle: AppTypography.labelSmall.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
        child: Text(label),
      ),
    );
  }

  // ─── Status Button (non-interactive) ─────────────────────────────
  Widget _buildStatusButton(String label, Color color) {
    return SizedBox(
      height: 30,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.md, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Center(
          child: Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
              letterSpacing: 0.2,
            ),
          ),
        ),
      ),
    );
  }

  // ─── Variant Picker ──────────────────────────────────────────────────
  void _showVariantPicker(BuildContext context, Product product) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
        ),
        elevation: AppDimensions.elevationHigh,
        child: _VariantPickerDialog(product: product),
      ),
    );
  }

  // ─── Snackbar ───────────────────────────────────────────────────────
  void _showCompactSnackbar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Center(
          child: Container(
            width: 150,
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

  // ─── Product Image ─────────────────────────────────────────────────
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
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              PhosphorIcons.image,
              size: AppDimensions.iconLarge,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 4),
            Text(
              'No image',
              style: AppTypography.caption.copyWith(
                color: AppColors.textMuted,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────
// Quantity Picker Dialog
// ──────────────────────────────────────────────────────────────────────
class _QuantityPickerDialog extends StatefulWidget {
  final Product product;
  final int availableStock;

  const _QuantityPickerDialog({
    required this.product,
    required this.availableStock,
  });

  @override
  State<_QuantityPickerDialog> createState() => _QuantityPickerDialogState();
}

class _QuantityPickerDialogState extends State<_QuantityPickerDialog> {
  String _quantityText = '0';

  void _appendDigit(String digit) {
    if (_quantityText == '0') {
      setState(() {
        _quantityText = digit;
      });
    } else {
      setState(() {
        _quantityText += digit;
      });
    }
  }

  void _backspace() {
    if (_quantityText.isNotEmpty) {
      setState(() {
        _quantityText = _quantityText.substring(0, _quantityText.length - 1);
        if (_quantityText.isEmpty) _quantityText = '0';
      });
    }
  }

  void _clear() {
    setState(() {
      _quantityText = '0';
    });
  }

  int get quantity => int.tryParse(_quantityText) ?? 0;

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 500;
    final dialogWidth = isMobile ? double.infinity : 320.0;
    final maxQuantity = widget.availableStock;
    final canConfirm = quantity > 0 && quantity <= maxQuantity;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
      ),
      elevation: AppDimensions.elevationHigh,
      insetPadding: const EdgeInsets.all(AppDimensions.md),
      child: Container(
        width: dialogWidth,
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Product Info ──────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.product.name,
                        style: AppTypography.headingMedium.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Available: ${widget.availableStock}',
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(PhosphorIcons.x, size: 20),
                  onPressed: () => Navigator.pop(context),
                  color: AppColors.textMuted,
                  splashRadius: 20,
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.md),
            // ─── Quantity Display ──────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: AppDimensions.md),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                border: Border.all(
                  color: AppColors.border,
                  width: 1,
                ),
              ),
              child: Center(
                child: Text(
                  _quantityText,
                  style: AppTypography.displayLarge.copyWith(
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                    color: quantity > 0 ? AppColors.primary : AppColors.textMuted,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            // ─── Keypad ─────────────────────────────────────────────
            Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildKey('1'),
                    _buildKey('2'),
                    _buildKey('3'),
                  ],
                ),
                const SizedBox(height: AppDimensions.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildKey('4'),
                    _buildKey('5'),
                    _buildKey('6'),
                  ],
                ),
                const SizedBox(height: AppDimensions.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildKey('7'),
                    _buildKey('8'),
                    _buildKey('9'),
                  ],
                ),
                const SizedBox(height: AppDimensions.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildKey('0'),
                    _buildBackspaceKey(),
                    _buildClearKey(),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.md),
            // ─── Actions ────────────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                      side: BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(vertical: AppDimensions.md),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                      ),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: AppDimensions.md),
                Expanded(
                  child: ElevatedButton(
                    onPressed: canConfirm
                        ? () {
                            final cartProvider = context.read<CartProvider>();
                            // Add quantity
                            for (int i = 0; i < quantity; i++) {
                              cartProvider.addItem(widget.product);
                            }
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).removeCurrentSnackBar();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Center(
                                  child: Container(
                                    width: 150,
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
                                            '$quantity × ${widget.product.name} added',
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
                                duration: const Duration(milliseconds: 1200),
                                elevation: 0,
                              ),
                            );
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: canConfirm ? AppColors.primary : AppColors.textMuted,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: AppDimensions.md),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                      ),
                      textStyle: AppTypography.buttonText,
                    ),
                    child: Text(
                      canConfirm ? 'Add $quantity' : 'Invalid',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),
            Center(
              child: Text(
                'Max: $maxQuantity',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKey(String digit) {
    return SizedBox(
      width: 56,
      height: 56,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        child: InkWell(
          onTap: () => _appendDigit(digit),
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
          child: Center(
            child: Text(
              digit,
              style: AppTypography.headingMedium.copyWith(
                fontSize: 24,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBackspaceKey() {
    return SizedBox(
      width: 56,
      height: 56,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        child: InkWell(
          onTap: _backspace,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
          child: Center(
            child: Icon(
              PhosphorIcons.caretLeft,
              size: 28,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildClearKey() {
    return SizedBox(
      width: 56,
      height: 56,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        child: InkWell(
          onTap: _clear,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
          child: Center(
            child: Text(
              'C',
              style: AppTypography.headingMedium.copyWith(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: AppColors.error,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────
// Variant Picker Dialog (unchanged)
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

    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < 500;
    final dialogWidth = isSmall ? double.infinity : 480.0;

    return Container(
      width: dialogWidth,
      constraints: const BoxConstraints(maxHeight: 600),
      padding: EdgeInsets.all(isSmall ? AppDimensions.md : AppDimensions.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // ─── Product header ────────────────────────────────────────
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 60,
                  height: 60,
                  color: AppColors.borderLight,
                  child: product.imageUrl != null && product.imageUrl!.isNotEmpty
                      ? Image.network(
                          product.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _placeholder(60),
                        )
                      : _placeholder(60),
                ),
              ),
              const SizedBox(width: AppDimensions.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: AppTypography.headingSmall.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (product.category != null)
                      Text(
                        product.category!,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          PhosphorIcons.cube,
                          size: 14,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Total Stock: ${product.totalStock}',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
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
                splashRadius: 20,
              ),
            ],
          ),
          const Divider(height: AppDimensions.lg, color: AppColors.border),

          // ─── Base product option ────────────────────────────────────
          Text(
            'Base Product',
            style: AppTypography.labelLarge.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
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
            isArchived: product.isArchived,
            onAdd: () {
              if (!product.isArchived) {
                cartProvider.addItem(product, variant: null);
                _showCompactSnackbar(context, '${product.name} added to cart');
              }
            },
          ),

          if (activeVariants.isNotEmpty) ...[
            const SizedBox(height: AppDimensions.md),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: AppDimensions.md),
            // ─── Variant list ──────────────────────────────────────────
            Row(
              children: [
                Icon(
                  PhosphorIcons.cube,
                  size: AppDimensions.iconSmall,
                  color: AppColors.primary,
                ),
                const SizedBox(width: AppDimensions.xs),
                Text(
                  'Variants',
                  style: AppTypography.labelLarge.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Spacer(),
                Text(
                  '${activeVariants.length} available',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),
            Expanded(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: activeVariants.length,
                separatorBuilder: (_, _) => const Divider(height: 8, color: AppColors.borderLight),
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
                    isArchived: variant.isArchived,
                    onAdd: () {
                      if (!variant.isArchived) {
                        cartProvider.addItem(product, variant: variant);
                        _showCompactSnackbar(context, '${variant.variantName} added to cart');
                      }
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
                        fontSize: 13,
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
                if (totalInCart > 0)
                  ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(PhosphorIcons.check, size: 16),
                    label: Text(
                      'Done ($totalInCart item${totalInCart > 1 ? 's' : ''})',
                      style: AppTypography.buttonText.copyWith(fontSize: 13),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.md,
                        vertical: AppDimensions.sm,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                      ),
                      elevation: AppDimensions.elevationLow,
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
    bool isArchived = false,
    required VoidCallback onAdd,
  }) {
    final isOutOfStock = available <= 0 || isArchived;

    Widget leading;
    if (imageUrl != null && imageUrl.isNotEmpty && !isArchived) {
      leading = ClipRRect(
        borderRadius: BorderRadius.circular(6),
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
            errorBuilder: (context, error, stackTrace) => _placeholderImage(),
          ),
        ),
      );
    } else {
      leading = _defaultAvatar(title, isBase, isDefault, isArchived);
    }

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
      leading: leading,
      title: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: AppTypography.bodyMedium.copyWith(
                fontWeight: isArchived ? FontWeight.w400 : FontWeight.w500,
                color: isArchived ? AppColors.textMuted : AppColors.textPrimary,
                decoration: isArchived ? TextDecoration.lineThrough : null,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (isBase && !isArchived)
            _buildBadge('Base', AppColors.primary),
          if (isDefault && !isBase && !isArchived)
            _buildBadge('Default', AppColors.primary),
          if (isArchived)
            _buildBadge('Archived', AppColors.textMuted),
        ],
      ),
      subtitle: Text(
        isArchived
            ? '₱${price.toStringAsFixed(2)}  •  Archived'
            : '₱${price.toStringAsFixed(2)}  •  Stock: $available',
        style: AppTypography.bodySmall.copyWith(
          color: isArchived ? AppColors.textMuted : AppColors.textSecondary,
          decoration: isArchived ? TextDecoration.lineThrough : null,
        ),
      ),
      trailing: SizedBox(
        height: 32,
        child: ElevatedButton(
          onPressed: isOutOfStock
              ? null
              : () {
                  onAdd();
                },
          style: ElevatedButton.styleFrom(
            backgroundColor: isOutOfStock ? AppColors.border : AppColors.primary,
            foregroundColor: Colors.white,
            minimumSize: const Size(60, 32),
            padding: const EdgeInsets.symmetric(horizontal: AppDimensions.md),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
            ),
            elevation: 0,
            textStyle: AppTypography.labelSmall.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          child: Text(isOutOfStock ? 'Out' : 'Add'),
        ),
      ),
    );
  }

  Widget _buildBadge(String label, Color color) {
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: AppTypography.labelSmall.copyWith(
          fontSize: 9,
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _defaultAvatar(String title, bool isBase, bool isDefault, bool isArchived) {
    Color bgColor;
    if (isArchived) {
      bgColor = AppColors.borderLight;
    } else if (isBase) {
      bgColor = AppColors.primary;
    } else if (isDefault) {
      bgColor = AppColors.primary;
    } else {
      bgColor = AppColors.borderLight;
    }
    Color textColor = isBase || isDefault ? Colors.white : AppColors.textSecondary;

    return CircleAvatar(
      radius: 20,
      backgroundColor: bgColor,
      child: Text(
        title.substring(0, 1).toUpperCase(),
        style: TextStyle(
          color: isArchived ? AppColors.textMuted : textColor,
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

  Widget _placeholderImage() {
    return Container(
      width: 40,
      height: 40,
      color: AppColors.borderLight,
      child: const Icon(
        PhosphorIcons.image,
        color: AppColors.textMuted,
        size: 20,
      ),
    );
  }

  void _showCompactSnackbar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Center(
          child: Container(
            width: 150,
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