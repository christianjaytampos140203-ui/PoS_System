// lib/screens/admin/tabs/SALES/WIDGETS/sales_header.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';

class SalesHeader extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onRefresh;
  final VoidCallback onExport;

  const SalesHeader({
    super.key,
    required this.isLoading,
    required this.onRefresh,
    required this.onExport,
  });

  @override
  Widget build(BuildContext context) {
    final isSmall = MediaQuery.of(context).size.width < 600;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(

        ),
        Row(
          children: [
            IconButton(
              icon: Icon(
                PhosphorIcons.arrowsClockwise,
                size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                color: AppColors.textSecondary,
              ),
              onPressed: isLoading ? null : onRefresh,
              tooltip: 'Refresh',
            ),
            const SizedBox(width: AppDimensions.xs),
            IconButton(
              icon: Icon(
                PhosphorIcons.download,
                size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                color: AppColors.textSecondary,
              ),
              onPressed: isLoading ? null : onExport,
              tooltip: 'Export',
            ),
          ],
        ),
      ],
    );
  }
}