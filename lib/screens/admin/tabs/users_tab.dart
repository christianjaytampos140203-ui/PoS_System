import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';

// Theme
import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../theme/app_dimensions.dart';

// Services & Models
import '../../../services/user_service.dart';
import '../../../models/app_user.dart';

// Providers
import '../../../providers/auth_provider.dart';

// Auth screens (reuse sign‑up flow)
import '../../auth/verify_email_screen.dart';

class UsersTab extends StatefulWidget {
  const UsersTab({super.key});

  @override
  State<UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<UsersTab> with SingleTickerProviderStateMixin {
  final UserService _userService = UserService();
  List<AppUser> _users = [];
  List<AppUser> _filteredUsers = [];
  bool _loading = true;
  String? _error;
  bool _isInitialized = false;

  final TextEditingController _searchController = TextEditingController();
  String _roleFilter = 'All';

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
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

  Future<void> _loadUsers({bool forceRefresh = false}) async {
    if (!forceRefresh && _users.isNotEmpty) {
      debugPrint('⏭️ Skipping users load – data already exists');
      return;
    }

    if (!mounted) return;
    setState(() => _loading = true);
    try {
      _users = await _userService.fetchUsers();
      _applyFilters();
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

  void _applyFilters() {
    if (!mounted) return;
    final query = _searchController.text.toLowerCase();
    _filteredUsers = _users.where((user) {
      final nameMatch = user.displayName?.toLowerCase().contains(query) ?? false;
      final emailMatch = user.email.toLowerCase().contains(query);
      final roleMatch = _roleFilter == 'All' || user.role == _roleFilter;
      return (nameMatch || emailMatch) && roleMatch;
    }).toList();
    setState(() {});
  }

  void _clearSearch() {
    _searchController.clear();
    _applyFilters();
  }

  void _showSnackbar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : AppColors.success,
      ),
    );
  }

  // ─── Build Methods ──────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final totalUsers = _users.length;
    final adminCount = _users.where((u) => u.role == 'admin').length;
    final cashierCount = _users.where((u) => u.role == 'cashier').length;

    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < 600;
    final padding = AppDimensions.responsivePadding(context);

    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ─── Header ────────────────────────────────────────────────────
          _buildHeader(isSmall),
          const SizedBox(height: AppDimensions.lg),

          // ─── Summary Cards ────────────────────────────────────────────
          FadeTransition(
            opacity: _fadeAnimation,
            child: _buildSummaryRow(totalUsers, adminCount, cashierCount, isSmall),
          ),
          const SizedBox(height: AppDimensions.lg),

          // ─── Search & Filter ──────────────────────────────────────────
          _buildSearchFilterBar(isSmall),
          const SizedBox(height: AppDimensions.lg),

