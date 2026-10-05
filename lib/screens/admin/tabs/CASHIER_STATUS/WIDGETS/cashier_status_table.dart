// lib/screens/admin/tabs/CASHIER_STATUS/WIDGETS/cashier_status_table.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:provider/provider.dart';
import 'package:retail_pos/models/cashier_session_status.dart';
import 'package:retail_pos/screens/admin/tabs/CASHIER_STATUS/WIDGETS/cashier_expanded_row.dart';
import 'package:retail_pos/screens/admin/tabs/CASHIER_STATUS/WIDGETS/cashier_status_controller.dart';
import 'package:retail_pos/screens/admin/tabs/CASHIER_STATUS/WIDGETS/status_indicator.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class CashierStatusTable extends StatelessWidget {
  const CashierStatusTable({super.key});

  // ─── Column widths (consistent with previous layout) ──────────────
  static const double _idxWidth = 40;
  static const double _nameWidth = 200;
  static const double _statusWidth = 130;
  static const double _shiftWidth = 120;
  static const double _lastActWidth = 160;
  static const double _salesWidth = 80;
  static const double _revenueWidth = 120;
  static const double _avgWidth = 100;
  static const double _actionWidth = 60;
  static const double _totalWidth = _idxWidth + _nameWidth + _statusWidth +
      _shiftWidth + _lastActWidth + _salesWidth + _revenueWidth +
      _avgWidth + _actionWidth;

  // ─── Row height (matches users_table dataRowMaxHeight) ────────────
  static const double _rowHeight = 56.0;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CashierStatusController>();
    final statuses = controller.statuses;

    if (statuses.isEmpty) {
      return Card(
        elevation: AppDimensions.elevationLow,
        shadowColor: AppColors.cardShadow.withValues(alpha: 0.04),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        ),
        child: const SizedBox(
          height: 200,
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    PhosphorIcons.funnel,
                    size: 48,
                    color: AppColors.textMuted,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'No cashiers match your filters',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Try adjusting the search or filter settings.',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    List<Widget> rowWidgets = [];

    // Header row
    rowWidgets.add(_buildHeaderRow());

    // Data rows
    for (int i = 0; i < statuses.length; i++) {
      final status = statuses[i];
      final isExpanded = controller.expandedRows.contains(status.id);

      rowWidgets.add(
        _buildDataRow(
          context,
          status,
          i + 1,
          onTap: () => controller.toggleExpanded(status.id),
          onDetail: () => _showDetailDialog(context, status),
        ),
      );

      if (isExpanded) {
        rowWidgets.add(_buildExpandedRow(status));
      }
    }

    return Card(
      elevation: AppDimensions.elevationLow,
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.04),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: _totalWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: rowWidgets,
          ),
        ),
      ),
    );
  }

  // ─── Header Row (matches users_table heading style) ──────────────
  Widget _buildHeaderRow() {
    return Container(
      height: _rowHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm),
      decoration: const BoxDecoration(
        color: AppColors.surfaceVariant,
        border: Border(
          bottom: BorderSide(color: AppColors.border, width: 1.5),
        ),
      ),
      child: Row(
        children: [
          _sizedCell(_headerLabel(''), _idxWidth, align: Alignment.center),
          _sizedCell(_headerLabel('Cashier'), _nameWidth, align: Alignment.centerLeft),
          _sizedCell(_headerLabel('Status'), _statusWidth, align: Alignment.center),
          _sizedCell(_headerLabel('Shift'), _shiftWidth, align: Alignment.center),
          _sizedCell(_headerLabel('Last Activity'), _lastActWidth, align: Alignment.center),
          _sizedCell(_headerLabel('Sales'), _salesWidth, align: Alignment.centerRight),
          _sizedCell(_headerLabel('Revenue'), _revenueWidth, align: Alignment.centerRight),
          _sizedCell(_headerLabel('Avg Basket'), _avgWidth, align: Alignment.centerRight),
          _sizedCell(const SizedBox.shrink(), _actionWidth, align: Alignment.center),
        ],
      ),
    );
  }

  Widget _headerLabel(String text) {
    return Text(
      text,
      style: AppTypography.labelMedium.copyWith(
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
        letterSpacing: 0.3,
      ),
      overflow: TextOverflow.ellipsis,
    );
  }

  // ─── Data Row (styled like users_table DataRow) ──────────────────
  Widget _buildDataRow(
    BuildContext context,
    CashierSessionStatus status,
    int index, {
    required VoidCallback onTap,
    required VoidCallback onDetail,
  }) {
    final isOnline = status.statusLabel == 'Online';
    final isIdle = status.statusLabel == 'Idle';
    final isOffline = status.statusLabel == 'Offline' ||
        status.statusLabel == 'Logged Out' ||
        status.statusLabel == 'Never logged in';

    return InkWell(
      onTap: onTap,
      onSecondaryTap: onDetail,
      hoverColor: AppColors.primary.withValues(alpha: 0.03),
      splashColor: AppColors.primary.withValues(alpha: 0.06),
      child: Container(
        height: _rowHeight,
        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: AppColors.borderLight.withValues(alpha: 0.6),
              width: 1,
            ),
          ),
        ),
        child: Row(
          children: [
            // Index
            _sizedCell(
              Text(
                '$index',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
              _idxWidth,
              align: Alignment.center,
            ),
            // Cashier (name + avatar)
            _sizedCell(
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundImage: status.avatarUrl != null
                        ? NetworkImage(status.avatarUrl!)
                        : null,
                    child: status.avatarUrl == null
                        ? Text(
                            status.displayName[0].toUpperCase(),
                            style: AppTypography.labelLarge.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Expanded(
                    child: Text(
                      status.displayName,
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              _nameWidth,
              align: Alignment.centerLeft,
            ),
            // Status
            _sizedCell(
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  StatusIndicator(
                    isOnline: isOnline,
                    isIdle: isIdle,
                    isOffline: isOffline,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    status.statusLabel,
                    style: AppTypography.labelMedium.copyWith(
                      color: isOnline
                          ? AppColors.success
                          : isIdle
                              ? AppColors.warning
                              : AppColors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              _statusWidth,
              align: Alignment.center,
            ),
            // Shift
            _sizedCell(
              Text(
                status.sessionDurationFormatted,
                style: AppTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              _shiftWidth,
              align: Alignment.center,
            ),
            // Last Activity
            _sizedCell(
              Tooltip(
                message: status.formattedLastActivityFull,
                child: Text(
                  status.formattedLastActivity,
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
              _lastActWidth,
              align: Alignment.center,
            ),
            // Sales
            _sizedCell(
              Text(
                '${status.todaySalesCount}',
                style: AppTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.right,
              ),
              _salesWidth,
              align: Alignment.centerRight,
            ),
            // Revenue
            _sizedCell(
              Text(
                '₱${status.todayRevenue.toStringAsFixed(2)}',
                style: AppTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
                textAlign: TextAlign.right,
              ),
              _revenueWidth,
              align: Alignment.centerRight,
            ),
            // Avg Basket
            _sizedCell(
              Text(
                status.averageBasket,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.right,
              ),
              _avgWidth,
              align: Alignment.centerRight,
            ),
            // Action (eye icon)
            _sizedCell(
              IconButton(
                icon: Icon(
                  PhosphorIcons.eye,
                  size: 20,
                  color: AppColors.primary,
                ),
                onPressed: onDetail,
                tooltip: 'View Details',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                splashRadius: 20,
              ),
              _actionWidth,
              align: Alignment.center,
            ),
          ],
        ),
      ),
    );
  }

  // ─── Expanded Row (unchanged) ─────────────────────────────────────
  Widget _buildExpandedRow(CashierSessionStatus status) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.md,
        vertical: AppDimensions.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant.withValues(alpha: 0.5),
        border: const Border(
          bottom: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      child: CashierExpandedRow(status: status),
    );
  }

  // ─── Helper: sized cell ──────────────────────────────────────────
  Widget _sizedCell(Widget child, double width, {Alignment align = Alignment.centerLeft}) {
    return SizedBox(
      width: width,
      child: Align(
        alignment: align,
        child: child,
      ),
    );
  }

  // ─── Detail Dialog (unchanged) ──────────────────────────────────
  void _showDetailDialog(BuildContext context, CashierSessionStatus status) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        title: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundImage: status.avatarUrl != null
                  ? NetworkImage(status.avatarUrl!)
                  : null,
              child: status.avatarUrl == null
                  ? Text(
                      status.displayName[0].toUpperCase(),
                      style: AppTypography.headingMedium,
                    )
                  : null,
            ),
            const SizedBox(width: AppDimensions.sm),
            Text(
              status.displayName,
              style: AppTypography.headingMedium,
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _detailRow('Email', status.email ?? 'N/A'),
              _detailRow('Status', status.statusLabel),
              _detailRow('Session Duration', status.sessionDurationFormatted),
              _detailRow('Last Login', status.formattedLastLogin),
              _detailRow('Last Activity', '${status.relativeLastActivity} (${status.formattedLastActivityFull})'),
              const Divider(),
              _detailRow('Today\'s Sales', '${status.todaySalesCount}'),
              _detailRow('Today\'s Revenue', '₱${status.todayRevenue.toStringAsFixed(2)}'),
              _detailRow('Average Basket', status.averageBasket),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              '$label:',
              style: AppTypography.labelMedium.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.bodyMedium.copyWith(
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}