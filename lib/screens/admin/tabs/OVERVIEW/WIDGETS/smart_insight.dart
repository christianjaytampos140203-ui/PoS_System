// lib/screens/admin/tabs/OVERVIEW/WIDGETS/smart_insight.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class SmartInsights extends StatelessWidget {
  final List<Map<String, dynamic>> insights;
  final bool isSmall;
  final Color? backgroundColor;

  const SmartInsights({
    super.key,
    required this.insights,
    required this.isSmall,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    if (insights.isEmpty) {
      return const SizedBox.shrink();
    }

    final double cardRadius = isSmall ? AppDimensions.radiusLarge : AppDimensions.radiusXLarge;
    final double innerPadding = isSmall ? AppDimensions.md : AppDimensions.lg;

    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.surface,
        borderRadius: BorderRadius.circular(cardRadius),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.4),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(alpha: 0.12),
            blurRadius: 20,
            spreadRadius: 2,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.6),
            blurRadius: 6,
            spreadRadius: -1,
            offset: const Offset(0, -1),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(innerPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Header ────────────────────────────────────────────
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.info.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    PhosphorIcons.lightbulb,
                    size: isSmall ? 14 : 18,
                    color: AppColors.info,
                  ),
                ),
                const SizedBox(width: AppDimensions.xs),
                Text(
                  'Insights',
                  style: AppTypography.headlineSmall.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: isSmall ? 14 : 16,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),

            // ─── Insights List ────────────────────────────────────
            ...insights.map((insight) {
              final color = insight['color'] as Color;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppDimensions.xs),
                child: Container(
                  padding: const EdgeInsets.all(AppDimensions.sm),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                    border: Border.all(
                      color: color.withValues(alpha: 0.2),
                      width: 0.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(insight['icon'], color: color, size: 16),
                      const SizedBox(width: AppDimensions.xs),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              insight['title'],
                              style: AppTypography.bodyMedium.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                                fontSize: isSmall ? 12 : 13,
                              ),
                            ),
                            Text(
                              insight['description'],
                              style: AppTypography.caption.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: isSmall ? 9 : 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () {},
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: AppDimensions.xs),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          insight['action'],
                          style: AppTypography.labelMedium.copyWith(
                            color: color,
                            fontWeight: FontWeight.w600,
                            fontSize: isSmall ? 10 : 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}