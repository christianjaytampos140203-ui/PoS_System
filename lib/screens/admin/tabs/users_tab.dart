import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:file_picker/file_picker.dart';

// Theme
import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../theme/app_dimensions.dart';

// Services & Models
import '../../../services/user_service.dart';
import '../../../models/app_user.dart';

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
    _loadUsers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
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

  @override
  Widget build(BuildContext context) {
    final totalUsers = _users.length;
    final adminCount = _users.where((u) => u.role == 'admin').length;
    final cashierCount = _users.where((u) => u.role == 'cashier').length;

    return Padding(
      padding: const EdgeInsets.all(AppDimensions.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    PhosphorIcons.users,
                    size: AppDimensions.iconLarge,
                    color: AppColors.textPrimary.withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: AppDimensions.md),
                  Text(
                    'User Management',
                    style: AppTypography.headingLarge,
                  ),
                ],
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(PhosphorIcons.arrowsClockwise),
                    onPressed: _loadUsers,
                    tooltip: 'Refresh',
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  ElevatedButton.icon(
                    onPressed: () {
                      _showSnackbar('Add user feature coming soon.');
                    },
                    icon: const Icon(PhosphorIcons.userPlus, size: AppDimensions.iconMedium),
                    label: const Text('Add User'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: AppDimensions.elevationLow,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.lg,
                        vertical: AppDimensions.md,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                      ),
                      textStyle: AppTypography.buttonText,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.md),

          FadeTransition(
            opacity: _fadeAnimation,
            child: Row(
              children: [
                _buildSummaryCard('Total Users', '$totalUsers', PhosphorIcons.users, AppColors.primary),
                const SizedBox(width: AppDimensions.md),
                _buildSummaryCard('Admins', '$adminCount', PhosphorIcons.userCircle, AppColors.primary),
                const SizedBox(width: AppDimensions.md),
                _buildSummaryCard('Cashiers', '$cashierCount', PhosphorIcons.user, AppColors.info),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.lg),

          Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.borderLight,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                    border: Border.all(color: AppColors.border, width: 1),
                  ),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search by name or email...',
                      prefixIcon: const Icon(
                        PhosphorIcons.magnifyingGlass,
                        color: AppColors.textSecondary,
                        size: AppDimensions.iconMedium,
                      ),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(PhosphorIcons.x, size: AppDimensions.iconMedium),
                              onPressed: _clearSearch,
                              splashRadius: 20,
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.md,
                        vertical: AppDimensions.md,
                      ),
                      hintStyle: AppTypography.bodyMedium,
                    ),
                    onChanged: (_) => _applyFilters(),
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.md),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm),
                decoration: BoxDecoration(
                  color: AppColors.borderLight,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                  border: Border.all(color: AppColors.border, width: 1),
                ),
                child: DropdownButton<String>(
                  value: _roleFilter,
                  items: ['All', 'admin', 'cashier'].map((role) {
                    return DropdownMenuItem(
                      value: role,
                      child: Text(
                        role == 'All' ? 'All Roles' : role.toUpperCase(),
                        style: AppTypography.bodyMedium,
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() => _roleFilter = value!);
                    _applyFilters();
                  },
                  underline: const SizedBox.shrink(),
                  icon: const Icon(PhosphorIcons.caretDown, size: 16),
                  dropdownColor: AppColors.surface,
                  elevation: AppDimensions.elevationLow.toInt(),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.lg),

          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(PhosphorIcons.warning, size: 48, color: AppColors.error),
                            const SizedBox(height: AppDimensions.sm),
                            Text(
                              'Failed to load users: $_error',
                              style: AppTypography.bodyMedium.copyWith(color: AppColors.error),
                            ),
                            const SizedBox(height: AppDimensions.md),
                            ElevatedButton(
                              onPressed: _loadUsers,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : _filteredUsers.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  PhosphorIcons.users,
                                  size: 80,
                                  color: AppColors.textMuted.withValues(alpha: 0.3),
                                ),
                                const SizedBox(height: AppDimensions.md),
                                Text(
                                  _searchController.text.isNotEmpty || _roleFilter != 'All'
                                      ? 'No users match your filters.'
                                      : 'No users found.',
                                  style: AppTypography.headingSmall.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            itemCount: _filteredUsers.length,
                            itemBuilder: (context, index) {
                              final user = _filteredUsers[index];
                              return _buildUserCard(user);
                            },
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Card(
        elevation: AppDimensions.elevationLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppDimensions.md,
            horizontal: AppDimensions.md,
          ),
          child: Row(
            children: [
              Icon(icon, size: AppDimensions.iconMedium, color: color),
              const SizedBox(width: AppDimensions.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.labelMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    value,
                    style: AppTypography.headingSmall.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUserCard(AppUser user) {
    final isAdmin = user.role == 'admin';
    final displayName = user.displayName ?? user.email.split('@').first;

    return Card(
      elevation: AppDimensions.elevationLow,
      margin: const EdgeInsets.symmetric(vertical: AppDimensions.xs),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        side: BorderSide(color: AppColors.border.withValues(alpha: 0.5), width: 0.5),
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
                color: isAdmin ? AppColors.primary : AppColors.border,
                borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
              ),
              child: Text(
                isAdmin ? 'Admin' : 'Cashier',
                style: AppTypography.labelSmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isAdmin ? Colors.white : AppColors.textSecondary,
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
                  onPressed: () => _showEditDialog(user),
                  tooltip: 'Edit Profile',
                  splashRadius: 20,
                ),
                if (!isAdmin)
                  IconButton(
                    icon: const Icon(PhosphorIcons.lock, size: AppDimensions.iconSmall),
                    color: AppColors.warning,
                    onPressed: () => _showResetPasswordDialog(user),
                    tooltip: 'Reset Password',
                    splashRadius: 20,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── Edit Dialog with URL paste ──────────────────────────────────
  void _showEditDialog(AppUser user) {
    final nameController = TextEditingController(text: user.displayName ?? '');
    String selectedRole = user.role;

    // ─── Local state for avatar sources (bytes instead of File) ──
    Uint8List? selectedImageBytes;
    String? selectedImageName;
    String? pastedImageUrl;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) {
          // Determine the avatar to display:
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
              borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
            ),
            title: Row(
              children: [
                const Icon(PhosphorIcons.pencil, color: AppColors.primary),
                const SizedBox(width: AppDimensions.sm),
                Text(
                  'Edit User',
                  style: AppTypography.headingMedium.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            content: Column(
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
                    // Choose File
                    ElevatedButton.icon(
                      onPressed: () async {
                        final result = await FilePicker.platform.pickFiles(
                          type: FileType.image,
                          allowMultiple: false,
                          withData: true, // ✅ required for web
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
                      label: const Text('Choose File'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        textStyle: AppTypography.labelMedium.copyWith(fontSize: 12),
                      ),
                    ),
                    // Paste URL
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
                      label: const Text('Paste URL'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        textStyle: AppTypography.labelMedium.copyWith(fontSize: 12),
                      ),
                    ),
                    // Remove avatar (set to null)
                    if (user.avatarUrl != null || selectedImageBytes != null || pastedImageUrl != null)
                      OutlinedButton.icon(
                        onPressed: () {
                          setState(() {
                            selectedImageBytes = null;
                            selectedImageName = null;
                            pastedImageUrl = null;
                          });
                        },
                        icon: const Icon(PhosphorIcons.x, size: 14, color: Colors.red),
                        label: const Text('Remove', style: TextStyle(color: Colors.red)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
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
                    fillColor: AppColors.borderLight,
                    labelStyle: AppTypography.labelMedium,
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
                  onChanged: (value) {
                    setState(() => selectedRole = value!);
                  },
                  decoration: InputDecoration(
                    labelText: 'Role',
                    prefixIcon: const Icon(PhosphorIcons.userCircle, size: AppDimensions.iconMedium),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: AppColors.borderLight,
                    labelStyle: AppTypography.labelMedium,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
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

                  // ─── Determine final avatar URL ──────────────────
                  String? finalAvatarUrl;
                  if (pastedImageUrl != null && pastedImageUrl!.isNotEmpty) {
                    finalAvatarUrl = pastedImageUrl;
                  } else if (selectedImageBytes != null && selectedImageName != null) {
                    // ✅ Upload using bytes + filename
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
                  // If both are null, we keep the existing avatar (or set to null if removed via button)

                  // ─── Update user ──────────────────────────────────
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
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        title: Row(
          children: [
            const Icon(PhosphorIcons.link, color: AppColors.primary),
            const SizedBox(width: AppDimensions.sm),
            Text(
              'Paste Image URL',
              style: AppTypography.headingMedium.copyWith(fontSize: 18),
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
            fillColor: AppColors.borderLight,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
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
                  const SnackBar(content: Text('Please enter a valid image URL')),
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

  // ─── UPDATE METHOD ──────────────────────────────────────────────────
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

      debugPrint('💾 Updating profile...');
      await _userService.updateProfile(
        userId,
        displayName: displayName,
        avatarUrl: avatarUrl,
        role: role,
      );
      debugPrint('✅ Update successful');

      // ─── Update local list immediately ────────────────────────────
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

  void _showResetPasswordDialog(AppUser user) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        title: Row(
          children: [
            const Icon(PhosphorIcons.lock, color: AppColors.warning),
            const SizedBox(width: AppDimensions.sm),
            Text(
              'Reset Password',
              style: AppTypography.headingMedium.copyWith(fontSize: 18),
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
            style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _showSnackbar('Password reset email sent (coming soon)');
              // TODO: Implement Supabase Admin API password reset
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