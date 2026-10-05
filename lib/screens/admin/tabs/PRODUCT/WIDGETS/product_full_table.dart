// lib/screens/admin/tabs/PRODUCT/WIDGETS/product_full_table.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/models/product.dart';
import 'package:retail_pos/providers/category_provider.dart';
import 'package:retail_pos/providers/product_provider.dart';
import 'package:retail_pos/providers/supplier_provider.dart';
import 'package:retail_pos/screens/admin/tabs/PRODUCT/WIDGETS/product_detail_dialog.dart';
import 'package:retail_pos/screens/admin/tabs/PRODUCT/WIDGETS/product_form_dialog.dart';
import 'package:retail_pos/screens/admin/tabs/PRODUCT/WIDGETS/product_filter_dialog.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class ProductFullTable extends StatefulWidget {
  final List<Product> products;

  const ProductFullTable({super.key, required this.products});

  @override
  State<ProductFullTable> createState() => _ProductFullTableState();
}

class _ProductFullTableState extends State<ProductFullTable> {
  final ScrollController _horizontalScroll = ScrollController();
  final ScrollController _verticalScroll = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  bool _showArchived = false;
  String _searchField = 'name';

  String _sortField = 'name';
  bool _sortAscending = true;

  @override
  void dispose() {
    _horizontalScroll.dispose();
    _verticalScroll.dispose();
    _searchController.dispose();
    super.dispose();
  }

