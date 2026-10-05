// lib/admin/users/widgets/dialogs/user_edit_dialog.dart
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:retail_pos/models/app_user.dart';
import 'package:retail_pos/services/user_service.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';



class UserEditDialog extends StatefulWidget {
  final AppUser user;
  final bool isOwnProfile;
  final Future<void> Function(String displayName, String role, String? avatarUrl) onSave;

  const UserEditDialog({
    super.key,
    required this.user,
    required this.isOwnProfile,
    required this.onSave,
  });

  @override
  State<UserEditDialog> createState() => _UserEditDialogState();
}

class _UserEditDialogState extends State<UserEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late String _selectedRole;
  Uint8List? _selectedImageBytes;
  String? _selectedImageName;
  String? _pastedImageUrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.displayName ?? '');
    _selectedRole = widget.user.role;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickImageFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
      withData: true,
    );
    if (result != null && result.files.single.bytes != null) {
      final file = result.files.single;
      setState(() {
        _selectedImageBytes = file.bytes;
        _selectedImageName = file.name;
        _pastedImageUrl = null;
      });
    }
  }

  void _showPasteUrlDialog() {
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
                color: AppColors.primary.withAlpha(25),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
              ),
              child: const Icon(PhosphorIcons.link, color: AppColors.primary, size: AppDimensions.iconMedium),
            ),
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
            fillColor: AppColors.surfaceVariant,
            hintStyle: AppTypography.bodyMedium.copyWith(color: AppColors.textMuted),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final url = controller.text.trim();
              if (url.isNotEmpty && Uri.tryParse(url)?.hasAbsolutePath == true) {
                setState(() {
                  _pastedImageUrl = url;
                  _selectedImageBytes = null;
                  _selectedImageName = null;
                });
                Navigator.pop(context);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a valid image URL'), backgroundColor: AppColors.error),
                );
              }
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  void _removeAvatar() {
    setState(() {
      _selectedImageBytes = null;
      _selectedImageName = null;
      _pastedImageUrl = null;
    });
  }

  @override
  Widget build(BuildContext context) {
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
              color: AppColors.primary.withAlpha(25),
              borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
            ),
            child: const Icon(PhosphorIcons.pencil, color: AppColors.primary, size: AppDimensions.iconMedium),
          ),
          const SizedBox(width: AppDimensions.sm),
          Text(
            widget.isOwnProfile ? 'Edit Your Profile' : 'Edit User',
            style: AppTypography.headingMedium.copyWith(fontSize: 18),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Avatar
              Stack(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: AppColors.borderLight,
                    backgroundImage: _selectedImageBytes != null
                        ? MemoryImage(_selectedImageBytes!)
                        : (_pastedImageUrl != null && _pastedImageUrl!.isNotEmpty
                            ? NetworkImage(_pastedImageUrl!)
                            : (widget.user.avatarUrl != null && widget.user.avatarUrl!.isNotEmpty
                                ? NetworkImage(widget.user.avatarUrl!)
                                : null)),
                    child: (_selectedImageBytes == null &&
                            (_pastedImageUrl == null || _pastedImageUrl!.isEmpty) &&
                            (widget.user.avatarUrl == null || widget.user.avatarUrl!.isEmpty))
                        ? Icon(
                            PhosphorIcons.camera,
                            size: 40,
                            color: AppColors.textMuted,
                          )
                        : null,
                  ),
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

              // Avatar action buttons
              Wrap(
                spacing: AppDimensions.xs,
                runSpacing: AppDimensions.xs,
                children: [
                  ElevatedButton.icon(
                    onPressed: _pickImageFile,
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
                    onPressed: _showPasteUrlDialog,
                    icon: const Icon(PhosphorIcons.link, size: 14),
                    label: const Text('URL'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      textStyle: AppTypography.labelMedium.copyWith(fontSize: 12),
                    ),
                  ),
                  if (widget.user.avatarUrl != null || _selectedImageBytes != null || _pastedImageUrl != null)
                    OutlinedButton.icon(
                      onPressed: _removeAvatar,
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

              // Display Name
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Display Name',
                  prefixIcon: const Icon(PhosphorIcons.user, size: AppDimensions.iconMedium),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: AppColors.surfaceVariant,
                  labelStyle: AppTypography.labelMedium.copyWith(color: AppColors.textSecondary),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Display name is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppDimensions.md),

              // Role Dropdown
              DropdownButtonFormField<String>(
                initialValue: _selectedRole,
                items: const [
                  DropdownMenuItem(value: 'admin', child: Text('Admin')),
                  DropdownMenuItem(value: 'cashier', child: Text('Cashier')),
                ],
                onChanged: widget.isOwnProfile ? null : (value) => setState(() => _selectedRole = value!),
                decoration: InputDecoration(
                  labelText: widget.isOwnProfile ? 'Role (cannot change your own)' : 'Role',
                  prefixIcon: const Icon(PhosphorIcons.userCircle, size: AppDimensions.iconMedium),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: widget.isOwnProfile
                      ? AppColors.borderLight.withAlpha(130)
                      : AppColors.surfaceVariant,
                  labelStyle: AppTypography.labelMedium.copyWith(
                    color: widget.isOwnProfile ? AppColors.textMuted : AppColors.textSecondary,
                  ),
                ),
                disabledHint: Text(
                  _selectedRole.toUpperCase(),
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (widget.isOwnProfile)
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
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
            ),
          ),
          child: _saving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Text('Save'),
        ),
      ],
    );
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;
    final newName = _nameController.text.trim();
    final newRole = _selectedRole;

    setState(() => _saving = true);

    // Determine final avatar URL (if new image selected)
    String? finalAvatarUrl;
    if (_pastedImageUrl != null && _pastedImageUrl!.isNotEmpty) {
      finalAvatarUrl = _pastedImageUrl;
    } else if (_selectedImageBytes != null && _selectedImageName != null) {
      // Upload avatar using UserService
      try {
        final uploadedUrl = await UserService().uploadAvatar(
          userId: widget.user.id,
          bytes: _selectedImageBytes!,
          filename: _selectedImageName!,
        );
        finalAvatarUrl = uploadedUrl;
      } catch (e) {
        // ignore upload error, proceed with update without image
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Avatar upload failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } else {
      // Keep existing avatar URL if no change
      finalAvatarUrl = widget.user.avatarUrl;
    }

    // Perform update via onSave callback
    try {
      await widget.onSave(newName, newRole, finalAvatarUrl);
      if (context.mounted) Navigator.pop(context);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Update failed: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}