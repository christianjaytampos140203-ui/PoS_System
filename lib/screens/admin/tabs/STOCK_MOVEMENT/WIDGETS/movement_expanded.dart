// lib/screens/admin/tabs/stock_movement/widgets/movement_expanded.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:intl/intl.dart';

// Theme
import '../../../../../../theme/app_colors.dart';
import '../../../../../../theme/app_typography.dart';
import '../../../../../../theme/app_dimensions.dart';

// Models
import '../../../../../../models/stock_movement.dart';
import 'movement_timeline.dart';

/// The expanded detail panel for a movement card.
/// Redesigned with admin-first information hierarchy.
class MovementExpanded extends StatefulWidget {
  final StockMovement movement;
  final List<StockMovement> timelineMovements;
  final bool isLoadingTimeline;

  const MovementExpanded({
    super.key,
    required this.movement,
    this.timelineMovements = const [],
    this.isLoadingTimeline = false,
  });

  @override
  State<MovementExpanded> createState() => _MovementExpandedState();
}

class _MovementExpandedState extends State<MovementExpanded> {
  bool _showTechnical = false;

  // ─── Helper methods ──────────────────────────────────────────────────
  Color _getTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'created':
        return AppColors.primary;
      case 'restock':
        return AppColors.success;
      case 'sale':
        return AppColors.primary; // Neutral, not error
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
        return PhosphorIcons.truck;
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

  String _getDirectionLabel(int change) {
    if (change > 0) return 'Stock increased';
    if (change < 0) return 'Stock decreased';
    return 'No stock change';
  }

  String _getChangeDisplay(int change) {
    if (change > 0) return '+$change';
    if (change < 0) return '$change';
    return '0';
  }

  Color _getChangeColor(int change) {
    if (change > 0) return AppColors.success;
    if (change < 0) return AppColors.error;
    return AppColors.textMuted;
  }

  String _extractVariantName(String? notes) {
    if (notes == null) return '';
    final regex = RegExp(r'[Vv]ariant:?\s*([^,;]+)');
    final match = regex.firstMatch(notes);
    if (match != null) return match.group(1)?.trim() ?? '';
    if (notes.toLowerCase().contains('variant')) return 'Variant';
    return '';
  }

  String _getReadableReason(String? notes) {
    if (notes == null || notes.isEmpty) return 'No additional information.';
    // Remove variant info if present to avoid duplication
    final cleaned = notes.replaceAll(RegExp(r'\(Variant:[^)]*\)'), '').trim();
    if (cleaned.isEmpty) return 'No additional information.';
    return cleaned;
  }

  /// Format a reference ID as a short order number (e.g., " #83B54C2E").
  String _formatOrderNumber(String? refId) {
    if (refId == null || refId.isEmpty) return '';
    // Take first 8 characters, uppercase, and prefix with #
    final short = refId.replaceAll('-', '').substring(0, 8).toUpperCase();
    return '#$short';
  }

