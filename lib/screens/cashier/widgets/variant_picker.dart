// lib/screens/cashier/widgets/variant_picker.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/screens/responsive/responsive_breakpoints.dart';
import 'package:retail_pos/screens/responsive/responsive_widgets.dart';

import '../../../models/product.dart';
import '../../../providers/cart_provider.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../theme/app_dimensions.dart';

class VariantPicker extends StatelessWidget {
  final Product product;

  const VariantPicker({super.key, required this.product});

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

    final screenType = ResponsiveBreakpoints.getScreenType(context);
    final isSmall = screenType == ScreenType.smallMobile || screenType == ScreenType.largeMobile;

    final double dialogWidth = ResponsiveValue<double>(
      smallMobile: double.infinity,
      largeMobile: 440,
      tablet: 480,
      smallDesktop: 500,
      desktop: 500,
      ultraWide: 540,
    ).resolve(context);

    final EdgeInsets padding = ResponsiveValue<EdgeInsets>(
      smallMobile: const EdgeInsets.all(AppDimensions.md),
      largeMobile: const EdgeInsets.all(AppDimensions.md),
      tablet: const EdgeInsets.all(AppDimensions.lg),
      smallDesktop: const EdgeInsets.all(AppDimensions.lg),
      desktop: const EdgeInsets.all(AppDimensions.lg),
      ultraWide: const EdgeInsets.all(AppDimensions.lg),
    ).resolve(context);

    final double fontSize = ResponsiveValue<double>(
      smallMobile: 12,
      largeMobile: 13,
      tablet: 14,
      smallDesktop: 14,
      desktop: 14,
      ultraWide: 15,
    ).resolve(context);

    final double headingFontSize = ResponsiveValue<double>(
      smallMobile: 16,
      largeMobile: 17,
      tablet: 18,
      smallDesktop: 18,
      desktop: 18,
      ultraWide: 20,
    ).resolve(context);

    final double buttonHeight = ResponsiveValue<double>(
      smallMobile: 28,
      largeMobile: 30,
      tablet: 32,
      smallDesktop: 32,
      desktop: 32,
      ultraWide: 34,
    ).resolve(context);

