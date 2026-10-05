// lib/screens/admin/tabs/USER/users_tab.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:provider/provider.dart';
import 'package:retail_pos/screens/admin/tabs/USER/WIDGETS/user_pagination.dart';
import 'package:retail_pos/screens/admin/tabs/USER/WIDGETS/user_summary.dart';
import 'package:retail_pos/screens/admin/tabs/USER/WIDGETS/users_bulk_action.dart';
import 'package:retail_pos/screens/admin/tabs/USER/WIDGETS/users_edit_dialog.dart';
import 'package:retail_pos/screens/admin/tabs/USER/WIDGETS/users_empty.dart';
import 'package:retail_pos/screens/admin/tabs/USER/WIDGETS/users_error.dart';
import 'package:retail_pos/screens/admin/tabs/USER/WIDGETS/users_filter_bar.dart';
import 'package:retail_pos/screens/admin/tabs/USER/WIDGETS/users_loading.dart';
import 'package:retail_pos/screens/admin/tabs/USER/WIDGETS/users_reset_password_dialog.dart';
import 'package:retail_pos/screens/admin/tabs/USER/WIDGETS/users_table.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_dimensions.dart';
import '../../../../theme/app_typography.dart';
import '../../../../services/user_service.dart';
import '../../../../models/app_user.dart';
import '../../../../providers/auth_provider.dart';
import '../../../auth/verify_email_screen.dart';

class UsersTab extends StatefulWidget {
  const UsersTab({super.key});

