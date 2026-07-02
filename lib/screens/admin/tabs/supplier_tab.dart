import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:file_picker/file_picker.dart';

// Theme
import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../theme/app_dimensions.dart';

// Models & Providers
import '../../../models/supplier.dart';
import '../../../providers/supplier_provider.dart';
import '../../../providers/product_provider.dart';

class SuppliersTab extends StatefulWidget {
  const SuppliersTab({super.key});

  @override
  State<SuppliersTab> createState() => _SuppliersTabState();
}

class _SuppliersTabState extends State<SuppliersTab> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<SupplierProvider>(context, listen: false).loadSuppliers();
      Provider.of<ProductProvider>(context, listen: false).loadProducts(includeArchived: false);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ─── Show Add/Edit Form ──────────────────────────────────────────
  void _showForm({Supplier? supplier}) {
    final isEditing = supplier != null;
    final nameController = TextEditingController(text: supplier?.name ?? '');
    final contactController = TextEditingController(text: supplier?.contactPerson ?? '');
    final emailController = TextEditingController(text: supplier?.email ?? '');
    final phoneController = TextEditingController(text: supplier?.phone ?? '');
    final addressController = TextEditingController(text: supplier?.address ?? '');

    // ✅ Replace File with bytes + filename
    Uint8List? selectedImageBytes;
    String? selectedImageName;
    String? pastedImageUrl;
    String? currentAvatarUrl = supplier?.avatarUrl;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          // Determine avatar source for display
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
              borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
            ),
            title: Row(
              children: [
                Icon(
                  isEditing ? PhosphorIcons.pencil : PhosphorIcons.plus,
                  color: AppColors.primary,
                ),
                const SizedBox(width: AppDimensions.sm),
                Text(
                  isEditing ? 'Edit Supplier' : 'Add Supplier',
                  style: AppTypography.headingMedium.copyWith(fontSize: 18),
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
                        icon: const Icon(PhosphorIcons.x, size: 14, color: Colors.red),
                        label: const Text('Remove Avatar', style: TextStyle(color: Colors.red)),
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
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final name = nameController.text.trim();
                  if (name.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Supplier name is required')),
                    );
                    return;
                  }

                  String? finalAvatarUrl = currentAvatarUrl;
                  if (selectedImageBytes != null && selectedImageName != null) {
                    // ✅ Upload using bytes + filename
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
                  );

                  try {
                    final provider = Provider.of<SupplierProvider>(context, listen: false);
                    if (isEditing) {
                      await provider.updateSupplier(supplierData);
                    } else {
                      await provider.addSupplier(supplierData);
                    }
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(PhosphorIcons.folderOpen, color: AppColors.primary),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(context);
                onSelected('file');
              },
            ),
            ListTile(
              leading: const Icon(PhosphorIcons.link, color: AppColors.primary),
              title: const Text('Paste Image URL'),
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
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        title: const Text('Paste Image URL'),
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
                  const SnackBar(content: Text('Please enter a valid URL')),
                );
              }
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        borderSide: BorderSide.none,
      ),
      filled: true,
      fillColor: AppColors.borderLight,
      labelStyle: AppTypography.labelMedium,
    );
  }

  @override
  Widget build(BuildContext context) {
    final supplierProvider = Provider.of<SupplierProvider>(context);
    final productProvider = Provider.of<ProductProvider>(context);
    final suppliers = supplierProvider.suppliers;

    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < 600;
    final isMedium = screenWidth >= 600 && screenWidth < 900;
    final padding = isSmall ? AppDimensions.md : AppDimensions.lg;
    final titleFontSize = isSmall ? 18.0 : (isMedium ? 20.0 : 24.0);
    final summaryCardFontSize = isSmall ? 14.0 : 18.0;

    // Product count per supplier
    final productCountMap = <String, int>{};
    for (final product in productProvider.products) {
      if (product.isArchived) continue;
      final supplierName = product.supplierName;
      if (supplierName != null && supplierName.isNotEmpty) {
        productCountMap[supplierName] = (productCountMap[supplierName] ?? 0) + 1;
      }
    }

    final query = _searchController.text.toLowerCase();
    final filteredSuppliers = suppliers.where((sup) {
      final nameMatch = sup.name.toLowerCase().contains(query);
      final contactMatch = sup.contactPerson?.toLowerCase().contains(query) ?? false;
      final emailMatch = sup.email?.toLowerCase().contains(query) ?? false;
      return nameMatch || contactMatch || emailMatch;
    }).toList();

    final totalSuppliers = suppliers.length;
    final totalProductsWithSupplier = productCountMap.values.fold(0, (sum, count) => sum + count);

    return Padding(
      padding: EdgeInsets.all(padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ─── Header ────────────────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    PhosphorIcons.truck,
                    size: isSmall ? AppDimensions.iconMedium : AppDimensions.iconLarge,
                    color: AppColors.textPrimary.withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Text(
                    'Suppliers',
                    style: AppTypography.headingLarge.copyWith(
                      fontSize: titleFontSize,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  IconButton(
                    icon: Icon(
                      PhosphorIcons.arrowsClockwise,
                      size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                    ),
                    onPressed: () {
                      supplierProvider.loadSuppliers();
                      productProvider.loadProducts(includeArchived: false);
                    },
                    tooltip: 'Refresh',
                  ),
                  if (!isSmall) const SizedBox(width: AppDimensions.sm),
                  ElevatedButton.icon(
                    onPressed: () => _showForm(),
                    icon: Icon(
                      PhosphorIcons.plus,
                      size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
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

          // ─── Summary Cards ─────────────────────────────────────────────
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
                fontSize: summaryCardFontSize,
              ),
              _buildSummaryCard(
                title: 'Products Supplied',
                value: '$totalProductsWithSupplier',
                icon: PhosphorIcons.package,
                color: AppColors.info,
                isSmall: isSmall,
                fontSize: summaryCardFontSize,
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.lg),

          // ─── Search Bar ─────────────────────────────────────────────
          Container(
            decoration: BoxDecoration(
              color: AppColors.borderLight,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
              border: Border.all(color: AppColors.border, width: 1),
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: isSmall ? 'Search...' : 'Search by name, contact person or email...',
                prefixIcon: Icon(
                  PhosphorIcons.magnifyingGlass,
                  color: AppColors.textSecondary,
                  size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(PhosphorIcons.x, size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium),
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
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: AppDimensions.lg),

          // ─── Table ────────────────────────────────────────────────────
          Expanded(
            child: supplierProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredSuppliers.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              PhosphorIcons.truck,
                              size: 80,
                              color: AppColors.textMuted.withValues(alpha: 0.3),
                            ),
                            const SizedBox(height: AppDimensions.md),
                            Text(
                              _searchController.text.isNotEmpty
                                  ? 'No suppliers match your search.'
                                  : 'No suppliers yet.',
                              style: AppTypography.headingSmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: AppDimensions.sm),
                            if (_searchController.text.isEmpty)
                              Text(
                                'Add your first supplier using the "Add Supplier" button.',
                                style: AppTypography.bodyMedium,
                              ),
                          ],
                        ),
                      )
                    : Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.border, width: 1),
                          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
                          color: AppColors.surface,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.cardShadow.withValues(alpha: 0.04),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
                          child: _buildSupplierTable(
                            filteredSuppliers,
                            productCountMap,
                            isSmall,
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required bool isSmall,
    required double fontSize,
  }) {
    return SizedBox(
      width: isSmall ? 160 : 200,
      child: Card(
        elevation: AppDimensions.elevationLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppDimensions.sm,
            horizontal: AppDimensions.sm,
          ),
          child: Row(
            children: [
              Icon(icon, size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium, color: color),
              const SizedBox(width: AppDimensions.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.labelMedium.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: isSmall ? 10 : 12,
                    ),
                  ),
                  Text(
                    value,
                    style: AppTypography.headingSmall.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color,
                      fontSize: fontSize,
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

  Widget _buildSupplierTable(
    List<Supplier> suppliers,
    Map<String, int> productCountMap,
    bool isSmall,
  ) {
    final fontSize = isSmall ? 11.0 : 13.0;
    final headerFontSize = isSmall ? 11.0 : 13.0;
    final double minTableWidth = 1000.0; // wider to fit avatar

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          scrollDirection: Axis.vertical,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: minTableWidth,
              child: Table(
                columnWidths: {
                  0: const FlexColumnWidth(0.6), // Avatar
                  1: const FlexColumnWidth(1.5), // Name
                  2: const FlexColumnWidth(1.2), // Contact
                  3: const FlexColumnWidth(1.5), // Email
                  4: const FlexColumnWidth(1.0), // Phone
                  5: const FlexColumnWidth(1.5), // Address
                  6: const FlexColumnWidth(0.8), // Products
                  7: const FlexColumnWidth(1.0), // Created
                  8: const FlexColumnWidth(1.0), // Actions
                },
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                border: TableBorder(
                  horizontalInside: BorderSide(
                    color: AppColors.border.withValues(alpha: 0.4),
                    width: 1,
                  ),
                ),
                children: [
                  // Header
                  TableRow(
                    decoration: const BoxDecoration(color: Color(0xFFF1F5F9)),
                    children: [
                      _headerCell('', alignment: Alignment.center, fontSize: headerFontSize),
                      _headerCell('Name', alignment: Alignment.centerLeft, fontSize: headerFontSize),
                      _headerCell('Contact', alignment: Alignment.centerLeft, fontSize: headerFontSize),
                      _headerCell('Email', alignment: Alignment.centerLeft, fontSize: headerFontSize),
                      _headerCell('Phone', alignment: Alignment.centerLeft, fontSize: headerFontSize),
                      _headerCell('Address', alignment: Alignment.centerLeft, fontSize: headerFontSize),
                      _headerCell('Products', alignment: Alignment.center, fontSize: headerFontSize),
                      _headerCell('Created', alignment: Alignment.centerLeft, fontSize: headerFontSize),
                      _headerCell('Actions', alignment: Alignment.center, fontSize: headerFontSize),
                    ],
                  ),
                  // Data rows
                  ...suppliers.asMap().entries.map((entry) {
                    final index = entry.key;
                    final sup = entry.value;
                    final isEven = index % 2 == 0;
                    final productCount = productCountMap[sup.name] ?? 0;

                    return TableRow(
                      decoration: BoxDecoration(
                        color: isEven ? AppColors.surface : const Color(0xFFF8FAFC),
                      ),
                      children: [
                        // Avatar
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
                            vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
                          ),
                          child: CircleAvatar(
                            radius: 16,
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
                                    ),
                                  )
                                : null,
                          ),
                        ),
                        // Name
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
                            vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
                          ),
                          child: Text(
                            sup.name,
                            style: AppTypography.bodyMedium.copyWith(
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                              fontSize: fontSize,
                            ),
                          ),
                        ),
                        // Contact
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
                            vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
                          ),
                          child: Text(
                            sup.contactPerson ?? '—',
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: fontSize,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Email
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
                            vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
                          ),
                          child: Text(
                            sup.email ?? '—',
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: fontSize,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Phone
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
                            vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
                          ),
                          child: Text(
                            sup.phone ?? '—',
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: fontSize,
                            ),
                          ),
                        ),
                        // Address
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
                            vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
                          ),
                          child: Text(
                            sup.address ?? '—',
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: fontSize,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Products count
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
                            vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
                          ),
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: productCount > 0
                                    ? AppColors.info.withValues(alpha: 0.1)
                                    : AppColors.border.withValues(alpha: 0.3),
                                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                              ),
                              child: Text(
                                productCount > 0 ? '$productCount' : '0',
                                style: AppTypography.labelSmall.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: productCount > 0 ? AppColors.info : AppColors.textMuted,
                                  fontSize: isSmall ? 9 : 11,
                                ),
                              ),
                            ),
                          ),
                        ),
                        // Created
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
                            vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
                          ),
                          child: Text(
                            DateFormat('dd MMM yyyy').format(sup.createdAt),
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: fontSize,
                            ),
                          ),
                        ),
                        // Actions
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppDimensions.xs,
                            vertical: 2,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton(
                                icon: Icon(
                                  PhosphorIcons.pencil,
                                  size: isSmall ? 14 : AppDimensions.iconSmall,
                                  color: AppColors.primary,
                                ),
                                onPressed: () => _showForm(supplier: sup),
                                splashRadius: 18,
                                tooltip: 'Edit',
                                padding: EdgeInsets.zero,
                                constraints: BoxConstraints(
                                  minWidth: isSmall ? 24 : 32,
                                  minHeight: isSmall ? 24 : 32,
                                ),
                              ),
                              IconButton(
                                icon: Icon(
                                  PhosphorIcons.trash,
                                  size: isSmall ? 14 : AppDimensions.iconSmall,
                                  color: AppColors.error,
                                ),
                                onPressed: () async {
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (_) => AlertDialog(
                                      title: const Text('Delete Supplier'),
                                      content: Text(
                                        'Delete "${sup.name}"? This will not delete products.',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(context, false),
                                          child: const Text('Cancel'),
                                        ),
                                        TextButton(
                                          onPressed: () => Navigator.pop(context, true),
                                          style: TextButton.styleFrom(
                                            foregroundColor: AppColors.error,
                                          ),
                                          child: const Text('Delete'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirm == true) {
                                    await Provider.of<SupplierProvider>(
                                      context,
                                      listen: false,
                                    ).deleteSupplier(sup.id);
                                  }
                                },
                                splashRadius: 18,
                                tooltip: 'Delete',
                                padding: EdgeInsets.zero,
                                constraints: BoxConstraints(
                                  minWidth: isSmall ? 24 : 32,
                                  minHeight: isSmall ? 24 : 32,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _headerCell(
    String text, {
    Alignment alignment = Alignment.centerLeft,
    double fontSize = 13,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.md,
        vertical: AppDimensions.md,
      ),
      child: Align(
        alignment: alignment,
        child: Text(
          text,
          style: AppTypography.labelLarge.copyWith(
            fontWeight: FontWeight.w600,
            color: const Color(0xFF475569),
            fontSize: fontSize,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}