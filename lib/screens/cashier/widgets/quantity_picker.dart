// lib/screens/cashier/widgets/quantity_picker.dart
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

class QuantityPicker extends StatefulWidget {
  final Product product;
  final int availableStock;

  const QuantityPicker({
    super.key,
    required this.product,
    required this.availableStock,
  });

  @override
  State<QuantityPicker> createState() => _QuantityPickerState();
}

class _QuantityPickerState extends State<QuantityPicker> {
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
    final screenType = ResponsiveBreakpoints.getScreenType(context);
    final isSmall = screenType == ScreenType.smallMobile || screenType == ScreenType.largeMobile;

    final double dialogWidth = ResponsiveValue<double>(
      smallMobile: double.infinity,
      largeMobile: 320,
      tablet: 340,
      smallDesktop: 340,
      desktop: 340,
      ultraWide: 360,
    ).resolve(context);

    final double keySize = ResponsiveValue<double>(
      smallMobile: 48,
      largeMobile: 52,
      tablet: 56,
      smallDesktop: 56,
      desktop: 56,
      ultraWide: 60,
    ).resolve(context);

    final double fontSize = ResponsiveValue<double>(
      smallMobile: 40,
      largeMobile: 44,
      tablet: 48,
      smallDesktop: 48,
      desktop: 48,
      ultraWide: 52,
    ).resolve(context);

    final double keyFontSize = ResponsiveValue<double>(
      smallMobile: 20,
      largeMobile: 22,
      tablet: 24,
      smallDesktop: 24,
      desktop: 24,
      ultraWide: 26,
    ).resolve(context);

    final double maxQuantity = widget.availableStock as double;
    final bool canConfirm = quantity > 0 && quantity <= maxQuantity;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
      ),
      elevation: AppDimensions.elevationHigh,
      insetPadding: const EdgeInsets.all(AppDimensions.md),
      child: Container(
        width: dialogWidth,
        padding: const EdgeInsets.all(AppDimensions.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Info
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.product.name,
                        style: AppTypography.headingMedium.copyWith(
                          fontSize: ResponsiveValue<double>(
                            smallMobile: 16,
                            largeMobile: 17,
                            tablet: 18,
                            smallDesktop: 18,
                            desktop: 18,
                            ultraWide: 20,
                          ).resolve(context),
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppDimensions.xxs),
                      Text(
                        'Available: ${widget.availableStock}',
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: ResponsiveValue<double>(
                            smallMobile: 12,
                            largeMobile: 13,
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
                IconButton(
                  icon: const Icon(PhosphorIcons.x, size: 20),
                  onPressed: () => Navigator.pop(context),
                  color: AppColors.textMuted,
                  splashRadius: 20,
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.md),
            // Quantity Display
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
                    fontSize: fontSize,
                    fontWeight: FontWeight.bold,
                    color: quantity > 0 ? AppColors.primary : AppColors.textMuted,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            // Keypad
            Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildKey('1', keySize, keyFontSize),
                    _buildKey('2', keySize, keyFontSize),
                    _buildKey('3', keySize, keyFontSize),
                  ],
                ),
                const SizedBox(height: AppDimensions.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildKey('4', keySize, keyFontSize),
                    _buildKey('5', keySize, keyFontSize),
                    _buildKey('6', keySize, keyFontSize),
                  ],
                ),
                const SizedBox(height: AppDimensions.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildKey('7', keySize, keyFontSize),
                    _buildKey('8', keySize, keyFontSize),
                    _buildKey('9', keySize, keyFontSize),
                  ],
                ),
                const SizedBox(height: AppDimensions.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildKey('0', keySize, keyFontSize),
                    _buildBackspaceKey(keySize, keyFontSize),
                    _buildClearKey(keySize, keyFontSize),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.md),
            // Actions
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
                                margin: const EdgeInsets.only(top: AppDimensions.xl3, left: AppDimensions.md, right: AppDimensions.md),
                                padding: EdgeInsets.zero,
                                backgroundColor: AppColors.primary.withValues(alpha: 0.9),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
                                ),
                                duration: const Duration(milliseconds: 1200),
                                elevation: AppDimensions.elevationNone,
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
                      textStyle: AppTypography.buttonText.copyWith(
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
                    child: Text(
                      canConfirm ? 'Add $quantity' : 'Invalid',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.xs),
            Center(
              child: Text(
                'Max: $maxQuantity',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                  fontSize: ResponsiveValue<double>(
                    smallMobile: 11,
                    largeMobile: 12,
                    tablet: 12,
                    smallDesktop: 12,
                    desktop: 12,
                    ultraWide: 13,
                  ).resolve(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKey(String digit, double size, double fontSize) {
    return SizedBox(
      width: size,
      height: size,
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
                fontSize: fontSize,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBackspaceKey(double size, double fontSize) {
    return SizedBox(
      width: size,
      height: size,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        child: InkWell(
          onTap: _backspace,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
          child: Center(
            child: Icon(
              PhosphorIcons.caretLeft,
              size: fontSize + 4,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildClearKey(double size, double fontSize) {
    return SizedBox(
      width: size,
      height: size,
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
                fontSize: fontSize,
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