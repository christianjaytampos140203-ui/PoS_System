// lib/screens/admin/tabs/suppliers_tab.dart
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:file_picker/file_picker.dart';

// Theme
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_typography.dart';
import '../../../../theme/app_dimensions.dart';

// Models & Providers
import '../../../../models/supplier.dart';
import '../../../../providers/supplier_provider.dart';
import '../../../../providers/product_provider.dart';

class SuppliersTab extends StatefulWidget {
  const SuppliersTab({super.key});

  @override
  State<SuppliersTab> createState() => _SuppliersTabState();
}

class _SuppliersTabState extends State<SuppliersTab> {
  final TextEditingController _searchController = TextEditingController();
  String _statusFilter = 'all'; // 'all', 'active', 'archived'

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<SupplierProvider>(context, listen: false)
          .loadSuppliers(forceRefresh: false);
      Provider.of<ProductProvider>(context, listen: false)
          .loadProducts(includeArchived: false, forceRefresh: false);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ─── Show Add/Edit Form (unchanged) ──────────────────────────────
  void _showForm({Supplier? supplier}) {
    final isEditing = supplier != null;
    final nameController = TextEditingController(text: supplier?.name ?? '');
    final contactController = TextEditingController(text: supplier?.contactPerson ?? '');
    final emailController = TextEditingController(text: supplier?.email ?? '');
    final phoneController = TextEditingController(text: supplier?.phone ?? '');
    final addressController = TextEditingController(text: supplier?.address ?? '');

    Uint8List? selectedImageBytes;
    String? selectedImageName;
    String? pastedImageUrl;
    String? currentAvatarUrl = supplier?.avatarUrl;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          Widget? avatarWidget;
          if (selectedImageBytes != null) {
            avatarWidget = CircleAvatar(
              radius: 40,
              backgroundColor: AppColors.borderLight,
              backgroundImage: MemoryImage(selectedImageBytes!),
            );
          } else if (pastedImageUrl != null && pastedImageUrl!.isNotEmpty) {
            avatarWidget = CircleAvatar(
              radius: 40,
              backgroundColor: AppColors.borderLight,
              backgroundImage: NetworkImage(pastedImageUrl!),
            );
          } else if (currentAvatarUrl != null && currentAvatarUrl!.isNotEmpty) {
            avatarWidget = CircleAvatar(
              radius: 40,
              backgroundColor: AppColors.borderLight,
              backgroundImage: NetworkImage(currentAvatarUrl!),
            );
          } else {
            avatarWidget = CircleAvatar(
              radius: 40,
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
                  child: Icon(
                    isEditing ? PhosphorIcons.pencil : PhosphorIcons.plus,
                    color: AppColors.primary,
                    size: AppDimensions.iconMedium,
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Text(
                  isEditing ? 'Edit Supplier' : 'Add Supplier',
                  style: AppTypography.headingMedium.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 500,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ─── Avatar ──────────────────────────────────────────
                    GestureDetector(
                      onTap: () => _showImageSourceOptions(context, (source) async {
                        if (source == 'file') {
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
                        } else if (source == 'url') {
                          _showPasteUrlDialog(context, (url) {
                            setState(() {
                              pastedImageUrl = url;
                              selectedImageBytes = null;
                              selectedImageName = null;
                            });
                          });
                        }
                      }),
                      child: Stack(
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
                    ),
                    const SizedBox(height: AppDimensions.md),
                    if (selectedImageBytes != null || pastedImageUrl != null || currentAvatarUrl != null)
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            selectedImageBytes = null;
                            selectedImageName = null;
                            pastedImageUrl = null;
                            currentAvatarUrl = null;
                          });
                        },
                        icon: const Icon(PhosphorIcons.x, size: 14, color: AppColors.error),
                        label: Text(
                          'Remove Avatar',
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    const SizedBox(height: AppDimensions.md),

                    // ─── Name ──────────────────────────────────────────
                    TextFormField(
                      controller: nameController,
                      decoration: _inputDecoration('Supplier Name *'),
                      validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: AppDimensions.md),

                    // ─── Contact Person ────────────────────────────────
                    TextFormField(
                      controller: contactController,
                      decoration: _inputDecoration('Contact Person'),
                    ),
                    const SizedBox(height: AppDimensions.md),

                    // ─── Email ──────────────────────────────────────────
                    TextFormField(
                      controller: emailController,
                      decoration: _inputDecoration('Email'),
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: AppDimensions.md),

                    // ─── Phone ──────────────────────────────────────────
                    TextFormField(
                      controller: phoneController,
                      decoration: _inputDecoration('Phone'),
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: AppDimensions.md),

                    // ─── Address ────────────────────────────────────────
                    TextFormField(
                      controller: addressController,
                      decoration: _inputDecoration('Address'),
                      maxLines: 2,
                    ),
                  ],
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
                onPressed: () async {
                  final name = nameController.text.trim();
                  if (name.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Supplier name is required'), backgroundColor: AppColors.error),
                    );
                    return;
                  }

                  String? finalAvatarUrl = currentAvatarUrl;
                  if (selectedImageBytes != null && selectedImageName != null) {
                    final provider = Provider.of<SupplierProvider>(context, listen: false);
                    final uploaded = await provider.uploadAvatar(
                      supplier?.id ?? 'temp',
                      selectedImageBytes!,
                      selectedImageName!,
                    );
                    if (uploaded != null) {
                      finalAvatarUrl = uploaded;
                    }
                  } else if (pastedImageUrl != null && pastedImageUrl!.isNotEmpty) {
                    finalAvatarUrl = pastedImageUrl;
                  }

                  final supplierData = Supplier(
                    id: supplier?.id ?? '',
                    name: name,
                    contactPerson: contactController.text.trim().isNotEmpty
                        ? contactController.text.trim()
                        : null,
                    email: emailController.text.trim().isNotEmpty
                        ? emailController.text.trim()
                        : null,
                    phone: phoneController.text.trim().isNotEmpty
                        ? phoneController.text.trim()
                        : null,
                    address: addressController.text.trim().isNotEmpty
                        ? addressController.text.trim()
                        : null,
                    createdAt: supplier?.createdAt ?? DateTime.now(),
                    avatarUrl: finalAvatarUrl,
                    isArchived: supplier?.isArchived ?? false,
                  );

                  try {
                    final provider = Provider.of<SupplierProvider>(context, listen: false);
                    final productProvider = Provider.of<ProductProvider>(context, listen: false);
                    if (isEditing) {
                      await provider.updateSupplier(supplierData);
                    } else {
                      await provider.addSupplier(supplierData);
                    }
                    await provider.loadSuppliers(forceRefresh: true);
                    await productProvider.loadProducts(includeArchived: false, forceRefresh: true);
                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isEditing
                                ? 'Supplier updated successfully'
                                : 'Supplier added successfully',
                          ),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error: $e'),
                          backgroundColor: AppColors.error,
                        ),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                  ),
                ),
                child: Text(isEditing ? 'Update' : 'Add'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showImageSourceOptions(BuildContext context, Function(String) onSelected) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusLarge)),
      ),
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(PhosphorIcons.folderOpen, color: AppColors.primary),
              title: Text(
                'Choose from Gallery',
                style: AppTypography.bodyMedium,
              ),
              onTap: () {
                Navigator.pop(context);
                onSelected('file');
              },
            ),
            ListTile(
              leading: const Icon(PhosphorIcons.link, color: AppColors.primary),
              title: Text(
                'Paste Image URL',
                style: AppTypography.bodyMedium,
              ),
              onTap: () {
                Navigator.pop(context);
                onSelected('url');
              },
            ),
          ],
        ),
      ),
    );
  }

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
            const Icon(PhosphorIcons.link, color: AppColors.primary),
            const SizedBox(width: AppDimensions.sm),
            Text('Paste Image URL', style: AppTypography.headingMedium.copyWith(fontSize: 18)),
          ],
        ),
        content: TextFormField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'https://example.com/logo.png',
            border: OutlineInputBorder(),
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
                  const SnackBar(content: Text('Please enter a valid URL'), backgroundColor: AppColors.error),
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

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: AppTypography.labelMedium.copyWith(
        color: AppColors.textSecondary,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        borderSide: BorderSide.none,
      ),
      filled: true,
      fillColor: AppColors.surfaceVariant,
    );
  }

  // ─── Archive/Unarchive Actions ──────────────────────────────────
  Future<void> _confirmArchive(BuildContext context, String id, String name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        title: Row(
          children: [
            const Icon(PhosphorIcons.archive, color: AppColors.warning),
            const SizedBox(width: AppDimensions.sm),
            Text('Archive Supplier', style: AppTypography.headingMedium.copyWith(fontSize: 18)),
          ],
        ),
        content: Text(
          'Archive "$name"? Products will remain but supplier will be hidden.',
          style: AppTypography.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        final provider = Provider.of<SupplierProvider>(context, listen: false);
        final productProvider = Provider.of<ProductProvider>(context, listen: false);
        await provider.archiveSupplier(id);
        await provider.loadSuppliers(forceRefresh: true);
        await productProvider.loadProducts(includeArchived: false, forceRefresh: true);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Supplier archived successfully'), backgroundColor: AppColors.success),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
          );
        }
      }
    }
  }

  Future<void> _confirmUnarchive(BuildContext context, String id, String name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        title: Row(
          children: [
            const Icon(PhosphorIcons.archive, color: AppColors.success),
            const SizedBox(width: AppDimensions.sm),
            Text('Unarchive Supplier', style: AppTypography.headingMedium.copyWith(fontSize: 18)),
          ],
        ),
        content: Text(
          'Unarchive "$name"? It will become visible again.',
          style: AppTypography.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.success),
            child: const Text('Unarchive'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        final provider = Provider.of<SupplierProvider>(context, listen: false);
        final productProvider = Provider.of<ProductProvider>(context, listen: false);
        await provider.unarchiveSupplier(id);
        await provider.loadSuppliers(forceRefresh: true);
        await productProvider.loadProducts(includeArchived: false, forceRefresh: true);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Supplier unarchived successfully'), backgroundColor: AppColors.success),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final supplierProvider = Provider.of<SupplierProvider>(context);
    final productProvider = Provider.of<ProductProvider>(context);
    final allSuppliers = supplierProvider.suppliers;

    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < 600;
    final isMedium = screenWidth >= 600 && screenWidth < 900;
    final padding = AppDimensions.responsivePadding(context);
    final titleFontSize = isSmall ? 18.0 : (isMedium ? 20.0 : 24.0);

    // Product count per supplier
    final productCountMap = <String, int>{};
    for (final product in productProvider.products) {
      if (product.isArchived) continue;
      final supplierName = product.supplierName;
      if (supplierName != null && supplierName.isNotEmpty) {
        productCountMap[supplierName] = (productCountMap[supplierName] ?? 0) + 1;
      }
    }

    final query = _searchController.text.toLowerCase().trim();
    final filteredSuppliers = allSuppliers.where((sup) {
      // Status filter
      if (_statusFilter == 'active' && sup.isArchived) return false;
      if (_statusFilter == 'archived' && !sup.isArchived) return false;
      // Search filter
      final nameMatch = sup.name.toLowerCase().contains(query);
      final contactMatch = sup.contactPerson?.toLowerCase().contains(query) ?? false;
      final emailMatch = sup.email?.toLowerCase().contains(query) ?? false;
      return nameMatch || contactMatch || emailMatch;
    }).toList();

    final totalSuppliers = allSuppliers.length;
    final activeSuppliers = allSuppliers.where((s) => !s.isArchived).length;
    final totalProductsWithSupplier = productCountMap.values.fold(0, (sum, count) => sum + count);

    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ─── Header ──────────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Left: Icon + Title
              Row(
                children: [
                  Icon(
                    PhosphorIcons.truck,
                    size: isSmall ? AppDimensions.iconMedium : AppDimensions.iconLarge,
                    color: AppColors.textPrimary,
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Text(
                    'Suppliers',
                    style: AppTypography.headingLarge.copyWith(
                      fontSize: titleFontSize,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              // Right: Refresh + Add button
              Row(
                children: [
                  IconButton(
                    icon: Icon(
                      PhosphorIcons.arrowsClockwise,
                      size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                      color: AppColors.textSecondary,
                    ),
                    onPressed: () {
                      supplierProvider.loadSuppliers(forceRefresh: true);
                      productProvider.loadProducts(includeArchived: false, forceRefresh: true);
                    },
                    tooltip: 'Refresh',
                  ),
                  if (!isSmall) const SizedBox(width: AppDimensions.sm),
                  ElevatedButton.icon(
                    onPressed: () => _showForm(),
                    icon: Icon(
                      PhosphorIcons.plus,
                      size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                      color: Colors.white,
                    ),
                    label: isSmall ? const Text('Add') : const Text('Add Supplier'),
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
          ),
          const SizedBox(height: AppDimensions.lg),

          // ─── Summary Cards ──────────────────────────────────────────
          Wrap(
            spacing: AppDimensions.md,
            runSpacing: AppDimensions.md,
            children: [
              _buildSummaryCard(
                title: 'Total Suppliers',
                value: '$totalSuppliers',
                icon: PhosphorIcons.truck,
                color: AppColors.primary,
                isSmall: isSmall,
              ),
              _buildSummaryCard(
                title: 'Active Suppliers',
                value: '$activeSuppliers',
                icon: PhosphorIcons.truck,
                color: AppColors.success,
                isSmall: isSmall,
              ),
              _buildSummaryCard(
                title: 'Products Supplied',
                value: '$totalProductsWithSupplier',
                icon: PhosphorIcons.package,
                color: AppColors.info,
                isSmall: isSmall,
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.lg),

          // ─── Filter Bar (unified with Sales/Stock) ──────────────────
          _buildFilterBar(isSmall),
          const SizedBox(height: AppDimensions.md),

          // ─── Supplier List ──────────────────────────────────────
          Expanded(
            child: supplierProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredSuppliers.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: () async {
                          await supplierProvider.loadSuppliers(forceRefresh: true);
                          await productProvider.loadProducts(includeArchived: false, forceRefresh: true);
                        },
                        color: AppColors.primary,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(vertical: AppDimensions.xs),
                          itemCount: filteredSuppliers.length,
                          itemBuilder: (context, index) {
                            final sup = filteredSuppliers[index];
                            final productCount = productCountMap[sup.name] ?? 0;
                            final isArchived = sup.isArchived;
                            return _buildSupplierCard(
                              sup,
                              productCount,
                              isArchived,
                              isSmall,
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  // ─── New Filter Bar (matches Sales/Stock style) ──────────────────
  Widget _buildFilterBar(bool isSmall) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
        vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.3),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // ─── Search Field ──────────────────────────────────────────
          Expanded(
            flex: 3,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                border: Border.all(color: AppColors.border.withValues(alpha: 0.2)),
              ),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: isSmall ? 'Search...' : 'Search by name, contact or email...',
                  prefixIcon: Icon(
                    PhosphorIcons.magnifyingGlass,
                    size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                    color: AppColors.textSecondary,
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: Icon(
                            PhosphorIcons.x,
                            size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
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
                onChanged: (_) => setState(() {}),
              ),
            ),
          ),
          const SizedBox(width: AppDimensions.md),

          // ─── Status Dropdown ────────────────────────────────────────
          Container(
            padding: EdgeInsets.symmetric(horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
              border: Border.all(color: AppColors.border.withValues(alpha: 0.3)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _statusFilter,
                hint: Row(
                  children: [
                    Icon(PhosphorIcons.funnel, size: isSmall ? 14 : 16, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Text(
                      'Status',
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: isSmall ? 11 : 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('All')),
                  DropdownMenuItem(value: 'active', child: Text('Active')),
                  DropdownMenuItem(value: 'archived', child: Text('Archived')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _statusFilter = value);
                  }
                },
                icon: Icon(PhosphorIcons.caretDown, size: isSmall ? 14 : 16, color: AppColors.textSecondary),
                style: AppTypography.bodyMedium.copyWith(
                  fontSize: isSmall ? 12 : 14,
                  color: AppColors.textPrimary,
                ),
                dropdownColor: AppColors.surface,
                elevation: AppDimensions.elevationLow.toInt(),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
              ),
            ),
          ),

          // ─── Clear Button (only when filters are active) ───────────
          if (_searchController.text.isNotEmpty || _statusFilter != 'all')
            const SizedBox(width: AppDimensions.md),
          if (_searchController.text.isNotEmpty || _statusFilter != 'all')
            TextButton.icon(
              onPressed: () {
                setState(() {
                  _searchController.clear();
                  _statusFilter = 'all';
                });
              },
              icon: Icon(
                PhosphorIcons.x,
                size: isSmall ? 14 : 16,
                color: AppColors.error,
              ),
              label: Text(
                'Clear',
                style: AppTypography.labelMedium.copyWith(
                  fontSize: isSmall ? 11 : 13,
                  color: AppColors.error,
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.error,
                padding: EdgeInsets.symmetric(
                  horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
                  vertical: AppDimensions.xs,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ─── Supplier Card (unchanged) ──────────────────────────────────
  Widget _buildSupplierCard(
    Supplier sup,
    int productCount,
    bool isArchived,
    bool isSmall,
  ) {
    return Card(
      elevation: AppDimensions.elevationLow,
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.04),
      margin: const EdgeInsets.symmetric(
        vertical: AppDimensions.xs,
        horizontal: AppDimensions.xs,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        side: BorderSide(
          color: isArchived ? AppColors.border : Colors.transparent,
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.md,
          vertical: AppDimensions.sm,
        ),
        child: Row(
          children: [
            // Avatar
            CircleAvatar(
              radius: isSmall ? 18 : 22,
              backgroundColor: AppColors.borderLight,
              backgroundImage: sup.avatarUrl != null && sup.avatarUrl!.isNotEmpty
                  ? NetworkImage(sup.avatarUrl!)
                  : null,
              child: sup.avatarUrl == null || sup.avatarUrl!.isEmpty
                  ? Text(
                      sup.name.isNotEmpty ? sup.name[0].toUpperCase() : '?',
                      style: AppTypography.labelMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                        fontSize: isSmall ? 14 : 16,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: AppDimensions.md),
            // Name and contact info
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sup.name,
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: isArchived ? FontWeight.w400 : FontWeight.w600,
                      color: isArchived ? AppColors.textMuted : AppColors.textPrimary,
                      fontSize: isSmall ? 13 : 14,
                      decoration: isArchived ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  if (sup.contactPerson != null && sup.contactPerson!.isNotEmpty)
                    Text(
                      sup.contactPerson!,
                      style: AppTypography.bodySmall.copyWith(
                        color: isArchived ? AppColors.textMuted : AppColors.textSecondary,
                        fontSize: isSmall ? 11 : 12,
                        decoration: isArchived ? TextDecoration.lineThrough : null,
                      ),
                    ),
                ],
              ),
            ),
            // Products count
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: productCount > 0
                    ? AppColors.info.withValues(alpha: 0.1)
                    : AppColors.border.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
              ),
              child: Text(
                '$productCount products',
                style: AppTypography.labelSmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: productCount > 0 ? AppColors.info : AppColors.textMuted,
                  fontSize: isSmall ? 9 : 10,
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            // Status
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: isArchived
                    ? AppColors.borderLight
                    : AppColors.success.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
              ),
              child: Text(
                isArchived ? 'Archived' : 'Active',
                style: AppTypography.labelSmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isArchived ? AppColors.textMuted : AppColors.success,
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
                  onPressed: () => _showForm(supplier: sup),
                  tooltip: 'Edit',
                  isSmall: isSmall,
                ),
                if (!isArchived)
                  _actionButton(
                    icon: PhosphorIcons.archive,
                    color: AppColors.textSecondary,
                    onPressed: () => _confirmArchive(context, sup.id, sup.name),
                    tooltip: 'Archive',
                    isSmall: isSmall,
                  )
                else
                  _actionButton(
                    icon: PhosphorIcons.archive,
                    color: AppColors.success,
                    onPressed: () => _confirmUnarchive(context, sup.id, sup.name),
                    tooltip: 'Unarchive',
                    isSmall: isSmall,
                  ),
                _actionButton(
                  icon: PhosphorIcons.trash,
                  color: AppColors.error,
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
                        ),
                        title: Row(
                          children: [
                            const Icon(PhosphorIcons.trash, color: AppColors.error),
                            const SizedBox(width: AppDimensions.sm),
                            Text('Delete Supplier', style: AppTypography.headingMedium.copyWith(fontSize: 18)),
                          ],
                        ),
                        content: Text(
                          'Delete "${sup.name}"? This will not delete products.',
                          style: AppTypography.bodyMedium,
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            style: TextButton.styleFrom(foregroundColor: AppColors.error),
                            child: const Text('Delete'),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      try {
                        final provider = Provider.of<SupplierProvider>(context, listen: false);
                        final productProvider = Provider.of<ProductProvider>(context, listen: false);
                        await provider.deleteSupplier(sup.id);
                        await provider.loadSuppliers(forceRefresh: true);
                        await productProvider.loadProducts(includeArchived: false, forceRefresh: true);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Supplier deleted'), backgroundColor: AppColors.success),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
                          );
                        }
                      }
                    }
                  },
                  tooltip: 'Delete',
                  isSmall: isSmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── Empty State ──────────────────────────────────────────────────
  Widget _buildEmptyState() {
    final hasFilters = _searchController.text.isNotEmpty || _statusFilter != 'all';
    String title;
    String subtitle;
    IconData icon;
    if (hasFilters) {
      title = 'No Results Found';
      subtitle = 'Try adjusting your search or status filter.';
      icon = PhosphorIcons.magnifyingGlass;
    } else {
      title = 'No Suppliers';
      subtitle = 'Add your first supplier using the "Add Supplier" button.';
      icon = PhosphorIcons.truck;
    }
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.borderLight.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 80, color: AppColors.textMuted.withValues(alpha: 0.4)),
          ),
          const SizedBox(height: AppDimensions.md),
          Text(
            title,
            style: AppTypography.headingMedium.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          Text(
            subtitle,
            style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  // ─── Minimalist Summary Card ──────────────────────────────────
  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required bool isSmall,
  }) {
    return SizedBox(
      width: isSmall ? 140 : 180,
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
          side: BorderSide(color: AppColors.border.withValues(alpha: 0.4), width: 0.5),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
            horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(
                icon,
                size: isSmall ? AppDimensions.iconSmall : 20,
                color: color.withValues(alpha: 0.6),
              ),
              const SizedBox(width: AppDimensions.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      value,
                      style: AppTypography.headingSmall.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: isSmall ? 16 : 20,
                        color: AppColors.textPrimary,
                        height: 1.1,
                      ),
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                    ),
                    Text(
                      title,
                      style: AppTypography.caption.copyWith(
                        fontSize: isSmall ? 9 : 11,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.3,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ],
                ),
              ),
            ],
          ),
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