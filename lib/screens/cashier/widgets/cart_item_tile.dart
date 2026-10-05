// lib/screens/cashier/widgets/cart_item_tile.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/screens/responsive/responsive_widgets.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../theme/app_dimensions.dart';
import '../../../providers/cart_provider.dart';

class CartItemTile extends StatefulWidget {
  final CartItem cartItem;

  const CartItemTile({super.key, required this.cartItem});

  @override
  State<CartItemTile> createState() => _CartItemTileState();
}

class _CartItemTileState extends State<CartItemTile> {
  void _showQuantityDialog() {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final product = widget.cartItem.product;
    final variant = widget.cartItem.variant;
    final currentQty = widget.cartItem.quantity;
    final availableStock = cartProvider.getAvailableStock(product, variant: variant) + currentQty;
    final isArchived = variant?.isArchived ?? false;

    if (isArchived) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot modify quantity of an archived variant.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) {
        final controller = TextEditingController(text: currentQty.toString());
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
          ),
          title: Row(
            children: [
              Icon(PhosphorIcons.pencil, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                'Set Quantity',
                style: AppTypography.headingMedium.copyWith(fontSize: 18),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Product: ${product.name}${variant != null ? ' (${variant.variantName})' : ''}',
                style: AppTypography.bodyMedium.copyWith(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              Text(
                'Available stock: $availableStock',
                style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                  ),
                  labelText: 'New quantity',
                  hintText: 'Enter a number',
                ),
                onSubmitted: (value) {
                  _applyNewQuantity(ctx, value, availableStock);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                _applyNewQuantity(ctx, controller.text, availableStock);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                ),
              ),
              child: const Text('Apply'),
            ),
          ],
        );
      },
    );
  }

  void _applyNewQuantity(BuildContext context, String text, int availableStock) {
    final int? newQty = int.tryParse(text);
    if (newQty == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid number.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (newQty < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Quantity cannot be negative.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (newQty > availableStock) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Not enough stock. Available: $availableStock'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    try {
      if (newQty == 0) {
        cartProvider.removeItem(widget.cartItem.product, variant: widget.cartItem.variant);
      } else {
        cartProvider.setItemQuantity(widget.cartItem.product, widget.cartItem.variant, newQty);
      }
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.cartItem.product;
    final variant = widget.cartItem.variant;
    final quantity = widget.cartItem.quantity;
    final effectivePrice = widget.cartItem.effectivePrice;

    final imageUrl = variant?.imageUrl ?? product.imageUrl;
    final isVariantArchived = variant?.isArchived ?? false;

    final double imageSize = ResponsiveValue<double>(
      smallMobile: 36,
      largeMobile: 40,
      tablet: 44,
      smallDesktop: 44,
      desktop: 44,
      ultraWide: 48,
    ).resolve(context);

    final double nameFontSize = ResponsiveValue<double>(
      smallMobile: 13,
      largeMobile: 13,
      tablet: 14,
      smallDesktop: 14,
      desktop: 14,
      ultraWide: 15,
    ).resolve(context);

    final double priceFontSize = ResponsiveValue<double>(
      smallMobile: 13,
      largeMobile: 13,
      tablet: 14,
      smallDesktop: 14,
      desktop: 14,
      ultraWide: 15,
    ).resolve(context);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.xs,
        vertical: AppDimensions.xxs,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // ─── Thumbnail ────────────────────────────────────────────
            ClipRRect(
              borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
              child: Container(
                width: imageSize,
                height: imageSize,
                color: AppColors.surfaceAlt,
                child: imageUrl != null && imageUrl.isNotEmpty
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _placeholderImage(context, imageSize),
                      )
                    : _placeholderImage(context, imageSize),
              ),
            ),
            const SizedBox(width: AppDimensions.sm),

            // ─── Info ────────────────────────────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          product.name,
                          style: AppTypography.cartItemName.copyWith(
                            fontSize: nameFontSize,
                            color: isVariantArchived
                                ? AppColors.textMuted
                                : AppColors.textPrimary,
                            decoration: isVariantArchived
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (variant != null) ...[
                        const SizedBox(width: AppDimensions.xs),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppDimensions.xs,
                            vertical: AppDimensions.xxxs,
                          ),
                          decoration: BoxDecoration(
                            color: isVariantArchived
                                ? AppColors.borderLight
                                : AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusXSmall,
                            ),
                          ),
                          child: Text(
                            variant.variantName,
                            style: AppTypography.cartItemVariant.copyWith(
                              color: isVariantArchived
                                  ? AppColors.textMuted
                                  : AppColors.primary,
                              decoration: isVariantArchived
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppDimensions.xxs),
                  Row(
                    children: [
                      Text(
                        '₱${effectivePrice.toStringAsFixed(2)}',
                        style: AppTypography.bodyMedium.copyWith(
                          fontSize: priceFontSize,
                          fontWeight: FontWeight.w500,
                          color: isVariantArchived
                              ? AppColors.textMuted
                              : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      GestureDetector(
                        onTap: isVariantArchived ? null : _showQuantityDialog,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppDimensions.xs,
                            vertical: AppDimensions.xxs,
                          ),
                          decoration: BoxDecoration(
                            color: isVariantArchived
                                ? Colors.transparent
                                : AppColors.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusXSmall,
                            ),
                          ),
                          child: Text(
                            '×$quantity',
                            style: AppTypography.cartQuantity.copyWith(
                              fontSize: priceFontSize,
                              color: isVariantArchived
                                  ? AppColors.textMuted
                                  : AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ─── Quantity controls ──────────────────────────────────
            SizedBox(
              width: ResponsiveValue<double>(
                smallMobile: 72,
                largeMobile: 78,
                tablet: 82,
                smallDesktop: 82,
                desktop: 82,
                ultraWide: 88,
              ).resolve(context),
              height: ResponsiveValue<double>(
                smallMobile: 30,
                largeMobile: 32,
                tablet: 34,
                smallDesktop: 34,
                desktop: 34,
                ultraWide: 36,
              ).resolve(context),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(
                    AppDimensions.radiusSmall,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      icon: const Icon(PhosphorIcons.minus, size: 14),
                      onPressed: isVariantArchived
                          ? null
                          : () => context.read<CartProvider>().decrementItem(
                                product,
                                variant: variant,
                              ),
                      splashRadius: 16,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 26,
                        minHeight: 26,
                      ),
                      color: isVariantArchived
                          ? AppColors.textMuted
                          : AppColors.textSecondary,
                    ),
                    GestureDetector(
                      onTap: isVariantArchived ? null : _showQuantityDialog,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          quantity.toString(),
                          style: AppTypography.cartQuantity.copyWith(
                            fontSize: ResponsiveValue<double>(
                              smallMobile: 13,
                              largeMobile: 14,
                              tablet: 14,
                              smallDesktop: 14,
                              desktop: 14,
                              ultraWide: 15,
                            ).resolve(context),
                            color: isVariantArchived
                                ? AppColors.textMuted
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(PhosphorIcons.plus, size: 14),
                      onPressed: isVariantArchived
                          ? null
                          : () => context.read<CartProvider>().incrementItem(
                                product,
                                variant: variant,
                              ),
                      splashRadius: 16,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 26,
                        minHeight: 26,
                      ),
                      color: isVariantArchived
                          ? AppColors.textMuted
                          : AppColors.textPrimary,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(width: AppDimensions.xs),

            // ─── Remove button ──────────────────────────────────────
            SizedBox(
              width: ResponsiveValue<double>(
                smallMobile: 24,
                largeMobile: 26,
                tablet: 28,
                smallDesktop: 28,
                desktop: 28,
                ultraWide: 30,
              ).resolve(context),
              height: ResponsiveValue<double>(
                smallMobile: 24,
                largeMobile: 26,
                tablet: 28,
                smallDesktop: 28,
                desktop: 28,
                ultraWide: 30,
              ).resolve(context),
              child: IconButton(
                icon: const Icon(PhosphorIcons.x, size: 14),
                onPressed: () => context.read<CartProvider>().removeItem(
                      product,
                      variant: variant,
                    ),
                splashRadius: 16,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: 24,
                  minHeight: 24,
                ),
                color: isVariantArchived
                    ? AppColors.textMuted
                    : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholderImage(BuildContext context, double size) {
    return Container(
      width: size,
      height: size,
      color: AppColors.surfaceAlt,
      child: Icon(
        PhosphorIcons.image,
        color: AppColors.textMuted,
        size: ResponsiveValue<double>(
          smallMobile: AppDimensions.iconSmall,
          largeMobile: AppDimensions.iconSmall,
          tablet: AppDimensions.iconMedium,
          smallDesktop: AppDimensions.iconMedium,
          desktop: AppDimensions.iconMedium,
          ultraWide: AppDimensions.iconMedium,
        ).resolve(context),
      ),
    );
  }
}