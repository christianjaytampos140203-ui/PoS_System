import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../theme/app_dimensions.dart';
import '../../../providers/product_provider.dart';
import '../../../models/product.dart';
import 'product_detail_dialog.dart';
import 'product_form_dialog.dart';
import 'product_filter_dialog.dart';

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
  String _searchField = 'name'; // 'name', 'category', 'barcode'

  // ─── Sorting state ──────────────────────────────────────────────
  String _sortField = 'name'; // 'name', 'price', 'stock'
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

  // ─── Sorting logic ──────────────────────────────────────────────
  List<Product> _sortProducts(List<Product> products) {
    final sorted = List<Product>.from(products);
    final ascending = _sortAscending;

    switch (_sortField) {
      case 'name':
        sorted.sort((a, b) => ascending
            ? a.name.compareTo(b.name)
            : b.name.compareTo(a.name));
        break;
      case 'price':
        // Sort by product's own price
        sorted.sort((a, b) => ascending
            ? a.price.compareTo(b.price)
            : b.price.compareTo(a.price));
        break;
      case 'stock':
        // Sort by combined total stock (product + variants)
        sorted.sort((a, b) => ascending
            ? a.totalStock.compareTo(b.totalStock)
            : b.totalStock.compareTo(a.totalStock));
        break;
      default:
        break;
    }
    return sorted;
  }

  // ─── Filter products ──────────────────────────────────────────
  List<Product> get _filteredProducts {
    return widget.products.where((p) {
      // Archived filter
      if (_showArchived) {
        if (!p.isArchived) return false;
      } else {
        if (p.isArchived) return false;
      }

      // Search filter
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

  // ─── Actions ──────────────────────────────────────────────────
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
        title: const Text('Archive Product'),
        content: const Text('This product will be archived and hidden from the cashier dashboard.\nYou can unarchive it later.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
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
                    const SnackBar(content: Text('Product archived successfully')),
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
            style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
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
        title: const Text('Unarchive Product'),
        content: const Text('This product will be restored and visible in the cashier dashboard.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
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
                    const SnackBar(content: Text('Product unarchived successfully')),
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
        title: const Text('Delete Product Permanently'),
        content: const Text('This action cannot be undone. Are you sure?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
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
                    const SnackBar(content: Text('Product deleted')),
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
    // Apply filtering and sorting
    final filtered = _filteredProducts;
    final sorted = _sortProducts(filtered);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('All Products', style: AppTypography.headingSmall),
        backgroundColor: AppColors.surface,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(PhosphorIcons.x, color: AppColors.textSecondary),
            onPressed: () => Navigator.pop(context),
            tooltip: 'Close',
          ),
        ],
      ),
      body: Column(
        children: [
          // ─── Search & Filter Bar ──────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.md,
              vertical: AppDimensions.sm,
            ),
            color: AppColors.surface,
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                          border: Border.all(color: AppColors.border, width: 1),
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
                                          icon: const Icon(PhosphorIcons.x, size: AppDimensions.iconMedium),
                                          onPressed: () {
                                            _searchController.clear();
                                            setState(() {});
                                          },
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
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(PhosphorIcons.funnel, size: AppDimensions.iconMedium),
                              color: AppColors.textSecondary,
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (_) => ProductFilterDialog(
                                    currentSearchField: _searchField,
                                    onApply: (field) {
                                      setState(() {
                                        _searchField = field;
                                      });
                                    },
                                  ),
                                );
                              },
                              tooltip: 'Search filter',
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.md),
                    Row(
                      children: [
                        Text(
                          _showArchived ? 'Showing Archived' : 'Show Archived',
                          style: AppTypography.labelMedium,
                        ),
                        Switch(
                          value: _showArchived,
                          onChanged: (value) => setState(() => _showArchived = value),
                          activeThumbColor: AppColors.primary,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.sm),
                Row(
                  children: [
                    Text(
                      'Sort by:',
                      style: AppTypography.labelMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    DropdownButton<String>(
                      value: _sortField,
                      items: const [
                        DropdownMenuItem(value: 'name', child: Text('Name')),
                        DropdownMenuItem(value: 'price', child: Text('Price')),
                        DropdownMenuItem(value: 'stock', child: Text('Stock')),
                      ],
                      onChanged: (value) => setState(() => _sortField = value!),
                      style: AppTypography.bodyMedium.copyWith(color: AppColors.textPrimary),
                      underline: Container(),
                      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm),
                      dropdownColor: AppColors.surface,
                      elevation: AppDimensions.elevationLow.toInt(),
                      borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    IconButton(
                      icon: Icon(
                        _sortAscending ? PhosphorIcons.arrowUp : PhosphorIcons.arrowDown,
                        size: AppDimensions.iconSmall,
                      ),
                      color: AppColors.textSecondary,
                      onPressed: () => setState(() => _sortAscending = !_sortAscending),
                      tooltip: _sortAscending ? 'Ascending' : 'Descending',
                    ),
                  ],
                ),
              ],
            ),
          ),
          // ─── Table ──────────────────────────────────────────────
          Expanded(
            child: sorted.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _showArchived ? PhosphorIcons.archive : PhosphorIcons.package,
                          size: 80,
                          color: AppColors.textMuted.withValues(alpha: 0.3),
                        ),
                        const SizedBox(height: AppDimensions.md),
                        Text(
                          _showArchived
                              ? 'No Archived Products'
                              : _searchController.text.isNotEmpty
                                  ? 'No Results Found'
                                  : 'No Products',
                          style: AppTypography.headingSmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppDimensions.sm),
                        Text(
                          _showArchived
                              ? 'Archived products will appear here.'
                              : _searchController.text.isNotEmpty
                                  ? 'Try adjusting your search.'
                                  : 'Add products using the "Add Product" button.',
                          style: AppTypography.bodyMedium,
                        ),
                      ],
                    ),
                  )
                : Container(
                    color: AppColors.surface,
                    child: Scrollbar(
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
                            child: Table(
                              columnWidths: {
                                0: const FixedColumnWidth(70),   // Image
                                1: const FixedColumnWidth(250),  // Name
                                2: const FixedColumnWidth(150),  // Barcode
                                3: const FixedColumnWidth(100),  // Price
                                4: const FixedColumnWidth(80),   // Stock
                                5: const FixedColumnWidth(70),   // Unit
                                6: const FixedColumnWidth(150),  // Category
                                7: const FixedColumnWidth(150),  // Supplier
                                8: const FixedColumnWidth(90),   // Reorder
                                9: const FixedColumnWidth(200),  // Actions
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
                                    _headerCell('Image', alignment: Alignment.center),
                                    _headerCell('Product Name', alignment: Alignment.centerLeft),
                                    _headerCell('Barcode', alignment: Alignment.centerLeft),
                                    _headerCell('Price', alignment: Alignment.centerRight),
                                    _headerCell('Stock', alignment: Alignment.centerRight),
                                    _headerCell('Unit', alignment: Alignment.center),
                                    _headerCell('Category', alignment: Alignment.center),
                                    _headerCell('Supplier', alignment: Alignment.centerLeft),
                                    _headerCell('Reorder', alignment: Alignment.centerRight),
                                    _headerCell('Actions', alignment: Alignment.center),
                                  ],
                                ),
                                // Data rows
                                ...sorted.asMap().entries.map((entry) {
                                  final index = entry.key;
                                  final product = entry.value;
                                  final isEven = index % 2 == 0;
                                  final isArchived = product.isArchived;
                                  // Use combined total stock
                                  final totalStock = product.totalStock;
                                  final lowStock = product.isLowStock; // uses totalStock
                                  final hasVariants = product.hasVariants && product.variants.isNotEmpty;

                                  return TableRow(
                                    decoration: BoxDecoration(
                                      color: isEven ? AppColors.surface : const Color(0xFFF8FAFC),
                                    ),
                                    children: [
                                      // Image
                                      Padding(
                                        padding: const EdgeInsets.all(AppDimensions.xs),
                                        child: _buildProductImage(product.imageUrl),
                                      ),
                                      // Name
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm, vertical: AppDimensions.xs),
                                        child: Row(
                                          children: [
                                            if (isArchived)
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: AppDimensions.xs, vertical: 1),
                                                decoration: BoxDecoration(
                                                  color: Colors.grey.shade300,
                                                  borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                                                ),
                                                child: Text(
                                                  'Archived',
                                                  style: AppTypography.labelSmall.copyWith(
                                                    fontSize: 9,
                                                    color: Colors.grey.shade700,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                            if (isArchived) const SizedBox(width: AppDimensions.xs),
                                            if (!isArchived && lowStock)
                                              Container(
                                                width: 6,
                                                height: 6,
                                                margin: const EdgeInsets.only(right: AppDimensions.xs),
                                                decoration: const BoxDecoration(
                                                  color: AppColors.warning,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                            Expanded(
                                              child: Text(
                                                product.name,
                                                style: AppTypography.bodySmall.copyWith(
                                                  fontSize: 13,
                                                  fontWeight: isArchived ? FontWeight.w400 : FontWeight.w500,
                                                  color: isArchived ? Colors.grey.shade600 : AppColors.textPrimary,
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
                                                  '${product.variants.length} var.',
                                                  style: AppTypography.labelSmall.copyWith(
                                                    fontSize: 9,
                                                    color: AppColors.info,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      // Barcode
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm, vertical: AppDimensions.xs),
                                        child: Text(
                                          product.barcode ?? '—',
                                          style: AppTypography.bodySmall.copyWith(
                                            fontSize: 12,
                                            color: isArchived ? Colors.grey.shade500 : AppColors.textSecondary,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      // ─── Price – product's own price ────
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm, vertical: AppDimensions.xs),
                                        child: Align(
                                          alignment: Alignment.centerRight,
                                          child: Text(
                                            '₱${product.price.toStringAsFixed(2)}',
                                            style: AppTypography.bodySmall.copyWith(
                                              fontSize: 13,
                                              fontWeight: isArchived ? FontWeight.w400 : FontWeight.w600,
                                              color: isArchived ? Colors.grey.shade600 : AppColors.textPrimary,
                                            ),
                                          ),
                                        ),
                                      ),
                                      // ─── Stock – combined total stock ──────
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm, vertical: AppDimensions.xs),
                                        child: Align(
                                          alignment: Alignment.centerRight,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                            decoration: BoxDecoration(
                                              color: isArchived
                                                  ? Colors.grey.shade200
                                                  : lowStock
                                                      ? const Color(0xFFFEF3C7)
                                                      : Colors.transparent,
                                              borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                                            ),
                                            child: Text(
                                              totalStock.toString(),
                                              style: AppTypography.bodySmall.copyWith(
                                                fontSize: 13,
                                                fontWeight: isArchived
                                                    ? FontWeight.normal
                                                    : lowStock
                                                        ? FontWeight.w600
                                                        : FontWeight.normal,
                                                color: isArchived
                                                    ? Colors.grey.shade600
                                                    : lowStock
                                                        ? const Color(0xFFB45309)
                                                        : AppColors.textPrimary,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      // Unit
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm, vertical: AppDimensions.xs),
                                        child: Center(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                            decoration: BoxDecoration(
                                              color: isArchived
                                                  ? Colors.grey.shade200
                                                  : AppColors.border.withValues(alpha: 0.3),
                                              borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                                            ),
                                            child: Text(
                                              product.unitType.toUpperCase(),
                                              style: AppTypography.labelSmall.copyWith(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w600,
                                                color: isArchived ? Colors.grey.shade600 : AppColors.textSecondary,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      // Category
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm, vertical: AppDimensions.xs),
                                        child: Center(
                                          child: product.category != null && product.category!.isNotEmpty
                                              ? Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                                  decoration: BoxDecoration(
                                                    color: isArchived
                                                        ? Colors.grey.shade200
                                                        : const Color(0xFFE0F2FE),
                                                    borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                                                  ),
                                                  child: Text(
                                                    _toTitleCase(product.category!),
                                                    style: AppTypography.labelSmall.copyWith(
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.w500,
                                                      color: isArchived
                                                          ? Colors.grey.shade600
                                                          : const Color(0xFF0369A1),
                                                    ),
                                                  ),
                                                )
                                              : Text(
                                                  '—',
                                                  style: AppTypography.bodySmall.copyWith(
                                                    fontSize: 12,
                                                    color: isArchived ? Colors.grey.shade500 : AppColors.textSecondary,
                                                  ),
                                                ),
                                        ),
                                      ),
                                      // Supplier
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm, vertical: AppDimensions.xs),
                                        child: Text(
                                          product.supplierName ?? '—',
                                          style: AppTypography.bodySmall.copyWith(
                                            fontSize: 12,
                                            color: isArchived ? Colors.grey.shade500 : AppColors.textSecondary,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      // Reorder
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm, vertical: AppDimensions.xs),
                                        child: Align(
                                          alignment: Alignment.centerRight,
                                          child: Text(
                                            product.reorderLevel.toString(),
                                            style: AppTypography.bodySmall.copyWith(
                                              fontSize: 12,
                                              color: isArchived ? Colors.grey.shade500 : AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ),
                                      // Actions
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.xs, vertical: 2),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            IconButton(
                                              icon: const Icon(PhosphorIcons.eye, size: 16),
                                              color: AppColors.info,
                                              onPressed: () => showDialog(
                                                context: context,
                                                builder: (_) => ProductDetailDialog(
                                                  product: product,
                                                  onEdit: () => _showProductForm(context, product),
                                                ),
                                              ),
                                              splashRadius: 18,
                                              tooltip: 'View Details',
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                            ),
                                            IconButton(
                                              icon: const Icon(PhosphorIcons.pencil, size: 16),
                                              color: AppColors.primary,
                                              onPressed: () => _showProductForm(context, product),
                                              splashRadius: 18,
                                              tooltip: 'Edit',
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                            ),
                                            if (!isArchived)
                                              IconButton(
                                                icon: const Icon(PhosphorIcons.archive, size: 16),
                                                color: AppColors.textSecondary,
                                                onPressed: () => _confirmArchive(context, product.id),
                                                splashRadius: 18,
                                                tooltip: 'Archive',
                                                padding: EdgeInsets.zero,
                                                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                              )
                                            else
                                              IconButton(
                                                icon: const Icon(PhosphorIcons.archive, size: 16),
                                                color: AppColors.success,
                                                onPressed: () => _confirmUnarchive(context, product.id),
                                                splashRadius: 18,
                                                tooltip: 'Unarchive',
                                                padding: EdgeInsets.zero,
                                                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                              ),
                                            if (!isArchived)
                                              IconButton(
                                                icon: const Icon(PhosphorIcons.trash, size: 16),
                                                color: AppColors.error,
                                                onPressed: () => _confirmDelete(context, product.id),
                                                splashRadius: 18,
                                                tooltip: 'Delete Permanently',
                                                padding: EdgeInsets.zero,
                                                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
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
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  // ─── Widget helpers ──────────────────────────────────────────
  Widget _headerCell(String text, {Alignment alignment = Alignment.centerLeft}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.md, vertical: AppDimensions.sm),
      child: Align(
        alignment: alignment,
        child: Text(
          text,
          style: AppTypography.labelLarge.copyWith(
            fontWeight: FontWeight.w600,
            color: const Color(0xFF475569),
            fontSize: 13,
            letterSpacing: 0.2,
          ),
          maxLines: 1,
          overflow: TextOverflow.visible,
          softWrap: false,
        ),
      ),
    );
  }

  Widget _buildProductImage(String? imageUrl) {
    return SizedBox(
      width: 44,
      height: 44,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
        child: imageUrl != null && imageUrl.isNotEmpty
            ? Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _placeholderImage(),
              )
            : _placeholderImage(),
      ),
    );
  }

  Widget _placeholderImage() {
    return Container(
      color: AppColors.borderLight,
      child: const Icon(PhosphorIcons.image, color: AppColors.textMuted, size: AppDimensions.iconMedium),
    );
  }
}