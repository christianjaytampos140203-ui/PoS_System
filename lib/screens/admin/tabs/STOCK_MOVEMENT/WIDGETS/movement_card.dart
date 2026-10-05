// lib/screens/admin/tabs/stock_movement/widgets/movement_card.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:intl/intl.dart';

// Theme
import '../../../../../../theme/app_colors.dart';
import '../../../../../../theme/app_typography.dart';
import '../../../../../../theme/app_dimensions.dart';

// Models & Widgets
import '../../../../../../models/stock_movement.dart';
import 'movement_header.dart';

class MovementCard extends StatefulWidget {
  final StockMovement movement;
  final VoidCallback onTap;
  final bool compact; // New: compact mode for nested display

  const MovementCard({
    super.key,
    required this.movement,
    required this.onTap,
    this.compact = false,
  });

  @override
  State<MovementCard> createState() => _MovementCardState();
}

class _MovementCardState extends State<MovementCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    if (widget.compact) {
      return _buildCompactCard();
    }
    return _buildFullCard();
  }

  // ─── Compact Card (nested inside expanded group) ──────────────────
  Widget _buildCompactCard() {
    final typeColor = _getTypeColor(widget.movement.movementType);
    final typeIcon = _getTypeIcon(widget.movement.movementType);
    final qtyColor = widget.movement.quantityChange > 0
        ? AppColors.success
        : (widget.movement.quantityChange < 0 ? AppColors.error : AppColors.textMuted);
    final qtyDisplay = widget.movement.quantityChange > 0
        ? '+${widget.movement.quantityChange}'
        : '${widget.movement.quantityChange}';
    final timeStr = DateFormat('MMM dd, HH:mm').format(widget.movement.createdAt.toLocal());

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
          ),
          child: Row(
            children: [
              Icon(typeIcon, size: 14, color: typeColor),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.movement.productName,
                      style: AppTypography.bodySmall.copyWith(
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          widget.movement.typeDisplay,
                          style: AppTypography.caption.copyWith(
                            fontSize: 10,
                            color: typeColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          timeStr,
                          style: AppTypography.caption.copyWith(
                            fontSize: 9,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Text(
                qtyDisplay,
                style: AppTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: qtyColor,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Full Card (original layout, used in the main list) ──────────
  Widget _buildFullCard() {
    final isDesktop = MediaQuery.of(context).size.width >= 900;

    return MouseRegion(
      onEnter: isDesktop ? (_) => setState(() => _isHovered = true) : null,
      onExit: isDesktop ? (_) => setState(() => _isHovered = false) : null,
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(vertical: AppDimensions.xs),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
            border: Border.all(
              color: _isHovered
                  ? AppColors.primary.withValues(alpha: 0.3)
                  : AppColors.border.withValues(alpha: 0.3),
              width: _isHovered ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: _isHovered
                    ? AppColors.cardShadow.withValues(alpha: 0.08)
                    : Colors.transparent,
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: MovementHeader(
            movement: widget.movement,
            isExpanded: false,
            onTap: widget.onTap,
            isHovered: _isHovered,
          ),
        ),
      ),
    );
  }

  // ─── Helpers ──────────────────────────────────────────────────────
  Color _getTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'created':
        return AppColors.primary;
      case 'restock':
        return AppColors.success;
      case 'sale':
        return AppColors.error;
      case 'return':
        return AppColors.info;
      case 'adjustment':
        return AppColors.warning;
      case 'archive':
        return AppColors.primaryLight;
      case 'unarchive':
        return AppColors.info;
      default:
        return AppColors.textMuted;
    }
  }

  IconData _getTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'created':
        return PhosphorIcons.package;
      case 'restock':
        return PhosphorIcons.plusCircle;
      case 'sale':
        return PhosphorIcons.shoppingCart;
      case 'return':
        return PhosphorIcons.arrowCounterClockwise;
      case 'adjustment':
        return PhosphorIcons.scales;
      case 'archive':
        return PhosphorIcons.archive;
      case 'unarchive':
        return PhosphorIcons.arrowCounterClockwise;
      default:
        return PhosphorIcons.circle;
    }
  }
}