          // ─── User List ────────────────────────────────────────────────
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? _buildErrorState()
                    : _filteredUsers.isEmpty
                        ? _buildEmptyState()
                        : RefreshIndicator(
                            onRefresh: () => _loadUsers(forceRefresh: true),
                            color: AppColors.primary,
                            child: ListView.separated(
                              padding: const EdgeInsets.symmetric(vertical: AppDimensions.xs),
                              itemCount: _filteredUsers.length,
                              separatorBuilder: (_, _) => const Divider(height: 1, color: Colors.transparent),
                              itemBuilder: (context, index) {
                                final user = _filteredUsers[index];
                                return _buildUserCard(user);
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  // ─── Header ──────────────────────────────────────────────────────────
  Widget _buildHeader(bool isSmall) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppDimensions.sm),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.primaryGradient,
              ),
              child: Icon(
                PhosphorIcons.users,
                size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'User Management',
                  style: AppTypography.headingLarge.copyWith(
                    fontSize: isSmall ? 18 : 24,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Manage your store staff and permissions',
                  style: AppTypography.bodyMedium.copyWith(
                    fontSize: isSmall ? 12 : 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
        Row(
          children: [
            IconButton(
              icon: Icon(
                PhosphorIcons.arrowsClockwise,
                size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                color: AppColors.textSecondary,
              ),
              onPressed: () => _loadUsers(forceRefresh: true),
              tooltip: 'Refresh',
            ),
            const SizedBox(width: AppDimensions.sm),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const VerifyEmailScreen(isAdminInitiated: true),
                  ),
                );
              },
              icon: Icon(PhosphorIcons.userPlus, size: isSmall ? 16 : AppDimensions.iconMedium),
              label: Text(isSmall ? 'Add' : 'Add User'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: AppDimensions.elevationLow,
                padding: EdgeInsets.symmetric(
                  horizontal: isSmall ? AppDimensions.md : AppDimensions.lg,
                  vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                ),
                textStyle: AppTypography.buttonText.copyWith(
                  fontSize: isSmall ? 12 : 14,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ─── Summary Row ────────────────────────────────────────────────────
  Widget _buildSummaryRow(int total, int admins, int cashiers, bool isSmall) {
    final items = [
      _SummaryItem(
        title: 'Total Users',
        value: '$total',
        icon: PhosphorIcons.users,
        gradient: AppColors.primaryGradient,
      ),
      _SummaryItem(
        title: 'Admins',
        value: '$admins',
        icon: PhosphorIcons.userCircle,
        gradient: AppColors.infoGradient,
      ),
      _SummaryItem(
        title: 'Cashiers',
        value: '$cashiers',
        icon: PhosphorIcons.user,
        gradient: AppColors.successGradient,
      ),
    ];

    return _ResponsiveSummaryGrid(
      children: items.map((item) => _buildSummaryCard(item, isSmall)).toList(),
    );
  }

  Widget _buildSummaryCard(_SummaryItem item, bool isSmall) {
    return Card(
      elevation: AppDimensions.elevationLow,
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: item.gradient,
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        padding: EdgeInsets.symmetric(
          vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
          horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
        ),
        child: Row(
          children: [
            Icon(item.icon, size: AppDimensions.iconMedium, color: Colors.white.withValues(alpha: 0.8)),
            const SizedBox(width: AppDimensions.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: AppTypography.labelMedium.copyWith(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: isSmall ? 10 : 12,
                    ),
                  ),
                  Text(
                    item.value,
                    style: AppTypography.headingSmall.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      fontSize: isSmall ? 16 : 20,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Search & Filter Bar ──────────────────────────────────────────
  Widget _buildSearchFilterBar(bool isSmall) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
        vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 700;
          if (isNarrow) {
            return Column(
              children: [
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                  ),
                  child: _buildSearchField(isSmall),
                ),
                const SizedBox(height: AppDimensions.xs),
                Row(
                  children: [
                    Expanded(
                      child: _buildRoleFilterDropdown(isSmall),
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    if (_searchController.text.isNotEmpty)
                      IconButton(
                        icon: Icon(PhosphorIcons.xCircle, size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium),
                        onPressed: _clearSearch,
                        tooltip: 'Clear search',
                        color: AppColors.textMuted,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                      ),
                  ],
                ),
              ],
            );
          }
          return Row(
            children: [
              Expanded(
                flex: 3,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                  ),
                  child: _buildSearchField(isSmall),
                ),
              ),
              const SizedBox(width: AppDimensions.md),
              _buildRoleFilterDropdown(isSmall),
              if (_searchController.text.isNotEmpty)
                IconButton(
                  icon: Icon(PhosphorIcons.xCircle, size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium),
                  onPressed: _clearSearch,
                  tooltip: 'Clear search',
                  color: AppColors.textMuted,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSearchField(bool isSmall) {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: 'Search by name or email...',
        prefixIcon: Icon(
          PhosphorIcons.magnifyingGlass,
          color: AppColors.textSecondary,
          size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
        ),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: Icon(PhosphorIcons.x, size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium, color: AppColors.textMuted),
                onPressed: _clearSearch,
                splashRadius: 20,
              )
            : null,
        border: InputBorder.none,
        contentPadding: EdgeInsets.symmetric(
          horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
          vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
        ),
        hintStyle: AppTypography.bodyMedium.copyWith(
          fontSize: isSmall ? 12 : 14,
          color: AppColors.textMuted,
        ),
      ),
      onChanged: (_) => _applyFilters(),
    );
  }

  Widget _buildRoleFilterDropdown(bool isSmall) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.3)),
      ),
      child: DropdownButton<String>(
        value: _roleFilter,
        items: ['All', 'admin', 'cashier'].map((role) {
          return DropdownMenuItem(
            value: role,
            child: Text(
              role == 'All' ? 'All Roles' : role.toUpperCase(),
              style: AppTypography.bodyMedium.copyWith(
                fontSize: isSmall ? 12 : 14,
                color: AppColors.textPrimary,
              ),
            ),
          );
        }).toList(),
        onChanged: (value) {
          setState(() => _roleFilter = value!);
          _applyFilters();
        },
        underline: const SizedBox.shrink(),
        icon: Icon(PhosphorIcons.caretDown, size: isSmall ? 14 : 16, color: AppColors.textSecondary),
        dropdownColor: AppColors.surface,
        elevation: AppDimensions.elevationLow.toInt(),
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
      ),
    );
  }

  // ─── Error State ──────────────────────────────────────────────────
  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(AppDimensions.lg),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(PhosphorIcons.warning, size: 48, color: AppColors.error),
          ),
          const SizedBox(height: AppDimensions.md),
          Text(
            'Failed to load users',
            style: AppTypography.headingMedium.copyWith(
              color: AppColors.error,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          Text(
            _error ?? 'Unknown error',
            style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppDimensions.md),
          ElevatedButton(
            onPressed: () => _loadUsers(forceRefresh: true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  // ─── Empty State ──────────────────────────────────────────────────
  Widget _buildEmptyState() {
    final hasFilters = _searchController.text.isNotEmpty || _roleFilter != 'All';
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(AppDimensions.lg),
            decoration: BoxDecoration(
              color: AppColors.borderLight.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
            child: Icon(
              PhosphorIcons.users,
              size: 80,
              color: AppColors.textMuted.withValues(alpha: 0.4),
            ),
          ),
          const SizedBox(height: AppDimensions.md),
          Text(
            hasFilters ? 'No users match your filters.' : 'No users found.',
            style: AppTypography.headingMedium.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          if (hasFilters)
            TextButton.icon(
              onPressed: () {
                _searchController.clear();
                _roleFilter = 'All';
                _applyFilters();
              },
              icon: Icon(PhosphorIcons.x, size: 16, color: AppColors.primary),
              label: Text(
                'Clear Filters',
                style: AppTypography.labelMedium.copyWith(
                  color: AppColors.primary,
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
              ),
            ),
        ],
      ),
    );
  }

  // ─── User Card ────────────────────────────────────────────────────
  Widget _buildUserCard(AppUser user) {
    final currentUserId = context.read<AuthProvider>().user?.id;
    final isAdmin = user.role == 'admin';
    final displayName = user.displayName ?? user.email.split('@').first;

    return Card(
      elevation: AppDimensions.elevationLow,
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.04),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        side: BorderSide(color: AppColors.border.withValues(alpha: 0.3), width: 0.5),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.md,
          vertical: AppDimensions.sm,
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AppColors.borderLight,
              backgroundImage:
                  user.avatarUrl != null && user.avatarUrl!.isNotEmpty
                      ? NetworkImage(user.avatarUrl!)
                      : null,
              child: user.avatarUrl == null || user.avatarUrl!.isEmpty
                  ? Text(
                      displayName.substring(0, 1).toUpperCase(),
                      style: AppTypography.headingMedium.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: AppDimensions.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    user.email,
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: AppDimensions.md, vertical: 4),
              decoration: BoxDecoration(
                gradient: isAdmin ? AppColors.primaryGradient : AppColors.successGradient,
                borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
              ),
              child: Text(
                isAdmin ? 'Admin' : 'Cashier',
                style: AppTypography.labelSmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  fontSize: 11,
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.md),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(PhosphorIcons.pencil, size: AppDimensions.iconSmall),
                  color: AppColors.primary,
                  onPressed: () => _showEditDialog(user, currentUserId),
                  tooltip: 'Edit Profile',
                  splashRadius: 18,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                ),
                if (!isAdmin)
                  IconButton(
                    icon: const Icon(PhosphorIcons.lock, size: AppDimensions.iconSmall),
                    color: AppColors.warning,
                    onPressed: () => _showResetPasswordDialog(user),
                    tooltip: 'Reset Password',
                    splashRadius: 18,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── Edit Dialog ──────────────────────────────────────────────────
  void _showEditDialog(AppUser user, String? currentUserId) {
    final nameController = TextEditingController(text: user.displayName ?? '');
    String selectedRole = user.role;
    final bool isOwnProfile = user.id == currentUserId;

    Uint8List? selectedImageBytes;
    String? selectedImageName;
    String? pastedImageUrl;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) {
          Widget? avatarWidget;
          if (selectedImageBytes != null) {
            avatarWidget = CircleAvatar(
              radius: 50,
              backgroundColor: AppColors.borderLight,
              backgroundImage: MemoryImage(selectedImageBytes!),
            );
          } else if (pastedImageUrl != null && pastedImageUrl!.isNotEmpty) {
            avatarWidget = CircleAvatar(
              radius: 50,
              backgroundColor: AppColors.borderLight,
              backgroundImage: NetworkImage(pastedImageUrl!),
            );
          } else if (user.avatarUrl != null && user.avatarUrl!.isNotEmpty) {
            avatarWidget = CircleAvatar(
              radius: 50,
              backgroundColor: AppColors.borderLight,
              backgroundImage: NetworkImage(user.avatarUrl!),
            );
          } else {
            avatarWidget = CircleAvatar(
              radius: 50,
              backgroundColor: AppColors.borderLight,
              child: Icon(
                PhosphorIcons.camera,
                size: 40,
                color: AppColors.textMuted,
              ),
            );
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
            ),
            elevation: AppDimensions.elevationHigh,
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                  ),
                  child: const Icon(PhosphorIcons.pencil, color: AppColors.primary, size: AppDimensions.iconMedium),
                ),
                const SizedBox(width: AppDimensions.sm),
                Text(
                  isOwnProfile ? 'Edit Your Profile' : 'Edit User',
                  style: AppTypography.headingMedium.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ─── Avatar ──────────────────────────────────────────
                  Stack(
                    children: [
                      avatarWidget,
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            PhosphorIcons.camera,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.sm),

                  // ─── Avatar action buttons ──────────────────────────
                  Wrap(
                    spacing: AppDimensions.xs,
                    runSpacing: AppDimensions.xs,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () async {
                          final result = await FilePicker.platform.pickFiles(
                            type: FileType.image,
                            allowMultiple: false,
                            withData: true,
                          );
                          if (result != null && result.files.single.bytes != null) {
                            final file = result.files.single;
                            setState(() {
                              selectedImageBytes = file.bytes;
                              selectedImageName = file.name;
                              pastedImageUrl = null;
                            });
                          }
                        },
                        icon: const Icon(PhosphorIcons.folderOpen, size: 14),
                        label: const Text('File'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          textStyle: AppTypography.labelMedium.copyWith(fontSize: 12),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () {
                          _showPasteUrlDialog(context, (url) {
                            setState(() {
                              pastedImageUrl = url;
                              selectedImageBytes = null;
                              selectedImageName = null;
                            });
                          });
                        },
                        icon: const Icon(PhosphorIcons.link, size: 14),
                        label: const Text('URL'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          textStyle: AppTypography.labelMedium.copyWith(fontSize: 12),
                        ),
                      ),
                      if (user.avatarUrl != null || selectedImageBytes != null || pastedImageUrl != null)
                        OutlinedButton.icon(
                          onPressed: () {
                            setState(() {
                              selectedImageBytes = null;
                              selectedImageName = null;
                              pastedImageUrl = null;
                            });
                          },
                          icon: const Icon(PhosphorIcons.x, size: 14, color: AppColors.error),
                          label: Text(
                            'Remove',
                            style: AppTypography.bodyMedium.copyWith(color: AppColors.error),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            textStyle: AppTypography.labelMedium.copyWith(fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.md),

                  // ─── Display Name ────────────────────────────────────
                  TextFormField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: 'Display Name',
                      prefixIcon: const Icon(PhosphorIcons.user, size: AppDimensions.iconMedium),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: AppColors.surfaceVariant,
                      labelStyle: AppTypography.labelMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.md),

                  // ─── Role Dropdown ──────────────────────────────────
                  DropdownButtonFormField<String>(
                    initialValue: selectedRole,
                    items: const [
                      DropdownMenuItem(value: 'admin', child: Text('Admin')),
                      DropdownMenuItem(value: 'cashier', child: Text('Cashier')),
                    ],
                    onChanged: isOwnProfile
                        ? null // Disable dropdown for own profile
                        : (value) {
                            setState(() => selectedRole = value!);
                          },
                    decoration: InputDecoration(
                      labelText: isOwnProfile ? 'Role (cannot change your own)' : 'Role',
                      prefixIcon: const Icon(PhosphorIcons.userCircle, size: AppDimensions.iconMedium),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: isOwnProfile
                          ? AppColors.borderLight.withValues(alpha: 0.5)
                          : AppColors.surfaceVariant,
                      labelStyle: AppTypography.labelMedium.copyWith(
                        color: isOwnProfile ? AppColors.textMuted : AppColors.textSecondary,
                      ),
                    ),
                    disabledHint: Text(
                      selectedRole.toUpperCase(),
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (isOwnProfile)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'You cannot change your own role.',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.warning,
                          fontSize: 11,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                ),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final newName = nameController.text.trim();
                  if (newName.isEmpty) {
                    _showSnackbar('Display name cannot be empty', isError: true);
                    return;
                  }

                  Navigator.pop(context);

                  String? finalAvatarUrl;
                  if (pastedImageUrl != null && pastedImageUrl!.isNotEmpty) {
                    finalAvatarUrl = pastedImageUrl;
                  } else if (selectedImageBytes != null && selectedImageName != null) {
                    final uploadedUrl = await _userService.uploadAvatar(
                      userId: user.id,
                      bytes: selectedImageBytes!,
                      filename: selectedImageName!,
                    );
                    finalAvatarUrl = uploadedUrl;
                    if (uploadedUrl == null && context.mounted) {
                      _showSnackbar('Avatar upload failed. Profile updated without image.', isError: true);
                    }
                  }

                  await _updateUser(
                    context,
                    user.id,
                    newName,
                    selectedRole,
                    finalAvatarUrl,
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                  ),
                ),
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  // ─── Paste URL Dialog ─────────────────────────────────────────────
  void _showPasteUrlDialog(BuildContext context, Function(String) onPaste) {
    final controller = TextEditingController();
    showDialog(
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
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
              ),
              child: const Icon(PhosphorIcons.link, color: AppColors.primary, size: AppDimensions.iconMedium),
            ),
            const SizedBox(width: AppDimensions.sm),
            Text(
              'Paste Image URL',
              style: AppTypography.headingMedium.copyWith(
                fontSize: 18,
              ),
            ),
          ],
        ),
        content: TextFormField(
          controller: controller,
          decoration: InputDecoration(
            hintText: 'https://example.com/image.jpg',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
              borderSide: BorderSide.none,
            ),
            filled: true,
            fillColor: AppColors.surfaceVariant,
            hintStyle: AppTypography.bodyMedium.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
            ),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final url = controller.text.trim();
              if (url.isNotEmpty && Uri.tryParse(url)?.hasAbsolutePath == true) {
                onPaste(url);
                Navigator.pop(context);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a valid image URL'), backgroundColor: AppColors.error),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  // ─── Update User ──────────────────────────────────────────────────
  Future<void> _updateUser(
    BuildContext context,
    String userId,
    String displayName,
    String role,
    String? avatarUrl,
  ) async {
    try {
      debugPrint('🔄 Updating user ID: $userId');
      debugPrint('📝 New display name: $displayName');
      debugPrint('👤 New role: $role');
      debugPrint('🖼️ Avatar URL: $avatarUrl');

      await _userService.updateProfile(
        userId,
        displayName: displayName,
        avatarUrl: avatarUrl,
        role: role,
      );
      debugPrint('✅ Update successful');

      final index = _users.indexWhere((u) => u.id == userId);
      if (index != -1) {
        final updatedUser = _users[index].copyWith(
          displayName: displayName,
          role: role,
          avatarUrl: avatarUrl,
        );
        _users[index] = updatedUser;
        _applyFilters();
        debugPrint('✅ Local list updated');
      }

      await _loadUsers(forceRefresh: true);

      if (context.mounted) {
        _showSnackbar('Profile updated successfully');
      }
    } catch (e, stackTrace) {
      debugPrint('❌ Update failed: $e');
      debugPrint(stackTrace.toString());
      if (context.mounted) {
        _showSnackbar('Update failed: $e', isError: true);
      }
    }
  }

  // ─── Reset Password Dialog ──────────────────────────────────────
  void _showResetPasswordDialog(AppUser user) {
    showDialog(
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
                color: AppColors.warning.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
              ),
              child: const Icon(PhosphorIcons.lock, color: AppColors.warning, size: AppDimensions.iconMedium),
            ),
            const SizedBox(width: AppDimensions.sm),
            Text(
              'Reset Password',
              style: AppTypography.headingMedium.copyWith(
                fontSize: 18,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Reset password for ${user.email}?',
              style: AppTypography.bodyMedium,
            ),
            const SizedBox(height: AppDimensions.sm),
            Text(
              'This will send a password reset email to the user.',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
            ),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _showSnackbar('Password reset email sent (coming soon)');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
              ),
            ),
            child: const Text('Send Reset Email'),
          ),
        ],
      ),
    );
  }
}

// ─── Helper Classes ──────────────────────────────────────────────────
class _SummaryItem {
  final String title;
  final String value;
  final IconData icon;
  final Gradient gradient;

  const _SummaryItem({
    required this.title,
    required this.value,
    required this.icon,
    required this.gradient,
  });
}

class _ResponsiveSummaryGrid extends StatelessWidget {
  final List<Widget> children;

  const _ResponsiveSummaryGrid({required this.children});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    int crossAxisCount = 3;
    if (screenWidth < 700) crossAxisCount = 2;
    if (screenWidth < 450) crossAxisCount = 1;

    return LayoutBuilder(
      builder: (context, constraints) {
        final spacing = AppDimensions.md;
        final width = (constraints.maxWidth - (crossAxisCount - 1) * spacing) / crossAxisCount;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: children.map((child) => SizedBox(width: width, child: child)).toList(),
        );
      },
    );
  }
}