  @override
  State<UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<UsersTab> with SingleTickerProviderStateMixin {
  // ─── Services ──────────────────────────────────────────────────────────
  final UserService _userService = UserService();

  // ─── State ─────────────────────────────────────────────────────────────
  List<AppUser> _users = [];
  List<AppUser> _filteredUsers = [];
  bool _loading = true;
  String? _error;
  bool _isInitialized = false;

  // ─── Search & Filter ──────────────────────────────────────────────────
  final TextEditingController _searchController = TextEditingController();
  String _roleFilter = 'All';
  String _statusFilter = 'All';

  // ─── Table State ─────────────────────────────────────────────────────
  String _sortColumn = 'displayName';
  bool _sortAscending = true;
  int _currentPage = 0;
  int _pageSize = 10;
  Set<String> _selectedUserIds = {};
  bool _compactDensity = false;

  // ─── Column Visibility ────────────────────────────────────────────────
  Set<String> _visibleColumns = {
    'avatar',
    'displayName',
    'email',
    'role',
    'phone',
    'lastLogin',
    'createdAt',
    'failedAttempts',
    'actions',
  };

  // ─── Animation ────────────────────────────────────────────────────────
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    );
    if (!_isInitialized) {
      _isInitialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadUsers(forceRefresh: true);
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  // ─── Data Loading ────────────────────────────────────────────────────
  Future<void> _loadUsers({bool forceRefresh = false}) async {
    if (!forceRefresh && _users.isNotEmpty) {
      debugPrint('⏭️ Skipping users load – data already exists');
      return;
    }
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      _users = await _userService.fetchUsers();
      _applyFiltersAndSort();
      _error = null;
      _animationController.forward(from: 0);
    } catch (e) {
      _error = e.toString();
      _users = [];
      _filteredUsers = [];
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ─── Filtering, Sorting, Pagination ────────────────────────────────
  void _applyFiltersAndSort() {
    final query = _searchController.text.toLowerCase().trim();
    _filteredUsers = _users.where((user) {
      final nameMatch = user.displayName?.toLowerCase().contains(query) ?? false;
      final emailMatch = user.email.toLowerCase().contains(query);
      final roleMatch = _roleFilter == 'All' || user.role == _roleFilter;
      final statusMatch = _statusFilter == 'All' ||
          (_statusFilter == 'Locked' ? user.lockedUntil != null : user.lockedUntil == null);
      return (nameMatch || emailMatch) && roleMatch && statusMatch;
    }).toList();

    // Sorting
    _filteredUsers.sort((a, b) {
      int result = 0;
      switch (_sortColumn) {
        case 'displayName':
          result = (a.displayName ?? '').compareTo(b.displayName ?? '');
          break;
        case 'email':
          result = a.email.compareTo(b.email);
          break;
        case 'role':
          result = a.role.compareTo(b.role);
          break;
        case 'phone':
          result = (a.phone ?? '').compareTo(b.phone ?? '');
          break;
        case 'lastLogin':
          result = (a.lastLoginAt ?? DateTime(0)).compareTo(b.lastLoginAt ?? DateTime(0));
          break;
        case 'createdAt':
          result = (a.createdAt ?? DateTime(0)).compareTo(b.createdAt ?? DateTime(0));
          break;
        case 'failedAttempts':
          result = (a.failedLoginAttempts ?? 0).compareTo(b.failedLoginAttempts ?? 0);
          break;
        default:
          result = 0;
      }
      return _sortAscending ? result : -result;
    });

    _currentPage = 0;
    _selectedUserIds.clear();
    setState(() {});
  }

  void _clearFilters() {
    _searchController.clear();
    _roleFilter = 'All';
    _statusFilter = 'All';
    _applyFiltersAndSort();
  }

  // ─── Getters for paginated data ────────────────────────────────────
  List<AppUser> get _paginatedUsers {
    final start = _currentPage * _pageSize;
    final end = (start + _pageSize).clamp(0, _filteredUsers.length);
    return _filteredUsers.sublist(start, end);
  }

  int get _totalPages => (_filteredUsers.length / _pageSize).ceil();

  // ─── User Actions ────────────────────────────────────────────────────
  void _showSnackbar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : AppColors.success,
      ),
    );
  }

  Future<void> _logoutAllDevices() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.error.withAlpha(25),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
              ),
              child: const Icon(PhosphorIcons.signOut, color: AppColors.error, size: 24),
            ),
            const SizedBox(width: 12),
            const Text('Logout from all devices?'),
          ],
        ),
        content: const Text(
          'This will sign you out from all devices, including this one. '
          'You will need to log in again on every device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Logout All'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await context.read<AuthProvider>().logoutAllDevices();
      } catch (e) {
        if (mounted) _showSnackbar('Logout failed: $e', isError: true);
      }
    }
  }

  void _editUser(AppUser user) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => UserEditDialog(
        user: user,
        isOwnProfile: user.id == context.read<AuthProvider>().user?.id,
        onSave: (displayName, role, avatarUrl) async {
          try {
            await _userService.updateProfile(
              user.id,
              displayName: displayName,
              role: role,
              avatarUrl: avatarUrl,
            );
            await _loadUsers(forceRefresh: true);
            if (context.mounted) {
              _showSnackbar('Profile updated successfully');
            }
          } catch (e) {
            if (context.mounted) {
              _showSnackbar('Update failed: $e', isError: true);
            }
          }
        },
      ),
    );
  }

  void _resetPassword(AppUser user) {
    showDialog(
      context: context,
      builder: (_) => UserResetPasswordDialog(user: user),
    );
  }

  // ─── Bulk Actions ──────────────────────────────────────────────────
  void _bulkChangeRole(String newRole) {
    _showSnackbar('Bulk role change to $newRole for ${_selectedUserIds.length} users (coming soon)');
    _selectedUserIds.clear();
    setState(() {});
  }

  void _bulkDelete() {
    _showSnackbar('Bulk delete for ${_selectedUserIds.length} users (coming soon)');
    _selectedUserIds.clear();
    setState(() {});
  }

  // ─── Build ──────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < 600;
    final padding = AppDimensions.responsivePadding(context);

    // Summary data
    final total = _users.length;
    final admins = _users.where((u) => u.role == 'admin').length;
    final cashiers = _users.where((u) => u.role == 'cashier').length;
    final locked = _users.where((u) => u.lockedUntil != null).length;

    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ─── Header: Icon + "Users" + Actions ────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    PhosphorIcons.users,
                    size: isSmall ? AppDimensions.iconMedium : AppDimensions.iconLarge,
                    color: AppColors.textPrimary,
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Text(
                    'Users',
                    style: AppTypography.headingLarge.copyWith(
                      fontSize: isSmall ? 18 : 24,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  // Refresh
                  IconButton(
                    icon: Icon(
                      PhosphorIcons.arrowsClockwise,
                      size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                      color: AppColors.textSecondary,
                    ),
                    onPressed: () => _loadUsers(forceRefresh: true),
                    tooltip: 'Refresh',
                  ),
                  // Add User
                  IconButton(
                    icon: Icon(
                      PhosphorIcons.userPlus,
                      size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                      color: AppColors.textSecondary,
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const VerifyEmailScreen(isAdminInitiated: true),
                        ),
                      );
                    },
                    tooltip: 'Add User',
                  ),
                  // Logout All
                  IconButton(
                    icon: Icon(
                      PhosphorIcons.signOut,
                      size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                      color: AppColors.textSecondary,
                    ),
                    onPressed: _logoutAllDevices,
                    tooltip: 'Logout All Devices',
                  ),
                  // Column visibility toggle (optional)
                  PopupMenuButton<String>(
                    icon: Icon(
                      PhosphorIcons.eye,
                      size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                      color: AppColors.textSecondary,
                    ),
                    tooltip: 'Toggle Columns',
                    onSelected: (value) {
                      // Toggle column visibility
                      setState(() {
                        if (_visibleColumns.contains(value)) {
                          _visibleColumns.remove(value);
                        } else {
                          _visibleColumns.add(value);
                        }
                      });
                    },
                    itemBuilder: (context) => [
                      'avatar',
                      'displayName',
                      'email',
                      'role',
                      'phone',
                      'lastLogin',
                      'createdAt',
                      'failedAttempts',
                      'actions'
                    ].map((col) {
                      return PopupMenuItem<String>(
                        value: col,
                        child: Row(
                          children: [
                            Checkbox(
                              value: _visibleColumns.contains(col),
                              onChanged: (_) {
                                setState(() {
                                  if (_visibleColumns.contains(col)) {
                                    _visibleColumns.remove(col);
                                  } else {
                                    _visibleColumns.add(col);
                                  }
                                });
                              },
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            const SizedBox(width: 8),
                            Text(col),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.lg),

          // Summary Cards
          FadeTransition(
            opacity: _fadeAnimation,
            child: UsersSummary(
              total: total,
              admins: admins,
              cashiers: cashiers,
              locked: locked,
              isSmall: isSmall,
            ),
          ),
          const SizedBox(height: AppDimensions.lg),

          // Filter Bar
          UsersFilterBar(
            searchController: _searchController,
            roleFilter: _roleFilter,
            statusFilter: _statusFilter,
            onRoleChanged: (val) {
              setState(() => _roleFilter = val);
              _applyFiltersAndSort();
            },
            onStatusChanged: (val) {
              setState(() => _statusFilter = val);
              _applyFiltersAndSort();
            },
            onSearchChanged: (_) => _applyFiltersAndSort(),
            onClearFilters: _clearFilters,
            hasActiveFilters: _searchController.text.isNotEmpty ||
                _roleFilter != 'All' ||
                _statusFilter != 'All',
            isSmall: isSmall,
          ),
          const SizedBox(height: AppDimensions.md),

          // Main content: Table / States
          Expanded(
            child: _loading
                ? const UsersLoading()
                : _error != null
                    ? UsersError(
                        error: _error!,
                        onRetry: () => _loadUsers(forceRefresh: true),
                      )
                    : _filteredUsers.isEmpty
                        ? UsersEmpty(
                            hasFilters: _searchController.text.isNotEmpty ||
                                _roleFilter != 'All' ||
                                _statusFilter != 'All',
                            onClearFilters: _clearFilters,
                          )
                        : RefreshIndicator(
                            onRefresh: () => _loadUsers(forceRefresh: true),
                            color: AppColors.primary,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Bulk actions toolbar (if any selected)
                                if (_selectedUserIds.isNotEmpty)
                                  UsersBulkActions(
                                    selectedCount: _selectedUserIds.length,
                                    onDeselectAll: () {
                                      setState(() => _selectedUserIds.clear());
                                    },
                                    onChangeRole: _bulkChangeRole,
                                    onDelete: _bulkDelete,
                                  ),
                                // Table
                                Expanded(
                                  child: UsersTable(
                                    users: _paginatedUsers,
                                    allUserIds: _filteredUsers.map((u) => u.id).toList(),
                                    selectedIds: _selectedUserIds,
                                    sortColumn: _sortColumn,
                                    sortAscending: _sortAscending,
                                    compact: _compactDensity,
                                    visibleColumns: _visibleColumns,
                                    onSelectAll: (selected) {
                                      setState(() {
                                        if (selected) {
                                          _selectedUserIds = _filteredUsers.map((u) => u.id).toSet();
                                        } else {
                                          _selectedUserIds.clear();
                                        }
                                      });
                                    },
                                    onSelectRow: (id, selected) {
                                      setState(() {
                                        if (selected) {
                                          _selectedUserIds.add(id);
                                        } else {
                                          _selectedUserIds.remove(id);
                                        }
                                      });
                                    },
                                    onSort: (column) {
                                      setState(() {
                                        if (_sortColumn == column) {
                                          _sortAscending = !_sortAscending;
                                        } else {
                                          _sortColumn = column;
                                          _sortAscending = true;
                                        }
                                        _applyFiltersAndSort();
                                      });
                                    },
                                    onEdit: _editUser,
                                    onResetPassword: _resetPassword,
                                  ),
                                ),
                                // Pagination
                                UsersPagination(
                                  currentPage: _currentPage,
                                  totalPages: _totalPages,
                                  pageSize: _pageSize,
                                  totalItems: _filteredUsers.length,
                                  onPageChanged: (page) {
                                    setState(() => _currentPage = page);
                                  },
                                  onPageSizeChanged: (size) {
                                    setState(() {
                                      _pageSize = size;
                                      _currentPage = 0;
                                    });
                                  },
                                  isSmall: isSmall,
                                ),
                                const SizedBox(height: AppDimensions.sm),
                              ],
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}