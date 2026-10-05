// lib/screens/admin/widgets/category_card.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

// Theme
import '../../../../../theme/app_colors.dart';
import '../../../../../theme/app_typography.dart';
import '../../../../../theme/app_dimensions.dart';

// Models
import '../../../../../models/category.dart';
import '../../../../../models/product.dart';

/// An expandable card that shows a category summary and,
/// when expanded, a list of products in that category.
class CategoryCard extends StatefulWidget {
  final Category category;
  final bool isExpanded;
  final VoidCallback onToggle;
  final List<Product> products; // products belonging to this category (active only)
  final Color color;
  final int productCount; // total active products in this category
  final bool isArchived;
  final VoidCallback onEdit;
  final VoidCallback onArchive;
  final VoidCallback onUnarchive;
  final VoidCallback onDelete;

  const CategoryCard({
    super.key,
    required this.category,
    required this.isExpanded,
    required this.onToggle,
    required this.products,
    required this.color,
    required this.productCount,
    required this.isArchived,
    required this.onEdit,
    required this.onArchive,
    required this.onUnarchive,
    required this.onDelete,
  });

  @override
  State<CategoryCard> createState() => _CategoryCardState();
}

class _CategoryCardState extends State<CategoryCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isSmall = MediaQuery.of(context).size.width < 600;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.symmetric(vertical: AppDimensions.xs),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
          border: Border.all(
            color: widget.isExpanded
                ? AppColors.primary.withValues(alpha: 0.3)
                : _isHovered
                    ? AppColors.primary.withValues(alpha: 0.15)
                    : AppColors.border.withValues(alpha: 0.3),
            width: widget.isExpanded ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: widget.isExpanded
                  ? AppColors.primary.withValues(alpha: 0.08)
                  : _isHovered
                      ? AppColors.cardShadow.withValues(alpha: 0.06)
                      : Colors.transparent,
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ─── Header (collapsed) ──────────────────────────────────
            _buildHeader(isSmall),
            // ─── Expanded panel ──────────────────────────────────────
            AnimatedCrossFade(
              firstChild: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.md,
                  vertical: AppDimensions.sm,
                ),
                child: _ProductsList(
                  products: widget.products,
                  isSmall: isSmall,
                ),
              ),
              secondChild: const SizedBox.shrink(),
              crossFadeState: widget.isExpanded
                  ? CrossFadeState.showFirst
                  : CrossFadeState.showSecond,
              duration: const Duration(milliseconds: 300),
              firstCurve: Curves.easeOutCubic,
              secondCurve: Curves.easeInCubic,
              sizeCurve: Curves.easeOutCubic,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(bool isSmall) {
    return GestureDetector(
      onTap: widget.onToggle,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.md,
          vertical: AppDimensions.sm,
        ),
        child: Row(
          children: [
            // Color indicator
            Container(
              width: isSmall ? 8 : 12,
              height: isSmall ? 8 : 12,
              decoration: BoxDecoration(
                color: widget.color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppDimensions.md),
            // Name and description
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.category.name,
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: widget.isArchived ? FontWeight.w400 : FontWeight.w600,
                      color: widget.isArchived ? AppColors.textMuted : AppColors.textPrimary,
                      fontSize: isSmall ? 13 : 14,
                      decoration: widget.isArchived ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  if (widget.category.description != null && widget.category.description!.isNotEmpty)
                    Text(
                      widget.category.description!,
                      style: AppTypography.bodySmall.copyWith(
                        color: widget.isArchived ? AppColors.textMuted : AppColors.textSecondary,
                        fontSize: isSmall ? 11 : 12,
                        decoration: widget.isArchived ? TextDecoration.lineThrough : null,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            // Products count
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: widget.productCount > 0
                    ? AppColors.info.withValues(alpha: 0.1)
                    : AppColors.border.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
              ),
              child: Text(
                '${widget.productCount} products',
                style: AppTypography.labelSmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: widget.productCount > 0 ? AppColors.info : AppColors.textMuted,
                  fontSize: isSmall ? 9 : 10,
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            // Status
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: widget.isArchived
                    ? AppColors.borderLight
                    : AppColors.success.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
              ),
              child: Text(
                widget.isArchived ? 'Archived' : 'Active',
                style: AppTypography.labelSmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: widget.isArchived ? AppColors.textMuted : AppColors.success,
                  fontSize: isSmall ? 9 : 10,
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            // Actions
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _actionButton(
                  icon: PhosphorIcons.pencil,
                  color: AppColors.primary,
                  onPressed: widget.onEdit,
                  tooltip: 'Edit',
                  isSmall: isSmall,
                ),
                if (!widget.isArchived)
                  _actionButton(
                    icon: PhosphorIcons.archive,
                    color: AppColors.textSecondary,
                    onPressed: widget.onArchive,
                    tooltip: 'Archive',
                    isSmall: isSmall,
                  )
                else
                  _actionButton(
                    icon: PhosphorIcons.archive,
                    color: AppColors.success,
                    onPressed: widget.onUnarchive,
                    tooltip: 'Unarchive',
                    isSmall: isSmall,
                  ),
                _actionButton(
                  icon: PhosphorIcons.trash,
                  color: AppColors.error,
                  onPressed: widget.onDelete,
                  tooltip: 'Delete',
                  isSmall: isSmall,
                ),
              ],
            ),
            // Expand icon
            AnimatedRotation(
              duration: const Duration(milliseconds: 250),
              turns: widget.isExpanded ? 0.5 : 0,
              child: Icon(
                PhosphorIcons.caretDown,
                size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
    required String tooltip,
    required bool isSmall,
  }) {
    return IconButton(
      icon: Icon(icon, size: isSmall ? 16 : AppDimensions.iconSmall),
      color: color,
      onPressed: onPressed,
      splashRadius: 18,
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      constraints: BoxConstraints(
        minWidth: isSmall ? 32 : 36,
        minHeight: isSmall ? 32 : 36,
      ),
    );
  }
}

// ─── Products List (expanded section) ──────────────────────────────
class _ProductsList extends StatelessWidget {
  final List<Product> products;
  final bool isSmall;

  const _ProductsList({
    required this.products,
    required this.isSmall,
  });

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppDimensions.md),
          child: Text(
            'No active products in this category.',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textMuted,
              fontSize: isSmall ? 11 : 12,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(color: AppColors.border),
        const SizedBox(height: AppDimensions.sm),
        Text(
          'Products (${products.length})',
          style: AppTypography.labelMedium.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
            fontSize: isSmall ? 11 : 12,
          ),
        ),
        const SizedBox(height: AppDimensions.sm),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: products.length,
          separatorBuilder: (context, index) => Divider(
            color: AppColors.border.withValues(alpha: 0.3),
            height: 1,
          ),
          itemBuilder: (context, index) {
            final product = products[index];
            return _buildProductItem(product, isSmall);
          },
        ),
      ],
    );
  }

  Widget _buildProductItem(Product product, bool isSmall) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          // Product image placeholder
          Container(
            width: isSmall ? 32 : 40,
            height: isSmall ? 32 : 40,
            decoration: BoxDecoration(
              color: AppColors.borderLight,
              borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
            ),
            child: product.imageUrl != null && product.imageUrl!.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                    child: Image.network(
                      product.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Icon(
                        PhosphorIcons.image,
                        size: isSmall ? 16 : 20,
                        color: AppColors.textMuted,
                      ),
                    ),
                  )
                : Icon(
                    PhosphorIcons.image,
                    size: isSmall ? 16 : 20,
                    color: AppColors.textMuted,
                  ),
          ),
          const SizedBox(width: AppDimensions.sm),
          // Product details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: AppTypography.bodySmall.copyWith(
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                    fontSize: isSmall ? 12 : 13,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Row(
                  children: [
                    Text(
                      '₱${product.price.toStringAsFixed(2)}',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: isSmall ? 10 : 11,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: product.totalStock > 0
                            ? AppColors.success.withValues(alpha: 0.1)
                            : AppColors.error.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Stock: ${product.totalStock}',
                        style: AppTypography.labelXSmall.copyWith(
                          color: product.totalStock > 0 ? AppColors.success : AppColors.error,
                          fontWeight: FontWeight.w600,
                          fontSize: isSmall ? 8 : 9,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Variants count if any
          if (product.variants.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: AppColors.info.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${product.variants.length} var.',
                style: AppTypography.labelXSmall.copyWith(
                  color: AppColors.info,
                  fontWeight: FontWeight.w600,
                  fontSize: isSmall ? 8 : 9,
                ),
              ),
            ),
          const SizedBox(width: 4),
          // Archived indicator
          if (product.isArchived)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: AppColors.borderLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Archived',
                style: AppTypography.labelXSmall.copyWith(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                  fontSize: isSmall ? 8 : 9,
                ),
              ),
            ),
        ],
      ),
    );
  }
}