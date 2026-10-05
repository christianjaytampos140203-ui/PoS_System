// lib/screens/admin/tabs/OVERVIEW/WIDGETS/alerts_banner.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class AlertsBanner extends StatelessWidget {
  final List<Map<String, dynamic>> alerts;
  final bool isSmall;

  const AlertsBanner({
    super.key,
    required this.alerts,
    required this.isSmall,
  });

  @override
  Widget build(BuildContext context) {
    if (alerts.isEmpty) return const SizedBox.shrink();

    final double cardRadius = AppDimensions.radiusLarge;
    final double innerPadding = isSmall ? AppDimensions.sm : AppDimensions.md;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(cardRadius),
        border: Border.all(
          color: AppColors.error.withValues(alpha: 0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(alpha: 0.08),
            blurRadius: 12,
            spreadRadius: 1,
            offset: const Offset(0, 3),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.4),
            blurRadius: 4,
            spreadRadius: -1,
            offset: const Offset(0, -1),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(innerPadding),
        child: Row(
          children: [
            Icon(
              PhosphorIcons.warning,
              size: isSmall ? 16 : 20,
              color: AppColors.error,
            ),
            const SizedBox(width: AppDimensions.xs),
            Expanded(
              child: Wrap(
                spacing: AppDimensions.xs,
                runSpacing: AppDimensions.xxs,
                children: alerts.map((alert) {
                  final color = alert['color'] as Color;
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                      border: Border.all(
                        color: color.withValues(alpha: 0.2),
                        width: 0.5,
                      ),
                    ),
                    child: Text(
                      '${alert['title']}: ${alert['value']}',
                      style: AppTypography.caption.copyWith(
                        fontWeight: FontWeight.w500,
                        color: color,
                        fontSize: isSmall ? 10 : 11,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}