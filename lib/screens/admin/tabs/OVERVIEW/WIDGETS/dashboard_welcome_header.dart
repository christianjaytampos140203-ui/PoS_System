// lib/screens/admin/tabs/OVERVIEW/WIDGETS/dashboard_welcome_header.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:provider/provider.dart';
import 'package:retail_pos/providers/auth_provider.dart';
import 'package:retail_pos/providers/product_provider.dart';
import 'package:retail_pos/providers/sales_provider.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class WelcomeHeader extends StatelessWidget {
  final String displayName;
  final String? avatarUrl;
  final int healthScore;
  final Map<String, double> healthComponents;
  final bool isSmall;
  final VoidCallback onRefresh;

  const WelcomeHeader({
    super.key,
    required this.displayName,
    this.avatarUrl,
    required this.healthScore,
    required this.healthComponents,
    required this.isSmall,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final productProvider = context.watch<ProductProvider>();
    final salesProvider = context.watch<SalesProvider>();

    final role = auth.user?.role ?? 'User';
    final totalProducts = productProvider.products.length;
    final lowStockCount = productProvider.lowStockCount;
    final todaySales = salesProvider.todaySales;

    final hour = DateTime.now().hour;
    String greeting;
    if (hour < 12) {
      greeting = 'Good Morning';
    } else if (hour < 17) {
      greeting = 'Good Afternoon';
    } else {
      greeting = 'Good Evening';
    }

    final dateFormat = DateFormat('EEE, MMM d, yyyy');
    final timeFormat = DateFormat('h:mm a');
    final now = DateTime.now();

    final healthColor = healthScore >= 70
        ? AppColors.success
        : healthScore >= 40
            ? AppColors.warning
            : AppColors.error;

    final topComponents = healthComponents.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top3 = topComponents.take(3).toList();

    final double cardRadius = isSmall ? AppDimensions.radiusLarge : AppDimensions.radiusXLarge;
    final double innerPadding = isSmall ? AppDimensions.md : AppDimensions.lg;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface, // solid white background
        borderRadius: BorderRadius.circular(cardRadius),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.4),
          width: 1,
        ),
        boxShadow: [
          // Main shadow – deeper and more visible
          BoxShadow(
            color: AppColors.shadow.withValues(alpha: 0.12),
            blurRadius: 20,
            spreadRadius: 2,
            offset: const Offset(0, 6),
          ),
          // Glossy highlight (shiny top edge)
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
            // ─── Top Row: Avatar, Greeting, Health, Refresh ──────
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Avatar
                Container(
                  width: isSmall ? 44 : 56,
                  height: isSmall ? 44 : 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary.withValues(alpha: 0.08),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      width: 2,
                    ),
                  ),
                  child: ClipOval(
                    child: avatarUrl != null && avatarUrl!.isNotEmpty
                        ? Image.network(
                            avatarUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _avatarFallback(displayName, isSmall),
                          )
                        : _avatarFallback(displayName, isSmall),
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),

                // Greeting & Name
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        greeting,
                        style: AppTypography.labelMedium.copyWith(
                          color: AppColors.textMuted,
                          fontSize: isSmall ? 11 : 13,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              displayName,
                              style: AppTypography.headlineSmall.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: isSmall ? 16 : 22,
                                letterSpacing: -0.4,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: AppDimensions.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.15),
                                width: 0.5,
                              ),
                            ),
                            child: Text(
                              role,
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                                fontSize: isSmall ? 8 : 10,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${dateFormat.format(now)}  ·  ${timeFormat.format(now)}',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textMuted,
                          fontSize: isSmall ? 10 : 12,
                        ),
                      ),
                    ],
                  ),
                ),

                // Health Circle + Refresh
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: isSmall ? 44 : 52,
                          height: isSmall ? 44 : 52,
                          child: CircularProgressIndicator(
                            value: healthScore / 100,
                            strokeWidth: isSmall ? 4 : 5,
                            backgroundColor: AppColors.border.withValues(alpha: 0.3),
                            color: healthColor,
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$healthScore%',
                              style: AppTypography.labelLarge.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: isSmall ? 11 : 14,
                              ),
                            ),
                            Text(
                              'Health',
                              style: AppTypography.labelXSmall.copyWith(
                                color: AppColors.textMuted,
                                fontSize: isSmall ? 7 : 8,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.xxs),
                    Material(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusCircle),
                      child: InkWell(
                        onTap: onRefresh,
                        borderRadius: BorderRadius.circular(AppDimensions.radiusCircle),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(
                            PhosphorIcons.arrowsClockwise,
                            size: isSmall ? 14 : 16,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: AppDimensions.md),

            // ─── Stats Row (Products, Low Stock, Today's Sales) ──
            Row(
              children: [
                _statItem(
                  icon: PhosphorIcons.package,
                  label: 'Products',
                  value: '$totalProducts',
                  color: AppColors.textPrimary,
                ),
                const SizedBox(width: AppDimensions.sm),
                _statItem(
                  icon: PhosphorIcons.warning,
                  label: 'Low Stock',
                  value: '$lowStockCount',
                  color: lowStockCount > 0 ? AppColors.warning : AppColors.textMuted,
                ),
                const SizedBox(width: AppDimensions.sm),
                _statItem(
                  icon: PhosphorIcons.receipt,
                  label: 'Today\'s Sales',
                  value: '₱${todaySales.toStringAsFixed(2)}',
                  color: todaySales > 0 ? AppColors.success : AppColors.textMuted,
                ),
                const Spacer(),
              ],
            ),

            // ─── Health Components (Top 3) ──────────────────────
            if (top3.isNotEmpty) ...[
              const SizedBox(height: AppDimensions.sm),
              Wrap(
                spacing: AppDimensions.xs,
                runSpacing: AppDimensions.xs,
                children: top3.map((entry) {
                  return _healthChip(
                    label: entry.key,
                    value: entry.value,
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ─── Helper Widgets ─────────────────────────────────────────────

  Widget _avatarFallback(String name, bool isSmall) {
    return Center(
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : 'U',
        style: AppTypography.headingMedium.copyWith(
          color: AppColors.primary,
          fontSize: isSmall ? 18 : 24,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _statItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppDimensions.xs, horizontal: AppDimensions.xs),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
          color: AppColors.surfaceVariant.withValues(alpha: 0.4),
          border: Border.all(
            color: AppColors.border.withValues(alpha: 0.2),
            width: 0.5,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: isSmall ? 14 : 16, color: AppColors.textMuted),
            const SizedBox(width: AppDimensions.xxs),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.textMuted,
                      fontSize: isSmall ? 8 : 9,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    value,
                    style: AppTypography.labelLarge.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                      fontSize: isSmall ? 12 : 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _healthChip({
    required String label,
    required double value,
  }) {
    final percent = value.clamp(0.0, 100.0).round();
    final color = percent >= 70
        ? AppColors.success
        : percent >= 40
            ? AppColors.warning
            : AppColors.error;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.xs, vertical: AppDimensions.xxs),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.2),
          width: 0.5,
        ),
        color: AppColors.surfaceVariant.withValues(alpha: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.textSecondary,
              fontSize: isSmall ? 8 : 9,
            ),
          ),
          const SizedBox(width: AppDimensions.xxs),
          SizedBox(
            width: 40,
            child: LinearProgressIndicator(
              value: percent / 100,
              backgroundColor: AppColors.border.withValues(alpha: 0.3),
              color: color,
              minHeight: 3,
              borderRadius: BorderRadius.circular(AppDimensions.radiusXSmall),
            ),
          ),
          const SizedBox(width: AppDimensions.xxs),
          Text(
            '$percent%',
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.textMuted,
              fontSize: isSmall ? 7 : 8,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}