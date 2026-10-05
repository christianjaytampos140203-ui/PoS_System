// lib/screens/cashier/widgets/payment_method_selector.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/screens/responsive/responsive_widgets.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../theme/app_dimensions.dart';

class PaymentMethodSelector extends StatelessWidget {
  final String selectedMethod;
  final ValueChanged<String> onChanged;
  final bool isMobile;

   PaymentMethodSelector({
    super.key,
    required this.selectedMethod,
    required this.onChanged,
    required this.isMobile,
  });

  final Map<String, Map<String, dynamic>> _methods = {
    'cash': {'icon': PhosphorIcons.money, 'label': 'Cash'},
    'card': {'icon': PhosphorIcons.creditCard, 'label': 'Card'},
    'gcash': {'icon': PhosphorIcons.phone, 'label': 'GCash'},
  };

  @override
  Widget build(BuildContext context) {
    final double verticalPadding = ResponsiveValue<double>(
      smallMobile: AppDimensions.sm,
      largeMobile: AppDimensions.sm,
      tablet: AppDimensions.md,
      smallDesktop: AppDimensions.md,
      desktop: AppDimensions.md,
      ultraWide: AppDimensions.md,
    ).resolve(context);

    final double fontSize = ResponsiveValue<double>(
      smallMobile: 11,
      largeMobile: 12,
      tablet: 13,
      smallDesktop: 13,
      desktop: 13,
      ultraWide: 14,
    ).resolve(context);

    final double iconSize = ResponsiveValue<double>(
      smallMobile: AppDimensions.iconSmall,
      largeMobile: AppDimensions.iconSmall,
      tablet: AppDimensions.iconMedium,
      smallDesktop: AppDimensions.iconMedium,
      desktop: AppDimensions.iconMedium,
      ultraWide: AppDimensions.iconMedium,
    ).resolve(context);

    return Row(
      children: _methods.keys.map((key) {
        final data = _methods[key]!;
        final isSelected = selectedMethod == key;
        return Expanded(
          child: GestureDetector(
            onTap: () => onChanged(key),
            child: Container(
              margin: const EdgeInsets.only(right: AppDimensions.sm),
              padding: EdgeInsets.symmetric(
                vertical: verticalPadding,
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
                          blurRadius: AppDimensions.elevationHigh,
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
                    size: iconSize,
                  ),
                  const SizedBox(width: AppDimensions.xs),
                  Text(
                    data['label'] as String,
                    style: AppTypography.labelMedium.copyWith(
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                      color: isSelected ? Colors.white : AppColors.textSecondary,
                      fontSize: fontSize,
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
}