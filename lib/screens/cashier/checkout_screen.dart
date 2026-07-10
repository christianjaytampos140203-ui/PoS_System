// lib/screens/cashier/checkout_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

// Theme
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../theme/app_dimensions.dart';

// Providers & Models
import '../../providers/cart_provider.dart';
import '../../providers/product_provider.dart';
import 'widgets/receipt_dialog.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  String _paymentMethod = 'cash';
  final TextEditingController _amountController = TextEditingController();
  double _change = 0.0;
  bool _isProcessing = false;
  double? _cachedChange;

  final Map<String, dynamic> _paymentMethods = {
    'cash': {'icon': PhosphorIcons.money, 'label': 'Cash'},
    'card': {'icon': PhosphorIcons.creditCard, 'label': 'Card'},
    'gcash': {'icon': PhosphorIcons.phone, 'label': 'GCash'},
  };

  @override
  void initState() {
    super.initState();
    final cart = Provider.of<CartProvider>(context, listen: false);
    _amountController.text = cart.total.toStringAsFixed(2);
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = Provider.of<CartProvider>(context);
    final items = cartProvider.items;
    final subtotal = cartProvider.subtotal;
    final discount = cartProvider.discountAmount;
    final tax = cartProvider.taxAmount;
    final total = cartProvider.total;

    final paidAmount = double.tryParse(_amountController.text) ?? 0;

    if (!_isProcessing && items.isNotEmpty) {
      _change = paidAmount - total;
      _cachedChange = _change;
    } else {
      if (_cachedChange != null) {
        _change = _cachedChange!;
      } else {
        _change = paidAmount - total;
      }
    }

    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 900;
    final bool isCartEmpty = items.isEmpty;
    final bool isShortage = _change < 0;

    return WillPopScope(
      onWillPop: () async => !_isProcessing,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(
            'Checkout',
            style: AppTypography.headingSmall.copyWith(
              fontSize: isMobile ? 18 : 20,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          backgroundColor: AppColors.surface,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(PhosphorIcons.x, color: AppColors.textSecondary),
            onPressed: _isProcessing ? null : () => Navigator.pop(context),
          ),
          actions: [
            TextButton(
              onPressed: _isProcessing ? null : () => cartProvider.clearCart(),
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: Text(
                'Clear Cart',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.error,
                  fontSize: isMobile ? 13 : 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        body: Stack(
          children: [
            // ─── Main Layout ──────────────────────────────────────────
            isMobile
                ? _buildMobileLayout(
                    items, subtotal, discount, tax, total, cartProvider, isCartEmpty, isShortage)
                : _buildDesktopLayout(
                    items, subtotal, discount, tax, total, cartProvider, isCartEmpty, isShortage),
            // ─── Processing Overlay ──────────────────────────────────
            if (_isProcessing) _buildProcessingOverlay(),
          ],
        ),
      ),
    );
  }

  // ─── Processing Overlay ──────────────────────────────────────────────
  Widget _buildProcessingOverlay() {
    return Container(
      color: AppColors.cardShadow.withValues(alpha: 0.5),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(AppDimensions.xl),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
            boxShadow: [
              BoxShadow(
                color: AppColors.cardShadow.withValues(alpha: 0.1),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 48,
                height: 48,
                child: CircularProgressIndicator(
                  strokeWidth: 4,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: AppDimensions.md),
              Text(
                'Processing your order…',
                style: AppTypography.headingMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppDimensions.xs),
              Text(
                'Please wait while we complete your transaction.',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Desktop Layout ─────────────────────────────────────────────
  Widget _buildDesktopLayout(
    List<CartItem> items,
    double subtotal,
    double discount,
    double tax,
    double total,
    CartProvider cartProvider,
    bool isCartEmpty,
    bool isShortage,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Container(
            padding: const EdgeInsets.all(AppDimensions.lg),
            color: AppColors.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildOrderItemsHeader(items, isMobile: false),
                const SizedBox(height: AppDimensions.md),
                Expanded(
                  child: items.isEmpty
                      ? _buildEmptyCart()
                      : ListView.separated(
                          itemCount: items.length,
                          separatorBuilder: (_, _) => Divider(
                            color: AppColors.border,
                            height: 1,
                          ),
                          itemBuilder: (context, index) {
                            final item = items[index];
                            return _buildCartItem(item, isDesktop: true);
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          flex: 1,
          child: Container(
            padding: const EdgeInsets.all(AppDimensions.lg),
            color: AppColors.borderLight.withValues(alpha: 0.5),
            child: _buildPaymentPanel(
              items,
              subtotal,
              discount,
              tax,
              total,
              cartProvider,
              isCartEmpty,
              isShortage,
              isMobile: false,
            ),
          ),
        ),
      ],
    );
  }

  // ─── Mobile Layout ──────────────────────────────────────────────
  Widget _buildMobileLayout(
    List<CartItem> items,
    double subtotal,
    double discount,
    double tax,
    double total,
    CartProvider cartProvider,
    bool isCartEmpty,
    bool isShortage,
  ) {
    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(AppDimensions.md),
            color: AppColors.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildOrderItemsHeader(items, isMobile: true),
                const SizedBox(height: AppDimensions.md),
                items.isEmpty
                    ? _buildEmptyCart()
                    : ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => Divider(
                          color: AppColors.border,
                          height: 1,
                        ),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return _buildCartItem(item, isDesktop: false);
                        },
                      ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(AppDimensions.md),
            color: AppColors.borderLight.withValues(alpha: 0.5),
            child: _buildPaymentPanel(
              items,
              subtotal,
              discount,
              tax,
              total,
              cartProvider,
              isCartEmpty,
              isShortage,
              isMobile: true,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Order Items Header ──────────────────────────────────────────
  Widget _buildOrderItemsHeader(List<CartItem> items, {required bool isMobile}) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
          ),
          child: Icon(
            PhosphorIcons.list,
            size: isMobile ? AppDimensions.iconSmall : AppDimensions.iconMedium,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: AppDimensions.sm),
        Text(
          'Order Items',
          style: AppTypography.headingSmall.copyWith(
            fontSize: isMobile ? 16 : 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.sm,
            vertical: 2,
          ),
          decoration: BoxDecoration(
            color: AppColors.borderLight,
            borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
          ),
          child: Text(
            '${items.length} item${items.length > 1 ? 's' : ''}',
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  // ─── Payment Panel ─────────────────────────────────────────────
  Widget _buildPaymentPanel(
    List<CartItem> items,
    double subtotal,
    double discount,
    double tax,
    double total,
    CartProvider cartProvider,
    bool isCartEmpty,
    bool isShortage, {
    required bool isMobile,
  }) {
    final paidAmount = double.tryParse(_amountController.text) ?? 0;
    final displayChange = _isProcessing && _cachedChange != null
        ? _cachedChange!
        : _change;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
              ),
              child: Icon(
                PhosphorIcons.receipt,
                size: isMobile ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            Text(
              'Order Summary',
              style: AppTypography.headingSmall.copyWith(
                fontSize: isMobile ? 16 : 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.md),
        Container(
          padding: const EdgeInsets.all(AppDimensions.sm),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              _buildSummaryRow('Subtotal', '₱${subtotal.toStringAsFixed(2)}'),
              if (discount > 0) ...[
                const SizedBox(height: 2),
                _buildSummaryRow(
                  'Discount (${cartProvider.isDiscountPercentage ? '${cartProvider.discount.toInt()}%' : '₱${cartProvider.discount.toStringAsFixed(2)}'})',
                  '-₱${discount.toStringAsFixed(2)}',
                  color: AppColors.error,
                ),
              ],
              if (cartProvider.applyTax) ...[
                const SizedBox(height: 2),
                _buildSummaryRow(
                  'Tax (${(cartProvider.taxRate * 100).toInt()}%)',
                  '₱${tax.toStringAsFixed(2)}',
                  color: AppColors.textSecondary,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppDimensions.sm),
        const Divider(color: AppColors.border, height: 1),
        const SizedBox(height: AppDimensions.sm),
        Container(
          padding: const EdgeInsets.symmetric(vertical: AppDimensions.xs, horizontal: AppDimensions.sm),
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total',
                style: AppTypography.headingSmall.copyWith(
                  fontSize: isMobile ? 18 : 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Text(
                '₱${total.toStringAsFixed(2)}',
                style: AppTypography.headingMedium.copyWith(
                  fontSize: isMobile ? 18 : 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppDimensions.lg),

        // ─── Payment Method ───────────────────────────────────────
        Text(
          'Payment Method',
          style: AppTypography.labelLarge.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
            fontSize: isMobile ? 13 : 14,
          ),
        ),
        const SizedBox(height: AppDimensions.sm),
        _buildPaymentMethodSelector(isMobile),
        const SizedBox(height: AppDimensions.lg),

        // ─── Amount Paid ──────────────────────────────────────────
        Text(
          'Amount Paid',
          style: AppTypography.labelLarge.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
            fontSize: isMobile ? 13 : 14,
          ),
        ),
        const SizedBox(height: AppDimensions.sm),
        TextFormField(
          controller: _amountController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            prefixText: '₱ ',
            prefixStyle: AppTypography.bodyLarge.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
              borderSide: BorderSide.none,
            ),
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.md,
              vertical: AppDimensions.md,
            ),
          ),
          style: AppTypography.headingMedium.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
            fontSize: isMobile ? 20 : 24,
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppDimensions.sm),

        // ─── Change / Shortage ────────────────────────────────────
        Container(
          padding: const EdgeInsets.symmetric(
            vertical: AppDimensions.md,
            horizontal: AppDimensions.md,
          ),
          decoration: BoxDecoration(
            color: displayChange >= 0
                ? AppColors.success.withValues(alpha: 0.08)
                : AppColors.error.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
            border: Border.all(
              color: displayChange >= 0
                  ? AppColors.success.withValues(alpha: 0.2)
                  : AppColors.error.withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    displayChange >= 0
                        ? PhosphorIcons.checkCircle
                        : PhosphorIcons.warning,
                    color: displayChange >= 0 ? AppColors.success : AppColors.error,
                    size: AppDimensions.iconMedium,
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Text(
                    displayChange >= 0 ? 'Change' : 'Shortage',
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              Text(
                displayChange >= 0
                    ? '₱${displayChange.toStringAsFixed(2)}'
                    : '₱${displayChange.abs().toStringAsFixed(2)}',
                style: AppTypography.headingMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: displayChange >= 0 ? AppColors.success : AppColors.error,
                  fontSize: isMobile ? 16 : 18,
                ),
              ),
            ],
          ),
        ),
        const Spacer(),

        // ─── Confirm Button ──────────────────────────────────────
        SizedBox(
          height: isMobile ? 50 : 56,
          child: ElevatedButton(
            onPressed: _isProcessing ? null : () => _handleConfirmPayment(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: (isCartEmpty || isShortage) ? AppColors.textMuted : AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
              ),
              textStyle: AppTypography.buttonText.copyWith(
                fontSize: isMobile ? 15 : 16,
                fontWeight: FontWeight.w600,
              ),
              elevation: AppDimensions.elevationLow,
            ),
            child: _isProcessing
                ? const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        PhosphorIcons.check,
                        size: AppDimensions.iconSmall,
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      Text(
                        isCartEmpty
                            ? 'Cart is empty'
                            : isShortage
                                ? 'Shortage! Increase amount'
                                : 'Confirm Payment (${items.length} items)',
                      ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: AppDimensions.sm),
        Text(
          '© ${DateTime.now().year} Retail POS',
          style: AppTypography.caption.copyWith(
            fontSize: 12,
            color: AppColors.textMuted,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  // ─── Payment Method Selector ──────────────────────────────────
  Widget _buildPaymentMethodSelector(bool isMobile) {
    return Row(
      children: _paymentMethods.keys.map((key) {
        final data = _paymentMethods[key] as Map<String, dynamic>;
        final isSelected = _paymentMethod == key;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _paymentMethod = key),
            child: Container(
              margin: const EdgeInsets.only(right: AppDimensions.sm),
              padding: EdgeInsets.symmetric(
                vertical: isMobile ? AppDimensions.sm : AppDimensions.md,
              ),
              decoration: BoxDecoration(
                gradient: isSelected ? AppColors.primaryGradient : null,
                color: isSelected ? null : AppColors.surface,
                borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.border,
                  width: isSelected ? 2 : 1,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.15),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    data['icon'] as IconData,
                    color: isSelected ? Colors.white : AppColors.textSecondary,
                    size: isMobile ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                  ),
                  const SizedBox(width: AppDimensions.xs),
                  Text(
                    data['label'] as String,
                    style: AppTypography.labelMedium.copyWith(
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                      color: isSelected ? Colors.white : AppColors.textSecondary,
                      fontSize: isMobile ? 12 : 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ─── Summary Row ──────────────────────────────────────────────
  Widget _buildSummaryRow(
    String label,
    String value, {
    bool isBold = false,
    double fontSize = 14,
    Color color = AppColors.textPrimary,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTypography.bodyMedium.copyWith(
              fontSize: fontSize,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              color: isBold ? AppColors.textPrimary : color,
            ),
          ),
          Text(
            value,
            style: AppTypography.bodyMedium.copyWith(
              fontSize: fontSize,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              color: isBold ? AppColors.primary : color,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Cart Item ──────────────────────────────────────────────────
  Widget _buildCartItem(CartItem item, {required bool isDesktop}) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 900;
    final product = item.product;
    final variant = item.variant;
    final quantity = item.quantity;
    final effectivePrice = item.effectivePrice;
    final totalPrice = item.total;

    final imageUrl = variant?.imageUrl ?? product.imageUrl;
    final isVariantArchived = variant?.isArchived ?? false;

    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: isMobile ? AppDimensions.xs : AppDimensions.sm,
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
            child: Container(
              width: isMobile ? 40 : 48,
              height: isMobile ? 40 : 48,
              color: AppColors.borderLight,
              child: imageUrl != null && imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _placeholderImage(isMobile),
                    )
                  : _placeholderImage(isMobile),
            ),
          ),
          const SizedBox(width: AppDimensions.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        product.name,
                        style: AppTypography.bodyMedium.copyWith(
                          fontSize: isMobile ? 13 : 14,
                          fontWeight: FontWeight.w500,
                          color: isVariantArchived
                              ? Colors.grey.shade500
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
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: isVariantArchived
                              ? Colors.grey.shade200
                              : AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          variant.variantName,
                          style: AppTypography.labelSmall.copyWith(
                            fontSize: 9,
                            color: isVariantArchived
                                ? Colors.grey.shade600
                                : AppColors.primary,
                            fontWeight: FontWeight.w500,
                            decoration: isVariantArchived
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ),
                      if (isVariantArchived) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'Archived',
                            style: AppTypography.labelSmall.copyWith(
                              fontSize: 8,
                              color: Colors.grey.shade700,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      '₱${effectivePrice.toStringAsFixed(2)} × $quantity',
                      style: AppTypography.bodyMedium.copyWith(
                        fontSize: isMobile ? 12 : 13,
                        color: isVariantArchived
                            ? Colors.grey.shade500
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Text(
            '₱${totalPrice.toStringAsFixed(2)}',
            style: AppTypography.bodyMedium.copyWith(
              fontSize: isMobile ? 14 : 16,
              fontWeight: FontWeight.bold,
              color: isVariantArchived
                  ? Colors.grey.shade500
                  : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholderImage(bool isMobile) {
    return Container(
      width: isMobile ? 40 : 48,
      height: isMobile ? 40 : 48,
      color: AppColors.borderLight,
      child: Icon(
        PhosphorIcons.image,
        color: AppColors.textMuted,
        size: isMobile ? AppDimensions.iconSmall : AppDimensions.iconMedium,
      ),
    );
  }

  Widget _buildEmptyCart() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Column(
          children: [
            Icon(
              PhosphorIcons.shoppingCart,
              size: 48,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: AppDimensions.sm),
            Text(
              'Your cart is empty',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Process Payment ──────────────────────────────────────────
  Future<void> _processPayment() async {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final productProvider = Provider.of<ProductProvider>(context, listen: false);

    final itemsSnapshot = List<CartItem>.from(cartProvider.items);
    final paidAmount = double.tryParse(_amountController.text) ?? 0;
    final subtotalBefore = cartProvider.subtotal;
    final discountBefore = cartProvider.discountAmount;
    final taxBefore = cartProvider.taxAmount;
    final totalBefore = cartProvider.total;

    final changeBeforeProcessing = _change;
    _cachedChange = changeBeforeProcessing;

    if (itemsSnapshot.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Your cart is empty. Add items first.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final sale = await cartProvider.checkout(
        context: context,
        paymentMethod: _paymentMethod,
        paidAmount: paidAmount,
        changeAmount: changeBeforeProcessing < 0 ? 0 : changeBeforeProcessing,
      );

      if (mounted) {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => ReceiptDialog(
            sale: sale,
            items: itemsSnapshot,
            subtotal: subtotalBefore,
            discount: discountBefore,
            tax: taxBefore,
            total: sale.total,
            paid: paidAmount,
            change: changeBeforeProcessing < 0 ? 0 : changeBeforeProcessing,
            onDone: () {
              // Refresh product list after checkout
              productProvider.loadProducts(forceRefresh: true);
              // Close the dialog
              Navigator.pop(context);
              // Close the checkout screen
              Navigator.pop(context);
            },
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isProcessing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Checkout failed: ${e.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  // ─── Handle Confirm Payment ──────────────────────────────────
  void _handleConfirmPayment(BuildContext context) {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final items = cartProvider.items;
    final total = cartProvider.total;
    final paidAmount = double.tryParse(_amountController.text) ?? 0;
    final change = paidAmount - total;

    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your cart is empty. Add items first.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (change < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Insufficient payment. Please pay at least ₱${total.toStringAsFixed(2)}.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    _processPayment();
  }
}