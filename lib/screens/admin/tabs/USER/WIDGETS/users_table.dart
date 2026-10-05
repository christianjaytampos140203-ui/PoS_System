// lib/screens/admin/tabs/USER/widgets/table/users_table.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/models/app_user.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class UsersTable extends StatelessWidget {
  final List<AppUser> users;
  final List<String> allUserIds;
  final Set<String> selectedIds;
  final String sortColumn;
  final bool sortAscending;
  final bool compact;
  final Set<String> visibleColumns;
  final Function(bool) onSelectAll;
  final Function(String, bool) onSelectRow;
  final Function(String) onSort;
  final Function(AppUser) onEdit;
  final Function(AppUser) onResetPassword;

  const UsersTable({
    super.key,
    required this.users,
    required this.allUserIds,
    required this.selectedIds,
    required this.sortColumn,
    required this.sortAscending,
    required this.compact,
    required this.visibleColumns,
    required this.onSelectAll,
    required this.onSelectRow,
    required this.onSort,
    required this.onEdit,
    required this.onResetPassword,
  });

  // Define column configuration
  List<_ColumnConfig> get _columns {
    return [
      _ColumnConfig('avatar', label: '', width: 50, sortable: false, visible: true),
      _ColumnConfig('displayName', label: 'Name', flex: 2, sortable: true),
      _ColumnConfig('email', label: 'Email', flex: 2, sortable: true),
      _ColumnConfig('role', label: 'Role', flex: 1, sortable: true),
      _ColumnConfig('phone', label: 'Phone', flex: 1, sortable: true),
      _ColumnConfig('lastLogin', label: 'Last Login', flex: 1, sortable: true),
      _ColumnConfig('createdAt', label: 'Created', flex: 1, sortable: true),
      _ColumnConfig('failedAttempts', label: 'Failed', flex: 1, sortable: true, align: TextAlign.center),
      _ColumnConfig('actions', label: '', flex: 1, sortable: false),
    ];
  }

  List<_ColumnConfig> get _visibleColumnsConfig =>
      _columns.where((col) => visibleColumns.contains(col.id)).toList();

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isVerySmall = screenWidth < 600;

    if (isVerySmall) {
      // Card-based view for small screens
      return _buildCardView(context);
    }

    // Table view for larger screens
    return _buildTableView(context);
  }

  Widget _buildTableView(BuildContext context) {
    final visibleCols = _visibleColumnsConfig;

    return Card(
      elevation: AppDimensions.elevationLow,
      shadowColor: AppColors.cardShadow.withAlpha(10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: MediaQuery.of(context).size.width - 48),
            child: DataTable(
              columnSpacing: 8,
              horizontalMargin: 8,
              headingRowColor: WidgetStateProperty.all(AppColors.surfaceVariant),
              headingTextStyle: AppTypography.labelMedium.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
              dataRowMaxHeight: compact ? 44.0 : 56.0,
              dataRowMinHeight: compact ? 44.0 : 56.0,
              sortColumnIndex: visibleCols.indexWhere((c) => c.sortable && c.id == sortColumn),
              sortAscending: sortAscending,
              columns: visibleCols.map((col) {
                final label = col.label.isEmpty
                    ? const SizedBox.shrink()
                    : SizedBox(width: col.width, child: Text(col.label));

                return DataColumn(
                  label: label,
                  onSort: col.sortable ? (columnIndex, ascending) => onSort(col.id) : null,
                  numeric: col.align == TextAlign.center,
                  tooltip: col.label,
                );
              }).toList(),
              rows: users.map((user) {
                return DataRow(
                  selected: selectedIds.contains(user.id),
                  onSelectChanged: (selected) => onSelectRow(user.id, selected ?? false),
                  cells: _buildCells(user, visibleCols),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  List<DataCell> _buildCells(AppUser user, List<_ColumnConfig> cols) {
    final cells = <DataCell>[];
    for (final col in cols) {
      switch (col.id) {
        case 'avatar':
          cells.add(DataCell(
            CircleAvatar(
              radius: compact ? 16 : 20,
              backgroundColor: AppColors.borderLight,
              backgroundImage: user.avatarUrl != null && user.avatarUrl!.isNotEmpty
                  ? NetworkImage(user.avatarUrl!)
                  : null,
              child: (user.avatarUrl == null || user.avatarUrl!.isEmpty)
                  ? Text(
                      (user.displayName ?? user.email).substring(0, 1).toUpperCase(),
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    )
                  : null,
            ),
          ));
          break;
        case 'displayName':
          cells.add(DataCell(Text(
            user.displayName ?? user.email.split('@').first,
            style: AppTypography.bodyMedium.copyWith(fontWeight: FontWeight.w500),
            overflow: TextOverflow.ellipsis,
          )));
          break;
        case 'email':
          cells.add(DataCell(Text(
            user.email,
            style: AppTypography.bodyMedium,
            overflow: TextOverflow.ellipsis,
          )));
          break;
        case 'role':
          cells.add(DataCell(
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                gradient: user.role == 'admin' ? AppColors.primaryGradient : AppColors.successGradient,
                borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
              ),
              child: Text(
                user.role.toUpperCase(),
                style: AppTypography.labelSmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  fontSize: 10,
                ),
              ),
            ),
          ));
          break;
        case 'phone':
          cells.add(DataCell(Text(
            user.phone ?? '-',
            style: AppTypography.bodyMedium,
          )));
          break;
        case 'lastLogin':
          cells.add(DataCell(Text(
            user.lastLoginAt != null
                ? _formatDate(user.lastLoginAt!)
                : '-',
            style: AppTypography.bodyMedium,
          )));
          break;
        case 'createdAt':
          cells.add(DataCell(Text(
            user.createdAt != null
                ? _formatDate(user.createdAt!)
                : '-',
            style: AppTypography.bodyMedium,
          )));
          break;
        case 'failedAttempts':
          cells.add(DataCell(
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: (user.lockedUntil != null) ? AppColors.error.withAlpha(20) : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                ),
                child: Text(
                  '${user.failedLoginAttempts ?? 0}',
                  style: AppTypography.bodySmall.copyWith(
                    color: (user.lockedUntil != null) ? AppColors.error : AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ));
          break;
        case 'actions':
          cells.add(DataCell(
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(PhosphorIcons.pencil, size: AppDimensions.iconSmall),
                  color: AppColors.primary,
                  onPressed: () => onEdit(user),
                  tooltip: 'Edit',
                  splashRadius: 18,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                ),
                if (user.role != 'admin')
                  IconButton(
                    icon: Icon(PhosphorIcons.lock, size: AppDimensions.iconSmall),
                    color: AppColors.warning,
                    onPressed: () => onResetPassword(user),
                    tooltip: 'Reset Password',
                    splashRadius: 18,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  ),
              ],
            ),
          ));
          break;
        default:
          cells.add(const DataCell(SizedBox.shrink()));
      }
    }
    return cells;
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    if (difference.inDays > 7) {
      return '${date.day}/${date.month}/${date.year}';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inMinutes}m ago';
    }
  }

  // ─── Card View for Small Screens ────────────────────────────────────
  Widget _buildCardView(BuildContext context) {
    return ListView.builder(
      itemCount: users.length,
      itemBuilder: (context, index) {
        final user = users[index];
        final isSelected = selectedIds.contains(user.id);
        return Card(
          elevation: AppDimensions.elevationLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
            side: BorderSide(
              color: isSelected ? AppColors.primary : AppColors.border.withAlpha(40),
              width: isSelected ? 2 : 1,
            ),
          ),
          margin: const EdgeInsets.only(bottom: AppDimensions.sm),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.borderLight,
              backgroundImage: user.avatarUrl != null && user.avatarUrl!.isNotEmpty
                  ? NetworkImage(user.avatarUrl!)
                  : null,
              child: (user.avatarUrl == null || user.avatarUrl!.isEmpty)
                  ? Text(
                      (user.displayName ?? user.email).substring(0, 1).toUpperCase(),
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    )
                  : null,
            ),
            title: Text(
              user.displayName ?? user.email.split('@').first,
              style: AppTypography.bodyMedium.copyWith(fontWeight: FontWeight.w600),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.email, style: AppTypography.bodySmall),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        gradient: user.role == 'admin' ? AppColors.primaryGradient : AppColors.successGradient,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        user.role.toUpperCase(),
                        style: AppTypography.labelSmall.copyWith(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    if (user.lockedUntil != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.error.withAlpha(20),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Locked',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.error,
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(PhosphorIcons.pencil, size: 18),
                  color: AppColors.primary,
                  onPressed: () => onEdit(user),
                  tooltip: 'Edit',
                ),
                if (user.role != 'admin')
                  IconButton(
                    icon: Icon(PhosphorIcons.lock, size: 18),
                    color: AppColors.warning,
                    onPressed: () => onResetPassword(user),
                    tooltip: 'Reset Password',
                  ),
                Checkbox(
                  value: isSelected,
                  onChanged: (value) => onSelectRow(user.id, value ?? false),
                ),
              ],
            ),
            onTap: () => onSelectRow(user.id, !isSelected),
          ),
        );
      },
    );
  }
}

class _ColumnConfig {
  final String id;
  final String label;
  final double? width;
  final int? flex;
  final bool sortable;
  final TextAlign align;
  final bool visible;

  _ColumnConfig(
    this.id, {
    required this.label,
    this.width,
    this.flex,
    this.sortable = true,
    this.align = TextAlign.start,
    this.visible = true,
  });
}