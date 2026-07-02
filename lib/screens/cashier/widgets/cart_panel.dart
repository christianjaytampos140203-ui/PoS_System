import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

// Theme
import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../theme/app_dimensions.dart';

// Models & Providers
import '../../../providers/cart_provider.dart';
import '../checkout_screen.dart';

class CartPanel extends StatelessWidget {
  const CartPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<CartProvider>(
      builder: (context, cartProvider, child) {
        final items = cartProvider.items;

        return SizedBox(
          width: 360, // fixed width – never changes
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border(
                left: BorderSide(color: AppColors.border, width: 1),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.max,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(context, cartProvider),
                Expanded(
                  child: items.isEmpty
                      ? _buildEmptyCart()
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppDimensions.sm,
                          ),
                          itemCount: items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 4),
                          itemBuilder: (context, index) {
                            final cartItem = items[index];
                            return _buildCartItem(context, cartItem);
                          },
                        ),
                ),
                _buildFooter(context, cartProvider),
              ],
            ),
          ),
        );
      },
    );
  }

  // ─── Header ──────────────────────────────────────────────────────
  Widget _buildHeader(BuildContext context, CartProvider provider) {
    final items = provider.items;
    final itemCount = provider.itemCount;
    final total = provider.total;
    final hasItems = items.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(AppDimensions.md),
      decoration: BoxDecoration(
        color: AppColors.borderLight,
        border: Border(
          bottom: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      child: Row(
        children: [
          // ─── Left: icon + title + subtitle ──────────────────────
          Expanded(
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                  ),
                  child: Icon(
                    PhosphorIcons.shoppingCart,
                    size: AppDimensions.iconMedium,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Cart',
                      style: AppTypography.headingSmall.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    // Fixed‑height area for the subtitle – always occupies space
                    SizedBox(
                      height: 16,
                      child: hasItems
                          ? Text(
                              '$itemCount items · ₱${total.toStringAsFixed(2)}',
                              style: AppTypography.caption.copyWith(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            )
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ─── Right: "Clear All" button (with fixed width) ──────
          SizedBox(
            width: 80, // fixed width to prevent shifting
            child: Visibility(
              maintainSize: true,
              maintainState: true,
              maintainAnimation: true,
              visible: hasItems,
              child: TextButton(
                onPressed: hasItems ? () => _confirmClearCart(context, provider) : null,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.error,
                  textStyle: AppTypography.labelMedium.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.sm,
                  ),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Clear All'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Empty Cart ─────────────────────────────────────────────────
  Widget _buildEmptyCart() {
    return SizedBox(
      width: double.infinity,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.borderLight,
                shape: BoxShape.circle,
              ),
              child: Icon(
                PhosphorIcons.shoppingCart,
                size: 48,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            Text(
              'Your cart is empty',
              style: AppTypography.headingSmall.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppDimensions.xs),
            Text(
              'Tap a product to add it to your cart',
              style: AppTypography.bodyMedium.copyWith(
                fontSize: 13,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Cart Item ──────────────────────────────────────────────────
  Widget _buildCartItem(BuildContext context, CartItem cartItem) {
    final product = cartItem.product;
    final variant = cartItem.variant;
    final quantity = cartItem.quantity;
    final effectivePrice = cartItem.effectivePrice;

    // Determine which image to display: variant image > product image > placeholder
    String? imageUrl = variant?.imageUrl ?? product.imageUrl;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.md,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.3), width: 1),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // ─── Thumbnail (fixed size) ────────────────────────
              ClipRRect(
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: imageUrl != null && imageUrl.isNotEmpty
                      ? Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _placeholderImage(),
                        )
                      : _placeholderImage(),
                ),
              ),
              const SizedBox(width: AppDimensions.md),

              // ─── Info (takes remaining space but won't push controls) ──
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
                            style: AppTypography.bodyMedium.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (variant != null) ...[
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              variant.variantName,
                              style: AppTypography.labelSmall.copyWith(
                                fontSize: 10,
                                color: AppColors.primary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          '₱${effectivePrice.toStringAsFixed(2)}',
                          style: AppTypography.bodyMedium.copyWith(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: AppDimensions.sm),
                        Text(
                          '× $quantity',
                          style: AppTypography.bodyMedium.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ─── Quantity controls (fixed width) ──────────────
              SizedBox(
                width: 76,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.borderLight,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        icon: const Icon(PhosphorIcons.minus, size: 14),
                        onPressed: () => context.read<CartProvider>().decrementItem(
                              product,
                              variant: variant,
                            ),
                        splashRadius: 18,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 24,
                          minHeight: 28,
                        ),
                        color: AppColors.textSecondary,
                      ),
                      Text(
                        quantity.toString(),
                        style: AppTypography.bodyMedium.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(PhosphorIcons.plus, size: 14),
                        onPressed: () => context.read<CartProvider>().incrementItem(
                              product,
                              variant: variant,
                            ),
                        splashRadius: 18,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 24,
                          minHeight: 28,
                        ),
                        color: AppColors.textPrimary,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: AppDimensions.xs),

              // ─── Remove button (fixed width) ────────────────────
              SizedBox(
                width: 28,
                child: IconButton(
                  icon: const Icon(PhosphorIcons.x, size: 14),
                  onPressed: () => context.read<CartProvider>().removeItem(
                        product,
                        variant: variant,
                      ),
                  splashRadius: 18,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 24,
                    minHeight: 28,
                  ),
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Footer ────────────────────────────────────────────────────
  Widget _buildFooter(BuildContext context, CartProvider provider) {
    final items = provider.items;

    if (items.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(AppDimensions.md),
        decoration: BoxDecoration(
          color: AppColors.borderLight,
          border: Border(
            top: BorderSide(color: AppColors.border, width: 1),
          ),
        ),
        child: Center(
          child: Text(
            'Add items to checkout',
            style: AppTypography.bodyMedium.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppDimensions.md),
      decoration: BoxDecoration(
        color: AppColors.borderLight,
        border: Border(
          top: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _buildDiscountSection(context, provider),
              ),
              const SizedBox(width: AppDimensions.sm),
              Expanded(
                child: _buildTaxSection(context, provider),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.sm),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: AppDimensions.sm),
          _buildBreakdown(provider),
          const SizedBox(height: AppDimensions.md),
          ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CheckoutScreen(),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: AppDimensions.md),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
              ),
              elevation: 0,
              textStyle: AppTypography.buttonText.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: Text(
              'Checkout (${provider.itemCount} items)',
            ),
          ),
        ],
      ),
    );
  }

  // ─── Discount Section ──────────────────────────────────────────
  Widget _buildDiscountSection(BuildContext context, CartProvider provider) {
    final discountController = TextEditingController();
    if (provider.discount > 0) {
      discountController.text = provider.discount.toString();
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm, vertical: 2),
      child: Row(
        children: [
          Icon(
            PhosphorIcons.percent,
            size: 14,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: TextField(
              controller: discountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                hintText: 'Disc.',
                hintStyle: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 11,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 2),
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
                fontSize: 11,
              ),
            ),
          const SizedBox(width: 4),
          DropdownButton<bool>(
            value: provider.isDiscountPercentage,
            items: const [
              DropdownMenuItem(value: true, child: Text('%', style: TextStyle(fontSize: 11))),
              DropdownMenuItem(value: false, child: Text('₱', style: TextStyle(fontSize: 11))),
            ],
            onChanged: (value) {
              if (value != null) {
                provider.setDiscount(provider.discount, isPercentage: value);
              }
            },
            underline: const SizedBox.shrink(),
            icon: const Icon(PhosphorIcons.caretDown, size: 12),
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
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm, vertical: 2),
      child: Row(
        children: [
          Switch(
            value: provider.applyTax,
            onChanged: (value) => provider.toggleTax(value),
            activeThumbColor: AppColors.primary,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          const SizedBox(width: 2),
          Text(
            'Tax',
            style: AppTypography.caption.copyWith(
              fontSize: 11,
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
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  border: InputBorder.none,
                  hintStyle: AppTypography.caption.copyWith(fontSize: 10),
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

  // ─── Breakdown ─────────────────────────────────────────────────
  Widget _buildBreakdown(CartProvider provider) {
    final subtotal = provider.subtotal;
    final discount = provider.discountAmount;
    final tax = provider.taxAmount;
    final total = provider.total;

    return Column(
      children: [
        _breakdownRow('Subtotal', '₱${subtotal.toStringAsFixed(2)}'),
        if (discount > 0)
          _breakdownRow(
            'Discount',
            '-₱${discount.toStringAsFixed(2)}',
            color: AppColors.error,
          ),
        if (provider.applyTax)
          _breakdownRow(
            'Tax (${(provider.taxRate * 100).toInt()}%)',
            '₱${tax.toStringAsFixed(2)}',
          ),
        const Divider(height: 1, color: AppColors.border),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Total',
              style: AppTypography.headingSmall.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              '₱${total.toStringAsFixed(2)}',
              style: AppTypography.headingMedium.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _breakdownRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTypography.labelLarge.copyWith(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: AppTypography.bodyMedium.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: color ?? AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Clear Cart Confirmation ──────────────────────────────────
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

  Widget _placeholderImage() {
    return Container(
      width: 48,
      height: 48,
      color: AppColors.borderLight,
      child: const Icon(
        PhosphorIcons.image,
        color: AppColors.textMuted,
        size: AppDimensions.iconMedium,
      ),
    );
  }
}