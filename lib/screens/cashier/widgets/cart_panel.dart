// lib/screens/cashier/widgets/cart_panel.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/screens/cashier/widgets/held_order_dialog.dart';
import 'package:retail_pos/screens/responsive/responsive_breakpoints.dart';
import 'package:retail_pos/screens/responsive/responsive_widgets.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../theme/app_dimensions.dart';
import '../../../providers/cart_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/held_order_provider.dart';
import '../checkout_screen.dart';
import 'cart_item_tile.dart';


class CartPanel extends StatelessWidget {
  final bool isFullScreen;
  final VoidCallback onToggleFullScreen;

  const CartPanel({
    super.key,
    required this.isFullScreen,
    required this.onToggleFullScreen,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<CartProvider>(
      builder: (context, cartProvider, child) {
        final items = cartProvider.items;
        final hasItems = items.isNotEmpty;
        final screenType = ResponsiveBreakpoints.getScreenType(context);
        final isMobile = screenType == ScreenType.smallMobile ||
            screenType == ScreenType.largeMobile;

        final double panelWidth = isFullScreen
            ? double.infinity
            : ResponsiveValue<double>(
                smallMobile: double.infinity,
                largeMobile: double.infinity,
                tablet: AppDimensions.cartPanelWidthTablet,
                smallDesktop: AppDimensions.cartPanelWidthDesktop,
                desktop: AppDimensions.cartPanelWidthDesktop,
                ultraWide: AppDimensions.cartPanelWidthDesktop + 40,
              ).resolve(context);

        return Container(
          width: panelWidth,
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: isMobile || isFullScreen
                ? null
                : Border(
                    left: BorderSide(
                      color: AppColors.border.withValues(alpha: 0.2),
                      width: 1,
                    ),
                  ),
          ),
          child: Column(
            children: [
              _buildHeader(context, cartProvider),
              Expanded(
                child: hasItems
                    ? ListView.separated(
                        padding: EdgeInsets.symmetric(
                          vertical: ResponsiveValue<double>(
                            smallMobile: AppDimensions.xs,
                            largeMobile: AppDimensions.sm,
                            tablet: AppDimensions.sm,
                            smallDesktop: AppDimensions.sm,
                            desktop: AppDimensions.sm,
                            ultraWide: AppDimensions.md,
                          ).resolve(context),
                          horizontal: AppDimensions.xs,
                        ),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => Divider(
                          color: AppColors.border.withValues(alpha: 0.3),
                          height: 1,
                        ),
                        itemBuilder: (context, index) {
                          return CartItemTile(
                            cartItem: items[index],
                          );
                        },
                      )
                    : _buildEmptyCart(context),
              ),
              if (hasItems) _buildFooter(context, cartProvider),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, CartProvider provider) {
    final items = provider.items;
    final itemCount = provider.itemCount;
    final total = provider.total;
    final hasItems = items.isNotEmpty;

    final double fontSize = ResponsiveValue<double>(
      smallMobile: 14,
      largeMobile: 16,
      tablet: 17,
      smallDesktop: 17,
      desktop: 17,
      ultraWide: 18,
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
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.md,
        vertical: AppDimensions.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(
            color: AppColors.border.withValues(alpha: 0.15),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppDimensions.xs),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
            ),
            child: Icon(
              PhosphorIcons.shoppingCart,
              size: iconSize,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: AppDimensions.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Cart',
                  style: AppTypography.headingSmall.copyWith(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (hasItems)
                  Text(
                    '$itemCount item${itemCount > 1 ? 's' : ''} · ₱${total.toStringAsFixed(2)}',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ),

          // ─── Held Orders button ──────────────────────────────
          IconButton(
            icon: Icon(
              PhosphorIcons.clockCounterClockwise,
              size: iconSize,
              color: AppColors.textSecondary,
            ),
            onPressed: () {
              showDialog(
                context: context,
                builder: (_) => const HeldOrdersDialog(),
              );
            },
            tooltip: 'Held Orders',
          ),

          IconButton(
            icon: Icon(
              isFullScreen ? PhosphorIcons.arrowsIn : PhosphorIcons.arrowsOut,
              size: iconSize,
              color: AppColors.textSecondary,
            ),
            onPressed: onToggleFullScreen,
            tooltip: isFullScreen ? 'Exit full cart' : 'Expand cart',
          ),

          if (hasItems)
            IconButton(
              icon: Icon(
                PhosphorIcons.trash,
                size: iconSize,
                color: AppColors.error,
              ),
              onPressed: () => _confirmClearCart(context, provider),
              tooltip: 'Clear cart',
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyCart(BuildContext context) {
    final double iconSize = ResponsiveValue<double>(
      smallMobile: 32,
      largeMobile: 36,
      tablet: 40,
      smallDesktop: 40,
      desktop: 40,
      ultraWide: 44,
    ).resolve(context);

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(AppDimensions.md),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              shape: BoxShape.circle,
            ),
            child: Icon(
              PhosphorIcons.shoppingCart,
              size: iconSize,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: AppDimensions.md),
          Text(
            'Cart is empty',
            style: AppTypography.headingSmall.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppDimensions.xs),
          Text(
            'Scan or select products to begin',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context, CartProvider provider) {
    final discount = provider.discountAmount;
    final total = provider.total;
    final itemCount = provider.itemCount;

    final double totalFontSize = ResponsiveValue<double>(
      smallMobile: 18,
      largeMobile: 20,
      tablet: 22,
      smallDesktop: 24,
      desktop: 24,
      ultraWide: 28,
    ).resolve(context);

    return Container(
      padding: const EdgeInsets.all(AppDimensions.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(
            color: AppColors.border.withValues(alpha: 0.15),
            width: 1,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ─── Discount & Tax (compact row) ──────────────────────
          if (discount > 0 || provider.applyTax) ...[
            Row(
              children: [
                if (discount > 0)
                  Expanded(
                    child: _buildDiscountSection(context, provider),
                  ),
                if (discount > 0 && provider.applyTax)
                  const SizedBox(width: AppDimensions.xs),
                if (provider.applyTax)
                  Expanded(
                    child: _buildTaxSection(context, provider),
                  ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),
          ],

          // ─── Breakdown ──────────────────────────────────────────
          _buildBreakdown(context, provider),

          const SizedBox(height: AppDimensions.sm),

          // ─── Total ──────────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'TOTAL',
                style: AppTypography.headingMedium.copyWith(
                  fontSize: totalFontSize,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                '₱${total.toStringAsFixed(2)}',
                style: AppTypography.displaySmall.copyWith(
                  fontSize: totalFontSize,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.md),

          // ─── Two buttons: Hold & Checkout ─────────────────────
          Row(
            children: [
              Expanded(
                child: Consumer<HeldOrderProvider>(
                  builder: (context, heldProvider, _) {
                    return SizedBox(
                      height: ResponsiveValue<double>(
                        smallMobile: 44,
                        largeMobile: 46,
                        tablet: 48,
                        smallDesktop: 50,
                        desktop: 50,
                        ultraWide: 54,
                      ).resolve(context),
                      child: OutlinedButton(
                        onPressed: heldProvider.isHolding
                            ? null
                            : () => _holdOrder(context, provider),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: heldProvider.isHolding
                              ? AppColors.textMuted
                              : AppColors.primary,
                          side: BorderSide(
                            color: heldProvider.isHolding
                                ? AppColors.textMuted
                                : AppColors.primary,
                            width: 1,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusMedium,
                            ),
                          ),
                          textStyle: AppTypography.buttonText.copyWith(
                            fontSize: ResponsiveValue<double>(
                              smallMobile: 13,
                              largeMobile: 14,
                              tablet: 14,
                              smallDesktop: 14,
                              desktop: 14,
                              ultraWide: 15,
                            ).resolve(context),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: heldProvider.isHolding
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.primary,
                                ),
                              )
                            : const Text('Hold'),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: ResponsiveValue<double>(
                    smallMobile: 44,
                    largeMobile: 46,
                    tablet: 48,
                    smallDesktop: 50,
                    desktop: 50,
                    ultraWide: 54,
                  ).resolve(context),
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const CheckoutScreen()),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusMedium,
                        ),
                      ),
                      textStyle: AppTypography.buttonText.copyWith(
                        fontSize: ResponsiveValue<double>(
                          smallMobile: 14,
                          largeMobile: 14,
                          tablet: 15,
                          smallDesktop: 15,
                          desktop: 15,
                          ultraWide: 16,
                        ).resolve(context),
                        fontWeight: FontWeight.w600,
                      ),
                      elevation: 2,
                      shadowColor: AppColors.primary.withValues(alpha: 0.2),
                    ),
                    child: Text(
                      'Checkout ($itemCount)',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _holdOrder(BuildContext context, CartProvider cartProvider) async {
    final heldProvider = Provider.of<HeldOrderProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final cashierId = authProvider.user?.id;
    if (cashierId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You must be logged in to hold an order.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final heldOrder = await heldProvider.holdCurrentOrder(
      cashierId: cashierId,
      cartProvider: cartProvider,
    );

    if (heldOrder != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Order held successfully (ID: ${heldOrder.id.substring(0, 8)})'),
          backgroundColor: AppColors.success,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to hold order: ${heldProvider.error}'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  // ─── Discount Section ──────────────────────────────────────────
  Widget _buildDiscountSection(BuildContext context, CartProvider provider) {
    final discountController = TextEditingController();
    if (provider.discount > 0) {
      discountController.text = provider.discount.toString();
    }
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.xs, vertical: AppDimensions.xxs),
      child: Row(
        children: [
          Icon(PhosphorIcons.percent, size: 13, color: AppColors.textMuted),
          const SizedBox(width: AppDimensions.xxs),
          Expanded(
            child: TextField(
              controller: discountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                hintText: 'Disc.',
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: AppDimensions.xxs),
                hintStyle: AppTypography.caption.copyWith(color: AppColors.textMuted),
              ),
              onChanged: (value) {
                final val = double.tryParse(value);
                if (val != null && val >= 0) {
                  provider.setDiscount(val, isPercentage: provider.isDiscountPercentage);
                }
              },
            ),
          ),
          if (provider.discount > 0)
            Text(
              provider.isDiscountPercentage
                  ? '${provider.discount.toInt()}%'
                  : '₱${provider.discount.toStringAsFixed(2)}',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          const SizedBox(width: AppDimensions.xxs),
          DropdownButton<bool>(
            value: provider.isDiscountPercentage,
            items: const [
              DropdownMenuItem(value: true, child: Text('%', style: TextStyle(fontSize: 10))),
              DropdownMenuItem(value: false, child: Text('₱', style: TextStyle(fontSize: 10))),
            ],
            onChanged: (value) {
              if (value != null) {
                provider.setDiscount(provider.discount, isPercentage: value);
              }
            },
            underline: const SizedBox.shrink(),
            icon: const Icon(PhosphorIcons.caretDown, size: 10),
            isDense: true,
          ),
        ],
      ),
    );
  }

  // ─── Tax Section ──────────────────────────────────────────────
  Widget _buildTaxSection(BuildContext context, CartProvider provider) {
    final taxController = TextEditingController();
    taxController.text = (provider.taxRate * 100).toString();
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.xs, vertical: AppDimensions.xxs),
      child: Row(
        children: [
          Transform.scale(
            scale: 0.8,
            child: Switch(
              value: provider.applyTax,
              onChanged: (value) => provider.toggleTax(value),
              activeThumbColor: AppColors.primary,
              activeTrackColor: AppColors.primary.withValues(alpha: 0.3),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
          const SizedBox(width: AppDimensions.xxs),
          Text(
            'Tax',
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (provider.applyTax)
            Expanded(
              child: TextField(
                controller: taxController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  suffixText: '%',
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: AppDimensions.xs, vertical: AppDimensions.xxs),
                  border: InputBorder.none,
                ),
                onChanged: (value) {
                  final rate = double.tryParse(value);
                  if (rate != null && rate >= 0) {
                    provider.setTaxRate(rate / 100);
                  }
                },
              ),
            ),
        ],
      ),
    );
  }

  // ─── Breakdown ────────────────────────────────────────────────
  Widget _buildBreakdown(BuildContext context, CartProvider provider) {
    final subtotal = provider.subtotal;
    final discount = provider.discountAmount;
    final tax = provider.taxAmount;

    if (discount == 0 && !provider.applyTax) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        if (discount > 0 || provider.applyTax) ...[
          if (discount > 0)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Discount', style: AppTypography.bodyMedium.copyWith(color: AppColors.error)),
                Text('-₱${discount.toStringAsFixed(2)}', style: AppTypography.bodyMedium.copyWith(color: AppColors.error)),
              ],
            ),
          if (provider.applyTax)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Tax (${(provider.taxRate * 100).toInt()}%)', style: AppTypography.bodyMedium),
                Text('₱${tax.toStringAsFixed(2)}', style: AppTypography.bodyMedium),
              ],
            ),
          const Divider(height: AppDimensions.sm, color: AppColors.border),
        ],
      ],
    );
  }

  void _confirmClearCart(BuildContext context, CartProvider provider) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        title: Row(
          children: [
            const Icon(PhosphorIcons.warning, color: AppColors.error),
            const SizedBox(width: AppDimensions.sm),
            Text('Clear Cart', style: AppTypography.headingMedium.copyWith(fontSize: 18)),
          ],
        ),
        content: Text(
          'Are you sure you want to remove all items from the cart?',
          style: AppTypography.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              provider.clearCart();
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
              ),
            ),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }
}