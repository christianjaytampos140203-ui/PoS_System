// lib/screens/admin/tabs/OVERVIEW/WIDGETS/recent_activity.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class RecentActivity extends StatelessWidget {
  final List<Map<String, dynamic>> events;
  final bool isSmall;
  final Color? backgroundColor;

  const RecentActivity({
    super.key,
    required this.events,
    required this.isSmall,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final displayedEvents = events.take(5).toList();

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
                Icon(
                  PhosphorIcons.clock,
                  size: isSmall ? 16 : 20,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: AppDimensions.xs),
                Text(
                  'Recent Activity',
                  style: AppTypography.headlineSmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    fontSize: isSmall ? 14 : 16,
                  ),
                ),
                const Spacer(),
                if (events.isNotEmpty)
                  Text(
                    '${events.length} events',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textMuted,
                      fontSize: isSmall ? 9 : 10,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),

            // ─── Events List ──────────────────────────────────────
            if (displayedEvents.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppDimensions.md),
                  child: Text(
                    'No recent activity',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textMuted,
                      fontSize: isSmall ? 12 : 14,
                    ),
                  ),
                ),
              )
            else
              ...displayedEvents.asMap().entries.map((entry) {
                final index = entry.key;
                final event = entry.value;
                final isLast = index == displayedEvents.length - 1;

                return GestureDetector(
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'More details for: ${event['title']}',
                          style: const TextStyle(color: Colors.white),
                        ),
                        backgroundColor: AppColors.primary,
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                  child: Container(
                    margin: EdgeInsets.only(bottom: isLast ? 0 : AppDimensions.xs),
                    padding: const EdgeInsets.all(AppDimensions.xs),
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(
                          color: event['color'] as Color,
                          width: 3,
                        ),
                      ),
                      borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                      color: AppColors.surfaceVariant.withValues(alpha: 0.3),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 2),
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: (event['color'] as Color).withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            event['icon'],
                            size: isSmall ? 14 : 16,
                            color: event['color'],
                          ),
                        ),
                        const SizedBox(width: AppDimensions.xs),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                event['title'],
                                style: AppTypography.bodyMedium.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                  fontSize: isSmall ? 12 : 13,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                event['subtitle'],
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.textSecondary,
                                  fontSize: isSmall ? 9 : 10,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            DateFormat('hh:mm a').format(event['time']),
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textMuted,
                              fontSize: isSmall ? 8 : 9,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),

            // ─── View All Button ──────────────────────────────────
            if (events.length > 5)
              Padding(
                padding: const EdgeInsets.only(top: AppDimensions.sm),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Navigate to full activity log'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                        side: BorderSide(
                          color: AppColors.primary.withValues(alpha: 0.2),
                          width: 0.5,
                        ),
                      ),
                    ),
                    child: Text(
                      'View All',
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w500,
                        fontSize: isSmall ? 10 : 12,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}