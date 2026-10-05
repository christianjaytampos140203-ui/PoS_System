// lib/screens/cashier/checkout_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/screens/responsive/responsive_breakpoints.dart';
import 'package:retail_pos/screens/responsive/responsive_widgets.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../theme/app_dimensions.dart';
import '../../providers/cart_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/status_service.dart';
import 'widgets/receipt_dialog.dart';
import 'widgets/payment_method_selector.dart';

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

    final screenType = ResponsiveBreakpoints.getScreenType(context);
    final isMobile = screenType == ScreenType.smallMobile || screenType == ScreenType.largeMobile;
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
              fontSize: ResponsiveValue<double>(
                smallMobile: 16,
                largeMobile: 18,
                tablet: 20,
                smallDesktop: 20,
                desktop: 20,
                ultraWide: 22,
              ).resolve(context),
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          backgroundColor: AppColors.surface,
          elevation: AppDimensions.elevationNone,
          leading: IconButton(
            icon: const Icon(PhosphorIcons.x, color: AppColors.textSecondary),
            onPressed: _isProcessing ? null : () => Navigator.pop(context),
          ),
          actions: [
            TextButton(
              onPressed: _isProcessing ? null : () => cartProvider.clearCart(),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.error,
                textStyle: AppTypography.bodyMedium.copyWith(
                  color: AppColors.error,
                  fontSize: ResponsiveValue<double>(
                    smallMobile: 12,
                    largeMobile: 13,
                    tablet: 14,
                    smallDesktop: 14,
                    desktop: 14,
                    ultraWide: 15,
                  ).resolve(context),
                  fontWeight: FontWeight.w500,
                ),
              ),
              child: const Text('Clear Cart'),
            ),
          ],
        ),
        body: Stack(
          children: [
            isMobile
                ? _buildMobileLayout(
                    items, subtotal, discount, tax, total, cartProvider, isCartEmpty, isShortage)
                : _buildDesktopLayout(
                    items, subtotal, discount, tax, total, cartProvider, isCartEmpty, isShortage),
            if (_isProcessing) _buildProcessingOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildProcessingOverlay() {
    final double fontSize = ResponsiveValue<double>(
      smallMobile: 16,
      largeMobile: 18,
      tablet: 20,
      smallDesktop: 20,
      desktop: 20,
      ultraWide: 22,
    ).resolve(context);

    return Container(
      color: AppColors.cardShadow.withValues(alpha: 0.5),
      child: Center(
        child: Container(
          padding: ResponsiveValue<EdgeInsets>(
            smallMobile: const EdgeInsets.all(AppDimensions.lg),
            largeMobile: const EdgeInsets.all(AppDimensions.xl),
            tablet: const EdgeInsets.all(AppDimensions.xl2),
            smallDesktop: const EdgeInsets.all(AppDimensions.xl2),
            desktop: const EdgeInsets.all(AppDimensions.xl2),
            ultraWide: const EdgeInsets.all(AppDimensions.xl3),
          ).resolve(context),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(
              ResponsiveValue<double>(
                smallMobile: AppDimensions.radiusLarge,
                largeMobile: AppDimensions.radiusXLarge,
                tablet: AppDimensions.radiusXLarge,
                smallDesktop: AppDimensions.radiusXLarge,
                desktop: AppDimensions.radiusXLarge,
                ultraWide: AppDimensions.radiusXXLarge,
              ).resolve(context),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.cardShadow.withValues(alpha: 0.1),
                blurRadius: AppDimensions.elevationXXHigh,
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
                  fontSize: fontSize,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppDimensions.xs),
              Text(
                'Please wait while we complete your transaction.',
                style: AppTypography.bodyMedium.copyWith(
                  fontSize: ResponsiveValue<double>(
                    smallMobile: 13,
                    largeMobile: 14,
                    tablet: 14,
                    smallDesktop: 14,
                    desktop: 14,
                    ultraWide: 15,
                  ).resolve(context),
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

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
            padding: ResponsiveValue<EdgeInsets>(
              smallMobile: const EdgeInsets.all(AppDimensions.md),
              largeMobile: const EdgeInsets.all(AppDimensions.md),
              tablet: const EdgeInsets.all(AppDimensions.lg),
              smallDesktop: const EdgeInsets.all(AppDimensions.lg),
              desktop: const EdgeInsets.all(AppDimensions.lg),
              ultraWide: const EdgeInsets.all(AppDimensions.xl),
            ).resolve(context),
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
            padding: ResponsiveValue<EdgeInsets>(
              smallMobile: const EdgeInsets.all(AppDimensions.md),
              largeMobile: const EdgeInsets.all(AppDimensions.md),
              tablet: const EdgeInsets.all(AppDimensions.lg),
              smallDesktop: const EdgeInsets.all(AppDimensions.lg),
              desktop: const EdgeInsets.all(AppDimensions.lg),
              ultraWide: const EdgeInsets.all(AppDimensions.xl),
            ).resolve(context),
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
            padding: ResponsiveValue<EdgeInsets>(
              smallMobile: const EdgeInsets.all(AppDimensions.md),
              largeMobile: const EdgeInsets.all(AppDimensions.md),
              tablet: const EdgeInsets.all(AppDimensions.md),
              smallDesktop: const EdgeInsets.all(AppDimensions.md),
              desktop: const EdgeInsets.all(AppDimensions.md),
              ultraWide: const EdgeInsets.all(AppDimensions.md),
            ).resolve(context),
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
            padding: ResponsiveValue<EdgeInsets>(
              smallMobile: const EdgeInsets.all(AppDimensions.md),
              largeMobile: const EdgeInsets.all(AppDimensions.md),
              tablet: const EdgeInsets.all(AppDimensions.md),
              smallDesktop: const EdgeInsets.all(AppDimensions.md),
              desktop: const EdgeInsets.all(AppDimensions.md),
              ultraWide: const EdgeInsets.all(AppDimensions.md),
            ).resolve(context),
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

  Widget _buildOrderItemsHeader(List<CartItem> items, {required bool isMobile}) {
    final double iconSize = ResponsiveValue<double>(
      smallMobile: AppDimensions.iconSmall,
      largeMobile: AppDimensions.iconSmall,
      tablet: AppDimensions.iconMedium,
      smallDesktop: AppDimensions.iconMedium,
      desktop: AppDimensions.iconMedium,
      ultraWide: AppDimensions.iconMedium,
    ).resolve(context);

    final double fontSize = ResponsiveValue<double>(
      smallMobile: 14,
      largeMobile: 15,
      tablet: 16,
      smallDesktop: 18,
      desktop: 18,
      ultraWide: 20,
    ).resolve(context);

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(AppDimensions.sm),
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
          ),
          child: Icon(
            PhosphorIcons.list,
            size: iconSize,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: AppDimensions.sm),
        Text(
          'Order Items',
          style: AppTypography.headingSmall.copyWith(
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm, vertical: AppDimensions.xxs),
          decoration: BoxDecoration(
            color: AppColors.borderLight,
            borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
          ),
          child: Text(
            '${items.length} item${items.length > 1 ? 's' : ''}',
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
              fontSize: ResponsiveValue<double>(
                smallMobile: 10,
                largeMobile: 11,
                tablet: 12,
                smallDesktop: 12,
                desktop: 12,
                ultraWide: 13,
              ).resolve(context),
            ),
          ),
        ),
      ],
    );
  }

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

    final double fontSize = ResponsiveValue<double>(
      smallMobile: 12,
      largeMobile: 13,
      tablet: 14,
      smallDesktop: 14,
      desktop: 14,
      ultraWide: 15,
    ).resolve(context);

    final double headingFontSize = ResponsiveValue<double>(
      smallMobile: 14,
      largeMobile: 15,
      tablet: 16,
      smallDesktop: 18,
      desktop: 18,
      ultraWide: 20,
    ).resolve(context);

    final double buttonHeight = ResponsiveValue<double>(
      smallMobile: 48,
      largeMobile: 50,
      tablet: 54,
      smallDesktop: 56,
      desktop: 56,
      ultraWide: 60,
    ).resolve(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppDimensions.sm),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
              ),
              child: Icon(
                PhosphorIcons.receipt,
                size: ResponsiveValue<double>(
                  smallMobile: AppDimensions.iconSmall,
                  largeMobile: AppDimensions.iconSmall,
                  tablet: AppDimensions.iconMedium,
                  smallDesktop: AppDimensions.iconMedium,
                  desktop: AppDimensions.iconMedium,
                  ultraWide: AppDimensions.iconMedium,
                ).resolve(context),
                color: Colors.white,
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            Text(
              'Order Summary',
              style: AppTypography.headingSmall.copyWith(
                fontSize: headingFontSize,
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
                const SizedBox(height: AppDimensions.xxs),
                _buildSummaryRow(
                  'Discount (${cartProvider.isDiscountPercentage ? '${cartProvider.discount.toInt()}%' : '₱${cartProvider.discount.toStringAsFixed(2)}'})',
                  '-₱${discount.toStringAsFixed(2)}',
                  color: AppColors.error,
                ),
              ],
              if (cartProvider.applyTax) ...[
                const SizedBox(height: AppDimensions.xxs),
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
                  fontSize: ResponsiveValue<double>(
                    smallMobile: 16,
                    largeMobile: 17,
                    tablet: 18,
                    smallDesktop: 20,
                    desktop: 20,
                    ultraWide: 22,
                  ).resolve(context),
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Text(
                '₱${total.toStringAsFixed(2)}',
                style: AppTypography.headingMedium.copyWith(
                  fontSize: ResponsiveValue<double>(
                    smallMobile: 16,
                    largeMobile: 17,
                    tablet: 18,
                    smallDesktop: 20,
                    desktop: 20,
                    ultraWide: 22,
                  ).resolve(context),
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppDimensions.lg),

        // Payment Method
        Text(
          'Payment Method',
          style: AppTypography.labelLarge.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
            fontSize: fontSize,
          ),
        ),
        const SizedBox(height: AppDimensions.sm),
        PaymentMethodSelector(
          selectedMethod: _paymentMethod,
          onChanged: (method) => setState(() => _paymentMethod = method),
          isMobile: isMobile,
        ),
        const SizedBox(height: AppDimensions.lg),

        // Amount Paid
        Text(
          'Amount Paid',
          style: AppTypography.labelLarge.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
            fontSize: fontSize,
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
            fontSize: ResponsiveValue<double>(
              smallMobile: 18,
              largeMobile: 20,
              tablet: 22,
              smallDesktop: 24,
              desktop: 24,
              ultraWide: 26,
            ).resolve(context),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppDimensions.sm),

        // ─── REDESIGNED Change / Shortage Card ──────────────────────
        _buildChangeCard(displayChange),

        const Spacer(),

        // Confirm Button
        SizedBox(
          height: buttonHeight,
          child: ElevatedButton(
            onPressed: _isProcessing ? null : () => _handleConfirmPayment(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: (isCartEmpty || isShortage) ? AppColors.textMuted : AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
              ),
              textStyle: AppTypography.buttonText.copyWith(
                fontSize: ResponsiveValue<double>(
                  smallMobile: 14,
                  largeMobile: 15,
                  tablet: 16,
                  smallDesktop: 16,
                  desktop: 16,
                  ultraWide: 17,
                ).resolve(context),
                fontWeight: FontWeight.w600,
              ),
              elevation: AppDimensions.elevationNone,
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
            fontSize: ResponsiveValue<double>(
              smallMobile: 10,
              largeMobile: 11,
              tablet: 12,
              smallDesktop: 12,
              desktop: 12,
              ultraWide: 13,
            ).resolve(context),
            color: AppColors.textMuted,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  // ─── Redesigned Change Card ──────────────────────────────────────
  Widget _buildChangeCard(double changeAmount) {
    final bool isZero = changeAmount == 0;
    final bool isPositive = changeAmount > 0;
    final bool isNegative = changeAmount < 0;

    String label;
    String subtitle;
    LinearGradient gradient;
    IconData icon;

    if (isZero) {
      label = 'Exact Change';
      subtitle = 'No change required';
      gradient = AppColors.neutralGradient;
      icon = PhosphorIcons.checkCircle;
    } else if (isPositive) {
      label = 'Change';
      subtitle = 'Amount to return to customer';
      gradient = AppColors.successGradient;
      icon = PhosphorIcons.checkCircle;
    } else {
      label = 'Shortage';
      subtitle = 'Additional amount needed';
      gradient = AppColors.errorGradient;
      icon = PhosphorIcons.warning;
    }

    final amount = isNegative ? changeAmount.abs() : changeAmount;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: AppDimensions.sm),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        boxShadow: [
          BoxShadow(
            color: (isPositive || isZero)
                ? AppColors.success.withValues(alpha: 0.3)
                : AppColors.error.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  color: Colors.white,
                  size: 28,
                ),
                const SizedBox(width: AppDimensions.sm),
                Text(
                  label,
                  style: AppTypography.headingMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  '₱${amount.toStringAsFixed(2)}',
                  style: AppTypography.displayMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    shadows: [
                      Shadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: AppTypography.bodyMedium.copyWith(
                color: Colors.white.withValues(alpha: 0.9),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(
    String label,
    String value, {
    bool isBold = false,
    double fontSize = 14,
    Color color = AppColors.textPrimary,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppDimensions.xxs),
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

  Widget _buildCartItem(CartItem item, {required bool isDesktop}) {
    final screenType = ResponsiveBreakpoints.getScreenType(context);
    final isMobile = screenType == ScreenType.smallMobile || screenType == ScreenType.largeMobile;
    final product = item.product;
    final variant = item.variant;
    final quantity = item.quantity;
    final effectivePrice = item.effectivePrice;
    final totalPrice = item.total;

    final imageUrl = variant?.imageUrl ?? product.imageUrl;
    final isVariantArchived = variant?.isArchived ?? false;

    final double imageSize = ResponsiveValue<double>(
      smallMobile: 36,
      largeMobile: 40,
      tablet: 44,
      smallDesktop: 48,
      desktop: 48,
      ultraWide: 52,
    ).resolve(context);

    final double nameFontSize = ResponsiveValue<double>(
      smallMobile: 12,
      largeMobile: 13,
      tablet: 14,
      smallDesktop: 14,
      desktop: 14,
      ultraWide: 15,
    ).resolve(context);

    final double priceFontSize = ResponsiveValue<double>(
      smallMobile: 13,
      largeMobile: 14,
      tablet: 15,
      smallDesktop: 16,
      desktop: 16,
      ultraWide: 17,
    ).resolve(context);

    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: ResponsiveValue<double>(
          smallMobile: AppDimensions.xs,
          largeMobile: AppDimensions.xs,
          tablet: AppDimensions.sm,
          smallDesktop: AppDimensions.sm,
          desktop: AppDimensions.sm,
          ultraWide: AppDimensions.sm,
        ).resolve(context),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
            child: Container(
              width: imageSize,
              height: imageSize,
              color: AppColors.borderLight,
              child: imageUrl != null && imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _placeholderImage(imageSize),
                    )
                  : _placeholderImage(imageSize),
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
                          fontSize: nameFontSize,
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
                      const SizedBox(width: AppDimensions.xs),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.xs, vertical: AppDimensions.xxxs),
                        decoration: BoxDecoration(
                          color: isVariantArchived
                              ? Colors.grey.shade200
                              : AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(AppDimensions.radiusXSmall),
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
                        const SizedBox(width: AppDimensions.xs),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: AppDimensions.xs, vertical: AppDimensions.xxxs),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(AppDimensions.radiusXSmall),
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
                const SizedBox(height: AppDimensions.xxs),
                Row(
                  children: [
                    Text(
                      '₱${effectivePrice.toStringAsFixed(2)} × $quantity',
                      style: AppTypography.bodyMedium.copyWith(
                        fontSize: ResponsiveValue<double>(
                          smallMobile: 11,
                          largeMobile: 12,
                          tablet: 13,
                          smallDesktop: 13,
                          desktop: 13,
                          ultraWide: 14,
                        ).resolve(context),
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
              fontSize: priceFontSize,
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

  Widget _placeholderImage(double size) {
    return Container(
      width: size,
      height: size,
      color: AppColors.borderLight,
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

  Widget _buildEmptyCart() {
    final double iconSize = ResponsiveValue<double>(
      smallMobile: 36,
      largeMobile: 40,
      tablet: 48,
      smallDesktop: 48,
      desktop: 48,
      ultraWide: 56,
    ).resolve(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Column(
          children: [
            Icon(
              PhosphorIcons.shoppingCart,
              size: iconSize,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: AppDimensions.sm),
            Text(
              'Your cart is empty',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
                fontSize: ResponsiveValue<double>(
                  smallMobile: 13,
                  largeMobile: 14,
                  tablet: 14,
                  smallDesktop: 14,
                  desktop: 14,
                  ultraWide: 15,
                ).resolve(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Fire-and-forget status update (logs removed) ─────────────────
  Future<void> _processPayment() async {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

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

      // Fire-and-forget: Update last activity in the background (silent)
      if (mounted) {
        final userId = authProvider.user?.id;
        if (userId != null) {
          unawaited(
            StatusService().updateLastActivity(userId).catchError((_) {})
          );
        }
      }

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
              Navigator.pop(context);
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