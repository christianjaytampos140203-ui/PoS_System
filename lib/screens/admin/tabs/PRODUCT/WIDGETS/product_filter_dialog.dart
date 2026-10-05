import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../../../theme/app_colors.dart';
import '../../../../../theme/app_typography.dart';
import '../../../../../theme/app_dimensions.dart';

class ProductFilterDialog extends StatefulWidget {
  final String currentSearchField;
  final Function(String) onApply;

  const ProductFilterDialog({
    super.key,
    required this.currentSearchField,
    required this.onApply,
  });

  @override
  State<ProductFilterDialog> createState() => _ProductFilterDialogState();
}

class _ProductFilterDialogState extends State<ProductFilterDialog> {
  late String _selectedField;

  final List<Map<String, dynamic>> _filterOptions = [
    {'label': 'Product Name', 'value': 'name', 'icon': PhosphorIcons.textT},
    {'label': 'Category', 'value': 'category', 'icon': PhosphorIcons.folder},
    {'label': 'Barcode', 'value': 'barcode', 'icon': PhosphorIcons.barcode},
  ];

  @override
  void initState() {
    super.initState();
    _selectedField = widget.currentSearchField;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
      ),
      title: Row(
        children: [
          Icon(PhosphorIcons.funnel, color: AppColors.primary),
          const SizedBox(width: AppDimensions.sm),
          Text(
            'Search Filter',
            style: AppTypography.headingMedium,
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Search by:',
            style: AppTypography.labelLarge.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          ..._filterOptions.map((option) {
            final isSelected = _selectedField == option['value'];
            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedField = option['value'];
                });
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: AppDimensions.sm),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.md,
                  vertical: AppDimensions.sm,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary.withValues(alpha: 0.08)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.border,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      option['icon'],
                      color: isSelected ? AppColors.primary : AppColors.textSecondary,
                      size: AppDimensions.iconSmall,
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    Text(
                      option['label'],
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                        color: isSelected ? AppColors.primary : AppColors.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    if (isSelected)
                      Icon(
                        PhosphorIcons.check,
                        color: AppColors.primary,
                        size: AppDimensions.iconSmall,
                      ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            widget.onApply(_selectedField);
            Navigator.pop(context);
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
  }
}