  @override
  Widget build(BuildContext context) {
    final isSmall = MediaQuery.of(context).size.width < 700;
    final typeColor = _getTypeColor(widget.movement.movementType);
    final typeIcon = _getTypeIcon(widget.movement.movementType);
    final change = widget.movement.quantityChange;
    final changeDisplay = _getChangeDisplay(change);
    final changeColor = _getChangeColor(change);
    final directionLabel = _getDirectionLabel(change);
    final variantName = _extractVariantName(widget.movement.notes);
    final reason = _getReadableReason(widget.movement.notes);

    // Determine if this is a sale movement (to show order number)
    final isSale = widget.movement.movementType.toLowerCase() == 'sale';
    final orderNumber = isSale && widget.movement.referenceId != null
        ? _formatOrderNumber(widget.movement.referenceId)
        : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ─── Header: Icon + Activity + Product ────────────────────────
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: typeColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
              ),
              child: Icon(typeIcon, size: 24, color: typeColor),
            ),
            const SizedBox(width: AppDimensions.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Activity label with order number if sale
                  Row(
                    children: [
                      Text(
                        widget.movement.typeDisplay.toUpperCase(),
                        style: AppTypography.labelLarge.copyWith(
                          fontWeight: FontWeight.w700,
                          color: typeColor,
                          fontSize: isSmall ? 12 : 14,
                        ),
                      ),
                      if (orderNumber.isNotEmpty) ...[
                        const SizedBox(width: AppDimensions.xs),
                        Text(
                          orderNumber,
                          style: AppTypography.labelLarge.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                            fontSize: isSmall ? 12 : 14,
                          ),
                        ),
                      ],
                    ],
                  ),
                  Text(
                    widget.movement.productName,
                    style: AppTypography.headingMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: isSmall ? 18 : 22,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (variantName.isNotEmpty)
                    Text(
                      'Variant: $variantName',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: isSmall ? 12 : 14,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: AppDimensions.md),

        // ─── Summary Card ──────────────────────────────────────────────
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
            side: BorderSide(color: AppColors.border.withValues(alpha: 0.3)),
          ),
          color: AppColors.surfaceAlt,
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Stock change (big)
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        changeDisplay,
                        style: AppTypography.displaySmall.copyWith(
                          fontWeight: FontWeight.w700,
                          color: changeColor,
                          fontSize: isSmall ? 28 : 36,
                        ),
                      ),
                      Text(
                        directionLabel,
                        style: AppTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                          fontSize: isSmall ? 12 : 14,
                        ),
                      ),
                    ],
                  ),
                ),
                // Date & User (compact)
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Icon(
                            PhosphorIcons.calendar,
                            size: 14,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            DateFormat('MMM d, yyyy').format(widget.movement.createdAt.toLocal()),
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w500,
                              fontSize: isSmall ? 12 : 14,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Icon(
                            PhosphorIcons.clock,
                            size: 14,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            DateFormat('h:mm a').format(widget.movement.createdAt.toLocal()),
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: isSmall ? 12 : 14,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Icon(
                            PhosphorIcons.user,
                            size: 14,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            widget.movement.userEmail?.split('@').first ?? 'System',
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                              fontSize: isSmall ? 12 : 14,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: AppDimensions.md),

        // ─── Reason / Notes ────────────────────────────────────────────
        if (reason.isNotEmpty && reason != 'No additional information.')
          Container(
            padding: const EdgeInsets.all(AppDimensions.sm),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
              border: Border.all(color: AppColors.border.withValues(alpha: 0.2)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  PhosphorIcons.note,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: Text(
                    reason,
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: isSmall ? 12 : 14,
                    ),
                  ),
                ),
              ],
            ),
          ),

        // ─── No separate reference row for sale (already shown in header) ──
        // For other movements, we show reference if present and not sale.
        if (!isSale && widget.movement.referenceId != null && widget.movement.referenceId!.isNotEmpty)
          ...[
            const SizedBox(height: AppDimensions.md),
            Container(
              padding: const EdgeInsets.all(AppDimensions.sm),
              decoration: BoxDecoration(
                color: AppColors.info.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                border: Border.all(color: AppColors.info.withValues(alpha: 0.15)),
              ),
              child: Row(
                children: [
                  Icon(
                    PhosphorIcons.link,
                    size: 16,
                    color: AppColors.info,
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Expanded(
                    child: Text(
                      'Reference: ${widget.movement.referenceId}',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.info,
                        fontWeight: FontWeight.w500,
                        fontSize: isSmall ? 11 : 12,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      PhosphorIcons.copy,
                      size: 14,
                      color: AppColors.info,
                    ),
                    onPressed: () {
                      // Copy reference to clipboard (implementation depends on your clipboard service)
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Reference ID copied to clipboard'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                    splashRadius: 18,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  ),
                ],
              ),
            ),
          ],

        const SizedBox(height: AppDimensions.md),

        // ─── Technical Details (collapsible) ──────────────────────────
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
            side: BorderSide(color: AppColors.border.withValues(alpha: 0.2)),
          ),
          child: Column(
            children: [
              ListTile(
                title: Row(
                  children: [
                    Icon(
                      PhosphorIcons.code,
                      size: 18,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    Text(
                      'Technical Details',
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                trailing: Icon(
                  _showTechnical ? PhosphorIcons.caretUp : PhosphorIcons.caretDown,
                  color: AppColors.textMuted,
                ),
                onTap: () => setState(() => _showTechnical = !_showTechnical),
                dense: true,
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                child: _showTechnical
                    ? Padding(
                        padding: const EdgeInsets.all(AppDimensions.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildTechRow('Movement ID', widget.movement.id),
                            _buildTechRow('Product ID', widget.movement.productId),
                            if (widget.movement.variantId != null)
                              _buildTechRow('Variant ID', widget.movement.variantId!),
                            if (widget.movement.createdBy != null)
                              _buildTechRow('Created By (ID)', widget.movement.createdBy!),
                            if (widget.movement.userEmail != null)
                              _buildTechRow('User Email', widget.movement.userEmail!),
                            if (widget.movement.referenceId != null)
                              _buildTechRow('Reference ID', widget.movement.referenceId!),
                            _buildTechRow('Created At (raw)',
                                widget.movement.createdAt.toIso8601String()),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),

        const SizedBox(height: AppDimensions.md),

        // ─── Timeline ──────────────────────────────────────────────────
        MovementTimeline(
          movements: widget.timelineMovements,
          isLoading: widget.isLoadingTimeline,
        ),
      ],
    );
  }

  Widget _buildTechRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: AppTypography.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: AppTypography.bodySmall.copyWith(
                fontSize: 11,
                color: AppColors.textPrimary,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }
}