    return Container(
      width: dialogWidth,
      constraints: const BoxConstraints(maxHeight: 600),
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Product header
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                child: Container(
                  width: 56,
                  height: 56,
                  color: AppColors.surfaceAlt,
                  child: product.imageUrl != null && product.imageUrl!.isNotEmpty
                      ? Image.network(
                          product.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _placeholder(56),
                        )
                      : _placeholder(56),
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
                        fontSize: headingFontSize,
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
                          fontSize: ResponsiveValue<double>(
                            smallMobile: 11,
                            largeMobile: 12,
                            tablet: 12,
                            smallDesktop: 12,
                            desktop: 12,
                            ultraWide: 13,
                          ).resolve(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    const SizedBox(height: AppDimensions.xs),
                    Row(
                      children: [
                        Icon(
                          PhosphorIcons.cube,
                          size: ResponsiveValue<double>(
                            smallMobile: 12,
                            largeMobile: 14,
                            tablet: 14,
                            smallDesktop: 14,
                            desktop: 14,
                            ultraWide: 15,
                          ).resolve(context),
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: AppDimensions.xs),
                        Text(
                          'Total Stock: ${product.totalStock}',
                          style: AppTypography.bodySmall.copyWith(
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
                    if (activeVariants.isNotEmpty)
                      Text(
                        '${activeVariants.length} active variant${activeVariants.length > 1 ? 's' : ''}',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.primary,
                          fontSize: ResponsiveValue<double>(
                            smallMobile: 10,
                            largeMobile: 11,
                            tablet: 11,
                            smallDesktop: 11,
                            desktop: 11,
                            ultraWide: 12,
                          ).resolve(context),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    if (totalInCart > 0)
                      Text(
                        '$totalInCart in cart',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.success,
                          fontSize: ResponsiveValue<double>(
                            smallMobile: 10,
                            largeMobile: 11,
                            tablet: 11,
                            smallDesktop: 11,
                            desktop: 11,
                            ultraWide: 12,
                          ).resolve(context),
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

          // Base product option
          Text(
            'Base Product',
            style: AppTypography.labelLarge.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
              fontSize: fontSize,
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
            Row(
              children: [
                Icon(
                  PhosphorIcons.cube,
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
                  'Variants',
                  style: AppTypography.labelLarge.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    fontSize: fontSize,
                  ),
                ),
                const Spacer(),
                Text(
                  '${activeVariants.length} available',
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
            Expanded(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: activeVariants.length,
                separatorBuilder: (_, _) => const Divider(height: AppDimensions.sm, color: AppColors.borderLight),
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
                color: AppColors.warning.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                border: Border.all(color: AppColors.warning.withValues(alpha: 0.2)),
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
                        fontSize: ResponsiveValue<double>(
                          smallMobile: 12,
                          largeMobile: 13,
                          tablet: 13,
                          smallDesktop: 13,
                          desktop: 13,
                          ultraWide: 14,
                        ).resolve(context),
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
                    icon: const Icon(PhosphorIcons.check, size: AppDimensions.iconSmall),
                    label: Text(
                      'Done ($totalInCart item${totalInCart > 1 ? 's' : ''})',
                      style: AppTypography.buttonText.copyWith(
                        fontSize: ResponsiveValue<double>(
                          smallMobile: 12,
                          largeMobile: 13,
                          tablet: 13,
                          smallDesktop: 13,
                          desktop: 13,
                          ultraWide: 14,
                        ).resolve(context),
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.md, vertical: AppDimensions.sm),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                      ),
                      elevation: AppDimensions.elevationNone,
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
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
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
                color: AppColors.surfaceAlt,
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

    final double fontSize = ResponsiveValue<double>(
      smallMobile: 12,
      largeMobile: 13,
      tablet: 14,
      smallDesktop: 14,
      desktop: 14,
      ultraWide: 15,
    ).resolve(context);

    final double subFontSize = ResponsiveValue<double>(
      smallMobile: 11,
      largeMobile: 11,
      tablet: 12,
      smallDesktop: 12,
      desktop: 12,
      ultraWide: 13,
    ).resolve(context);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: AppDimensions.xs),
      leading: leading,
      title: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: AppTypography.bodyMedium.copyWith(
                fontWeight: isArchived ? FontWeight.w400 : FontWeight.w500,
                color: isArchived ? AppColors.textMuted : AppColors.textPrimary,
                fontSize: fontSize,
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
          fontSize: subFontSize,
          decoration: isArchived ? TextDecoration.lineThrough : null,
        ),
      ),
      trailing: SizedBox(
        height: ResponsiveValue<double>(
          smallMobile: 26,
          largeMobile: 28,
          tablet: 30,
          smallDesktop: 30,
          desktop: 30,
          ultraWide: 32,
        ).resolve(context),
        child: ElevatedButton(
          onPressed: isOutOfStock
              ? null
              : () {
                  onAdd();
                },
          style: ElevatedButton.styleFrom(
            backgroundColor: isOutOfStock ? AppColors.border : AppColors.primary,
            foregroundColor: Colors.white,
            minimumSize: const Size(56, 26),
            padding: const EdgeInsets.symmetric(horizontal: AppDimensions.md),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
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
          child: Text(isOutOfStock ? 'Out' : 'Add'),
        ),
      ),
    );
  }

  Widget _buildBadge(String label, Color color) {
    return Container(
      margin: const EdgeInsets.only(left: AppDimensions.xs),
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.xs, vertical: AppDimensions.xxxs),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppDimensions.radiusXSmall),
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
      bgColor = AppColors.surfaceAlt;
    } else if (isBase) {
      bgColor = AppColors.primary;
    } else if (isDefault) {
      bgColor = AppColors.primary;
    } else {
      bgColor = AppColors.surfaceAlt;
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
      color: AppColors.surfaceAlt,
      child: const Icon(PhosphorIcons.image, color: AppColors.textMuted),
    );
  }

  Widget _placeholderImage() {
    return Container(
      width: 40,
      height: 40,
      color: AppColors.surfaceAlt,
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
            width: ResponsiveValue<double>(
              smallMobile: 120,
              largeMobile: 140,
              tablet: 150,
              smallDesktop: 150,
              desktop: 150,
              ultraWide: 160,
            ).resolve(context),
            padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm, vertical: AppDimensions.xs),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  PhosphorIcons.checkCircle,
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
        margin: const EdgeInsets.only(top: AppDimensions.xl3, left: AppDimensions.md, right: AppDimensions.md),
        padding: EdgeInsets.zero,
        backgroundColor: AppColors.primary.withValues(alpha: 0.9),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        duration: const Duration(milliseconds: 800),
        elevation: AppDimensions.elevationNone,
      ),
    );
  }
}