  String _toTitleCase(String text) {
    if (text.isEmpty) return text;
    return text.split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  bool _isCategoryArchived(String categoryName, CategoryProvider categoryProvider) {
    try {
      final cat = categoryProvider.categories.firstWhere((c) => c.name == categoryName);
      return cat.isArchived;
    } catch (_) {
      return false;
    }
  }

  bool _isSupplierArchived(String supplierName, SupplierProvider supplierProvider) {
    try {
      final sup = supplierProvider.suppliers.firstWhere((s) => s.name == supplierName);
      return sup.isArchived;
    } catch (_) {
      return false;
    }
  }

  List<Product> _sortProducts(List<Product> products) {
    final sorted = List<Product>.from(products);
    final ascending = _sortAscending;
    switch (_sortField) {
      case 'name':
        sorted.sort((a, b) => ascending ? a.name.compareTo(b.name) : b.name.compareTo(a.name));
        break;
      case 'price':
        sorted.sort((a, b) => ascending ? a.price.compareTo(b.price) : b.price.compareTo(a.price));
        break;
      case 'stock':
        sorted.sort((a, b) => ascending ? a.totalStock.compareTo(b.totalStock) : b.totalStock.compareTo(a.totalStock));
        break;
      default:
        break;
    }
    return sorted;
  }

  List<Product> get _filteredProducts {
    return widget.products.where((p) {
      if (_showArchived) {
        if (!p.isArchived) return false;
      } else {
        if (p.isArchived) return false;
      }
      final query = _searchController.text.trim().toLowerCase();
      if (query.isNotEmpty) {
        if (_searchField == 'name') {
          if (!p.name.toLowerCase().contains(query)) return false;
        } else if (_searchField == 'category') {
          if (!(p.category?.toLowerCase().contains(query) ?? false)) return false;
        } else if (_searchField == 'barcode') {
          if (!(p.barcode?.toLowerCase().contains(query) ?? false)) return false;
        }
      }
      return true;
    }).toList();
  }

  // ─── Dialog Helpers ──────────────────────────────────────────────
  void _showProductForm(BuildContext context, Product? product) {
    showDialog(
      context: context,
      builder: (_) => ProductFormDialog(
        product: product,
        onSave: () {
          Provider.of<ProductProvider>(context, listen: false)
              .loadProducts(includeArchived: true);
        },
      ),
    );
  }

  void _confirmArchive(BuildContext context, String id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(PhosphorIcons.archive, color: AppColors.warning, size: 22),
            ),
            const SizedBox(width: AppDimensions.sm),
            Text('Archive Product', style: AppTypography.headingMedium.copyWith(fontSize: 18)),
          ],
        ),
        content: Text(
          'This product will be archived and hidden from the cashier dashboard.\nYou can unarchive it later.',
          style: AppTypography.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final provider = Provider.of<ProductProvider>(context, listen: false);
              try {
                await provider.archiveProduct(id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Product archived successfully'), backgroundColor: AppColors.success),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Archive failed: $e'), backgroundColor: AppColors.error),
                  );
                }
              }
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
  }

  void _confirmUnarchive(BuildContext context, String id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(PhosphorIcons.archive, color: AppColors.success, size: 22),
            ),
            const SizedBox(width: AppDimensions.sm),
            Text('Unarchive Product', style: AppTypography.headingMedium.copyWith(fontSize: 18)),
          ],
        ),
        content: Text(
          'This product will be restored and visible in the cashier dashboard.',
          style: AppTypography.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final provider = Provider.of<ProductProvider>(context, listen: false);
              try {
                await provider.unarchiveProduct(id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Product unarchived successfully'), backgroundColor: AppColors.success),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Unarchive failed: $e'), backgroundColor: AppColors.error),
                  );
                }
              }
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.success),
            child: const Text('Unarchive'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, String id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(PhosphorIcons.trash, color: AppColors.error, size: 22),
            ),
            const SizedBox(width: AppDimensions.sm),
            Text('Delete Product', style: AppTypography.headingMedium.copyWith(fontSize: 18)),
          ],
        ),
        content: Text(
          'This action cannot be undone. Are you sure you want to permanently delete this product?',
          style: AppTypography.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final provider = Provider.of<ProductProvider>(context, listen: false);
              try {
                await provider.deleteProduct(id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Product deleted'), backgroundColor: AppColors.success),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
                  );
                }
              }
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categoryProvider = Provider.of<CategoryProvider>(context);
    final supplierProvider = Provider.of<SupplierProvider>(context);
    final filtered = _filteredProducts;
    final sorted = _sortProducts(filtered);

    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < 600;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(isSmall),
      body: Column(
        children: [
          // ─── Search & Filter Bar ──────────────────────────────────
          _buildSearchAndFilterBar(isSmall),
          // ─── Table ────────────────────────────────────────────────
          Expanded(
            child: sorted.isEmpty
                ? _buildEmptyState()
                : Container(
                    margin: const EdgeInsets.all(AppDimensions.sm),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
                      border: Border.all(
                        color: AppColors.border.withValues(alpha: 0.4),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.shadow.withValues(alpha: 0.12),
                          blurRadius: 20,
                          spreadRadius: 2,
                          offset: const Offset(0, 6),
                        ),
                        BoxShadow(
                          color: Colors.white.withValues(alpha: 0.6),
                          blurRadius: 6,
                          spreadRadius: -1,
                          offset: const Offset(0, -1),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
                      child: _buildTable(sorted, categoryProvider, supplierProvider, isSmall),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  // ─── App Bar ────────────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar(bool isSmall) {
    return AppBar(
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: const BoxDecoration(
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              PhosphorIcons.table,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: AppDimensions.sm),
          Text(
            'All Products',
            style: AppTypography.headingSmall.copyWith(
              fontSize: isSmall ? 16 : 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: AppDimensions.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
            ),
            child: Text(
              '${_filteredProducts.length}',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
      backgroundColor: AppColors.surface,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(PhosphorIcons.arrowLeft, color: AppColors.textSecondary),
        onPressed: () => Navigator.pop(context),
        tooltip: 'Back',
      ),
      actions: [
        IconButton(
          icon: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.borderLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              PhosphorIcons.x,
              color: AppColors.textSecondary,
              size: 18,
            ),
          ),
          onPressed: () => Navigator.pop(context),
          tooltip: 'Close',
        ),
      ],
    );
  }

  // ─── Search & Filter Bar ──────────────────────────────────────────
  Widget _buildSearchAndFilterBar(bool isSmall) {
    return Container(
      padding: EdgeInsets.all(isSmall ? AppDimensions.sm : AppDimensions.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.border.withValues(alpha: 0.3)),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                    border: Border.all(
                      color: AppColors.border.withValues(alpha: 0.3),
                      width: 0.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: _searchField == 'name'
                                ? 'Search by name...'
                                : _searchField == 'category'
                                    ? 'Search by category...'
                                    : 'Search by barcode...',
                            prefixIcon: const Icon(
                              PhosphorIcons.magnifyingGlass,
                              color: AppColors.textMuted,
                              size: AppDimensions.iconMedium,
                            ),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(PhosphorIcons.x, size: AppDimensions.iconSmall),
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
                          style: AppTypography.bodyMedium.copyWith(
                            fontSize: isSmall ? 13 : 14,
                            color: AppColors.textPrimary,
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          PhosphorIcons.funnel,
                          size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                        ),
                        color: _searchField != 'name' ? AppColors.primary : AppColors.textSecondary,
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (_) => ProductFilterDialog(
                              currentSearchField: _searchField,
                              onApply: (field) => setState(() => _searchField = field),
                            ),
                          );
                        },
                        tooltip: 'Search filter',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Row(
                children: [
                  if (!isSmall)
                    Text(
                      _showArchived ? 'Showing Archived' : 'Show Archived',
                      style: AppTypography.labelMedium.copyWith(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  Switch(
                    value: _showArchived,
                    onChanged: (value) => setState(() => _showArchived = value),
                    activeThumbColor: AppColors.primary,
                    activeTrackColor: AppColors.primary.withValues(alpha: 0.3),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.xs),
          Row(
            children: [
              Text(
                'Sort by:',
                style: AppTypography.labelMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                  fontSize: isSmall ? 11 : 13,
                ),
              ),
              const SizedBox(width: AppDimensions.xs),
              DropdownButton<String>(
                value: _sortField,
                items: const [
                  DropdownMenuItem(value: 'name', child: Text('Name')),
                  DropdownMenuItem(value: 'price', child: Text('Price')),
                  DropdownMenuItem(value: 'stock', child: Text('Stock')),
                ],
                onChanged: (value) => setState(() => _sortField = value!),
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textPrimary,
                  fontSize: isSmall ? 12 : 14,
                ),
                underline: Container(),
                padding: const EdgeInsets.symmetric(horizontal: AppDimensions.xs),
                dropdownColor: AppColors.surface,
                elevation: AppDimensions.elevationLow.toInt(),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
              ),
              const SizedBox(width: AppDimensions.xs),
              IconButton(
                icon: Icon(
                  _sortAscending ? PhosphorIcons.arrowUp : PhosphorIcons.arrowDown,
                  size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                ),
                color: AppColors.textSecondary,
                onPressed: () => setState(() => _sortAscending = !_sortAscending),
                tooltip: _sortAscending ? 'Ascending' : 'Descending',
                splashRadius: 20,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
              const Spacer(),
              if (isSmall)
                Text(
                  _showArchived ? 'Archived' : 'Hide Archived',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── Empty State ───────────────────────────────────────────────────
  Widget _buildEmptyState() {
    final isArchivedView = _showArchived;
    final hasSearch = _searchController.text.isNotEmpty;
    String title;
    String subtitle;
    IconData icon;
    if (isArchivedView) {
      title = 'No Archived Products';
      subtitle = 'Archived products will appear here.';
      icon = PhosphorIcons.archive;
    } else if (hasSearch) {
      title = 'No Results Found';
      subtitle = 'Try adjusting your search or filters.';
      icon = PhosphorIcons.magnifyingGlass;
    } else {
      title = 'No Products Available';
      subtitle = 'Add products using the "Add Product" button.';
      icon = PhosphorIcons.package;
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

  // ─── Table Widget ─────────────────────────────────────────────────
  Widget _buildTable(
    List<Product> products,
    CategoryProvider categoryProvider,
    SupplierProvider supplierProvider,
    bool isSmall,
  ) {
    // Define fixed column widths (sum = 1400)
    const double imageCol = 70;
    const double nameCol = 220;
    const double barcodeCol = 140;
    const double priceCol = 90;
    const double stockCol = 80;
    const double unitCol = 70;
    const double categoryCol = 160;
    const double supplierCol = 160;
    const double statusCol = 90;
    const double reorderCol = 90;
    const double actionsCol = 200;
    const double totalWidth = imageCol + nameCol + barcodeCol + priceCol + stockCol +
        unitCol + categoryCol + supplierCol + statusCol + reorderCol + actionsCol;

    return Scrollbar(
      controller: _verticalScroll,
      thumbVisibility: true,
      trackVisibility: true,
      child: SingleChildScrollView(
        controller: _verticalScroll,
        scrollDirection: Axis.vertical,
        child: Scrollbar(
          controller: _horizontalScroll,
          thumbVisibility: true,
          trackVisibility: true,
          child: SingleChildScrollView(
            controller: _horizontalScroll,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: totalWidth,
              child: Table(
                columnWidths: {
                  0: FixedColumnWidth(imageCol),
                  1: FixedColumnWidth(nameCol),
                  2: FixedColumnWidth(barcodeCol),
                  3: FixedColumnWidth(priceCol),
                  4: FixedColumnWidth(stockCol),
                  5: FixedColumnWidth(unitCol),
                  6: FixedColumnWidth(categoryCol),
                  7: FixedColumnWidth(supplierCol),
                  8: FixedColumnWidth(statusCol),
                  9: FixedColumnWidth(reorderCol),
                  10: FixedColumnWidth(actionsCol),
                },
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                border: TableBorder(
                  horizontalInside: BorderSide(
                    color: AppColors.border.withValues(alpha: 0.3),
                    width: 0.5,
                  ),
                ),
                children: [
                  // Header
                  TableRow(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.surfaceVariant,
                          AppColors.surfaceVariant.withValues(alpha: 0.8),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: const Border(
                        bottom: BorderSide(color: AppColors.border, width: 1.2),
                      ),
                    ),
                    children: [
                      _buildHeaderCell('Image', alignment: Alignment.center, isSmall: isSmall),
                      _buildHeaderCell('Product', alignment: Alignment.centerLeft, isSmall: isSmall),
                      _buildHeaderCell('Barcode', alignment: Alignment.centerLeft, isSmall: isSmall),
                      _buildHeaderCell('Price', alignment: Alignment.centerRight, isSmall: isSmall),
                      _buildHeaderCell('Stock', alignment: Alignment.centerRight, isSmall: isSmall),
                      _buildHeaderCell('Unit', alignment: Alignment.center, isSmall: isSmall),
                      _buildHeaderCell('Category', alignment: Alignment.center, isSmall: isSmall),
                      _buildHeaderCell('Supplier', alignment: Alignment.centerLeft, isSmall: isSmall),
                      _buildHeaderCell('Status', alignment: Alignment.center, isSmall: isSmall),
                      _buildHeaderCell('Reorder', alignment: Alignment.centerRight, isSmall: isSmall),
                      _buildHeaderCell('Actions', alignment: Alignment.center, isSmall: isSmall),
                    ],
                  ),
                  // Data rows
                  ...products.asMap().entries.map((entry) {
                    final index = entry.key;
                    final product = entry.value;
                    final isEven = index % 2 == 0;
                    final isArchived = product.isArchived;
                    final totalStock = product.totalStock;
                    final lowStock = product.isLowStock;
                    final hasVariants = product.hasVariants && product.variants.isNotEmpty;

                    final bool categoryArchived = product.category != null && product.category!.isNotEmpty
                        ? _isCategoryArchived(product.category!, categoryProvider)
                        : false;
                    final bool supplierArchived = product.supplierName != null && product.supplierName!.isNotEmpty
                        ? _isSupplierArchived(product.supplierName!, supplierProvider)
                        : false;

                    String statusLabel = 'Active';
                    Color statusColor = AppColors.success;
                    if (isArchived) {
                      statusLabel = 'Archived';
                      statusColor = AppColors.textMuted;
                    } else if (lowStock) {
                      statusLabel = 'Low Stock';
                      statusColor = AppColors.warning;
                    } else if (totalStock <= 0) {
                      statusLabel = 'Out of Stock';
                      statusColor = AppColors.error;
                    }

                    return TableRow(
                      decoration: BoxDecoration(
                        color: isEven ? AppColors.surface : AppColors.surfaceVariant.withValues(alpha: 0.5),
                      ),
                      children: [
                        // Image
                        _buildImageCell(product.imageUrl, isSmall),
                        // Name
                        _buildNameCell(
                          product.name,
                          isArchived: isArchived,
                          lowStock: lowStock,
                          hasVariants: hasVariants,
                          variantCount: product.variants.length,
                          isSmall: isSmall,
                        ),
                        // Barcode
                        _buildTextCell(product.barcode ?? '—', isArchived: isArchived, isSmall: isSmall),
                        // Price
                        _buildPriceCell(product.price, isArchived: isArchived, isSmall: isSmall),
                        // Stock
                        _buildStockCell(totalStock, isArchived: isArchived, lowStock: lowStock, isSmall: isSmall),
                        // Unit
                        _buildUnitCell(product.unitType, isArchived: isArchived, isSmall: isSmall),
                        // Category
                        _buildCategoryCell(
                          product.category,
                          isArchived: isArchived,
                          categoryArchived: categoryArchived,
                          isSmall: isSmall,
                        ),
                        // Supplier
                        _buildSupplierCell(
                          product.supplierName,
                          isArchived: isArchived,
                          supplierArchived: supplierArchived,
                          isSmall: isSmall,
                        ),
                        // Status
                        _buildStatusCell(statusLabel, statusColor, isSmall),
                        // Reorder
                        _buildTextCell(
                          product.reorderLevel.toString(),
                          isArchived: isArchived,
                          align: Alignment.centerRight,
                          isSmall: isSmall,
                        ),
                        // Actions
                        _buildActionsCell(
                          context,
                          product,
                          isArchived,
                          isSmall,
                          onEdit: () => _showProductForm(context, product),
                          onArchive: () => _confirmArchive(context, product.id),
                          onUnarchive: () => _confirmUnarchive(context, product.id),
                          onDelete: () => _confirmDelete(context, product.id),
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─── Cell Builders ─────────────────────────────────────────────────
  Widget _buildHeaderCell(String text, {Alignment alignment = Alignment.centerLeft, required bool isSmall}) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? AppDimensions.xs : AppDimensions.md,
        vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
      ),
      child: Align(
        alignment: alignment,
        child: Text(
          text,
          style: AppTypography.labelLarge.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
            fontSize: isSmall ? 10 : 12,
            letterSpacing: 0.3,
          ),
          maxLines: 1,
          overflow: TextOverflow.visible,
          softWrap: false,
        ),
      ),
    );
  }

  Widget _buildImageCell(String? imageUrl, bool isSmall) {
    return Padding(
      padding: const EdgeInsets.all(AppDimensions.xs),
      child: SizedBox(
        width: isSmall ? 36 : 44,
        height: isSmall ? 36 : 44,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
          child: imageUrl != null && imageUrl.isNotEmpty
              ? Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _buildPlaceholder(isSmall),
                )
              : _buildPlaceholder(isSmall),
        ),
      ),
    );
  }

  Widget _buildPlaceholder(bool isSmall) {
    return Container(
      color: AppColors.borderLight,
      child: Icon(
        PhosphorIcons.image,
        color: AppColors.textMuted,
        size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
      ),
    );
  }

  Widget _buildNameCell(
    String name, {
    required bool isArchived,
    required bool lowStock,
    required bool hasVariants,
    required int variantCount,
    required bool isSmall,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
        vertical: AppDimensions.xs,
      ),
      child: Row(
        children: [
          if (isArchived)
            _buildStatusChip('Archived', AppColors.textMuted, isSmall),
          if (isArchived) const SizedBox(width: AppDimensions.xs),
          if (!isArchived && lowStock)
            Container(
              width: isSmall ? 5 : 6,
              height: isSmall ? 5 : 6,
              margin: const EdgeInsets.only(right: AppDimensions.xs),
              decoration: const BoxDecoration(
                color: AppColors.warning,
                shape: BoxShape.circle,
              ),
            ),
          Expanded(
            child: Text(
              name,
              style: AppTypography.bodySmall.copyWith(
                fontSize: isSmall ? 12 : 13,
                fontWeight: isArchived ? FontWeight.w400 : FontWeight.w600,
                color: isArchived ? AppColors.textMuted : AppColors.textPrimary,
                decoration: isArchived ? TextDecoration.lineThrough : null,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (hasVariants)
            Container(
              margin: const EdgeInsets.only(left: AppDimensions.xs),
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
              decoration: BoxDecoration(
                color: AppColors.info.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
              ),
              child: Text(
                '$variantCount var.',
                style: AppTypography.labelSmall.copyWith(
                  fontSize: isSmall ? 8 : 9,
                  color: AppColors.info,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTextCell(
    String text, {
    bool isArchived = false,
    Alignment align = Alignment.centerLeft,
    required bool isSmall,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
        vertical: AppDimensions.xs,
      ),
      child: Align(
        alignment: align,
        child: Text(
          text,
          style: AppTypography.bodySmall.copyWith(
            fontSize: isSmall ? 11 : 12,
            color: isArchived ? AppColors.textMuted : AppColors.textSecondary,
            decoration: isArchived ? TextDecoration.lineThrough : null,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  Widget _buildPriceCell(double price, {bool isArchived = false, required bool isSmall}) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
        vertical: AppDimensions.xs,
      ),
      child: Align(
        alignment: Alignment.centerRight,
        child: Text(
          '₱${price.toStringAsFixed(2)}',
          style: AppTypography.bodySmall.copyWith(
            fontSize: isSmall ? 12 : 13,
            fontWeight: isArchived ? FontWeight.w400 : FontWeight.w600,
            color: isArchived ? AppColors.textMuted : AppColors.textPrimary,
            decoration: isArchived ? TextDecoration.lineThrough : null,
          ),
        ),
      ),
    );
  }

  Widget _buildStockCell(int stock, {bool isArchived = false, bool lowStock = false, required bool isSmall}) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
        vertical: AppDimensions.xs,
      ),
      child: Align(
        alignment: Alignment.centerRight,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            color: isArchived
                ? AppColors.borderLight
                : lowStock
                    ? AppColors.warning.withValues(alpha: 0.15)
                    : Colors.transparent,
            borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
          ),
          child: Text(
            stock.toString(),
            style: AppTypography.bodySmall.copyWith(
              fontSize: isSmall ? 12 : 13,
              fontWeight: isArchived
                  ? FontWeight.normal
                  : lowStock
                      ? FontWeight.w700
                      : FontWeight.normal,
              color: isArchived
                  ? AppColors.textMuted
                  : lowStock
                      ? AppColors.warning
                      : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUnitCell(String unit, {bool isArchived = false, required bool isSmall}) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
        vertical: AppDimensions.xs,
      ),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            color: isArchived ? AppColors.borderLight : AppColors.border.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
          ),
          child: Text(
            unit.toUpperCase(),
            style: AppTypography.labelSmall.copyWith(
              fontSize: isSmall ? 9 : 10,
              fontWeight: FontWeight.w600,
              color: isArchived ? AppColors.textMuted : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryCell(
    String? category, {
    bool isArchived = false,
    bool categoryArchived = false,
    required bool isSmall,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
        vertical: AppDimensions.xs,
      ),
      child: Center(
        child: category != null && category.isNotEmpty
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: categoryArchived ? AppColors.borderLight : AppColors.info.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                ),
                child: Text(
                  categoryArchived ? '${_toTitleCase(category)} (Archived)' : _toTitleCase(category),
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: isSmall ? 10 : 11,
                    fontWeight: FontWeight.w500,
                    color: categoryArchived ? AppColors.textMuted : AppColors.info,
                    decoration: categoryArchived ? TextDecoration.lineThrough : null,
                  ),
                ),
              )
            : Text(
                '—',
                style: AppTypography.bodySmall.copyWith(
                  fontSize: isSmall ? 11 : 12,
                  color: isArchived ? AppColors.textMuted : AppColors.textSecondary,
                ),
              ),
      ),
    );
  }

  Widget _buildSupplierCell(
    String? supplier, {
    bool isArchived = false,
    bool supplierArchived = false,
    required bool isSmall,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
        vertical: AppDimensions.xs,
      ),
      child: Text(
        supplierArchived ? '${supplier ?? '—'} (Archived)' : supplier ?? '—',
        style: AppTypography.bodySmall.copyWith(
          fontSize: isSmall ? 11 : 12,
          color: supplierArchived
              ? AppColors.textMuted
              : isArchived
                  ? AppColors.textMuted
                  : AppColors.textSecondary,
          decoration: supplierArchived ? TextDecoration.lineThrough : null,
        ),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildStatusCell(String label, Color color, bool isSmall) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
        vertical: AppDimensions.xs,
      ),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
            border: Border.all(color: color.withValues(alpha: 0.3), width: 0.5),
          ),
          child: Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              fontWeight: FontWeight.w700,
              color: color,
              fontSize: isSmall ? 9 : 10,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip(String label, Color color, bool isSmall) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
      ),
      child: Text(
        label,
        style: AppTypography.labelSmall.copyWith(
          fontSize: isSmall ? 8 : 9,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _buildActionsCell(
    BuildContext context,
    Product product,
    bool isArchived,
    bool isSmall, {
    required VoidCallback onEdit,
    required VoidCallback onArchive,
    required VoidCallback onUnarchive,
    required VoidCallback onDelete,
  }) {
    final iconSize = isSmall ? 14.0 : 16.0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.xs, vertical: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _actionButton(
            icon: PhosphorIcons.eye,
            color: AppColors.info,
            onPressed: () => showDialog(
              context: context,
              builder: (_) => ProductDetailDialog(
                product: product,
                onEdit: onEdit,
              ),
            ),
            tooltip: 'View Details',
            iconSize: iconSize,
          ),
          _actionButton(
            icon: PhosphorIcons.pencil,
            color: AppColors.primary,
            onPressed: onEdit,
            tooltip: 'Edit',
            iconSize: iconSize,
          ),
          if (!isArchived)
            _actionButton(
              icon: PhosphorIcons.archive,
              color: AppColors.textSecondary,
              onPressed: onArchive,
              tooltip: 'Archive',
              iconSize: iconSize,
            )
          else
            _actionButton(
              icon: PhosphorIcons.archive,
              color: AppColors.success,
              onPressed: onUnarchive,
              tooltip: 'Unarchive',
              iconSize: iconSize,
            ),
          if (!isArchived)
            _actionButton(
              icon: PhosphorIcons.trash,
              color: AppColors.error,
              onPressed: onDelete,
              tooltip: 'Delete Permanently',
              iconSize: iconSize,
            ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
    required String tooltip,
    required double iconSize,
  }) {
    return IconButton(
      icon: Icon(icon, size: iconSize),
      color: color,
      onPressed: onPressed,
      splashRadius: 18,
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      constraints: BoxConstraints(
        minWidth: isSmall ? 24 : 28,
        minHeight: isSmall ? 24 : 28,
      ),
    );
  }

  bool get isSmall => MediaQuery.of(context).size.width < 600;
}