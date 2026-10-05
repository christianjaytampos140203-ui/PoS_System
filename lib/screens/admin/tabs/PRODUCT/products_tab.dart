// lib/screens/admin/tabs/products_tab.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:retail_pos/screens/admin/tabs/PRODUCT/WIDGETS/product_detail_dialog.dart';
import 'package:retail_pos/screens/admin/tabs/PRODUCT/WIDGETS/product_form_dialog.dart';
import 'package:retail_pos/screens/admin/tabs/PRODUCT/WIDGETS/product_full_table.dart';

// Theme imports
import '../../../../../theme/app_colors.dart';
import '../../../../../theme/app_typography.dart';
import '../../../../../theme/app_dimensions.dart';

// Widgets and providers
import '../../../../../providers/product_provider.dart';
import '../../../../../providers/category_provider.dart';
import '../../../../../models/product.dart';

class ProductsTab extends StatefulWidget {
  const ProductsTab({super.key});

  @override
  State<ProductsTab> createState() => ProductsTabState();
}

class ProductsTabState extends State<ProductsTab> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  String _stockFilter = 'All';
  bool _showArchived = false;
  bool _isSummaryExpanded = true;

  String _sortField = 'name';
  bool _sortAscending = true;

  // ─── Audio Player ──────────────────────────────────────────────────
  late final AudioPlayer _audioPlayer;
  static const String _soundArchive = 'sounds/archive.mp3';
  static const String _soundUnarchive = 'sounds/unarchive.mp3';

  // ─── Flag to prevent multiple initial loads ──────────────────────
  bool _initialLoadDone = false;

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshProducts();
      Provider.of<CategoryProvider>(context, listen: false)
          .loadCategories(forceRefresh: false);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  // ─── Public method to refresh products from parent ──
  void refreshProducts() {
    _refreshProducts();
  }

  // ─── Internal refresh ─────────────────────────────────────────────
  Future<void> _refreshProducts() async {
    final provider = Provider.of<ProductProvider>(context, listen: false);
    await provider.loadProducts(
      includeArchived: true,
      forceRefresh: true,
    );
  }

  // ─── Play sound (safe) ──────────────────────────────────────────
  Future<void> _playSound(String assetPath) async {
    try {
      await _audioPlayer.play(AssetSource(assetPath));
    } catch (e) {
      debugPrint('⚠️ Failed to play sound $assetPath: $e');
    }
  }

  // ─── Helper: Determine if a product is low stock (base or variant) ──
  bool _isProductLowStock(Product product) {
    if (product.isArchived) return false;
    // Base product low?
    final baseLow = product.stock > 0 && product.stock <= product.reorderLevel;
    // Any variant low?
    final variantLow = product.variants.any((v) =>
        !v.isArchived && v.stock > 0 && v.stock <= v.reorderLevel);
    return baseLow || variantLow;
  }

  // ─── Helper: Determine if a product is out of stock (base or variant) ──
  bool _isProductOutOfStock(Product product) {
    if (product.isArchived) return false;
    // Base out?
    final baseOut = product.stock == 0;
    // Any variant out?
    final variantOut = product.variants.any((v) => !v.isArchived && v.stock == 0);
    // Also total stock zero (no base and no active variants)
    final totalZero = product.totalStock == 0;
    return baseOut || variantOut || totalZero;
  }

  // ─── Helper: Build a detailed tooltip string for low/out of stock products ──
  String _buildStockTooltip(List<Product> products, bool lowStock) {
    if (products.isEmpty) return 'No products';
    final buffer = StringBuffer();
    buffer.writeln(lowStock ? 'Low Stock Products:' : 'Out of Stock Products:');
    for (final p in products) {
      buffer.write('• ${p.name}');
      // Indicate base or variant issue
      final issues = <String>[];
      if (!p.isArchived) {
        if (p.stock > 0 && p.stock <= p.reorderLevel) {
          issues.add('Base (${p.stock} left)');
        }
        if (p.stock == 0) {
          issues.add('Base Out');
        }
        for (final v in p.variants) {
          if (!v.isArchived) {
            if (v.stock > 0 && v.stock <= v.reorderLevel) {
              issues.add('Variant "${v.variantName}" (${v.stock} left)');
            } else if (v.stock == 0) {
              issues.add('Variant "${v.variantName}" Out');
            }
          }
        }
      }
      if (issues.isNotEmpty) {
        buffer.write(' (${issues.join(', ')})');
      }
      buffer.writeln();
    }
    return buffer.toString();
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

  // ─── Enhanced stock status for variant products ────────────────────
  (String label, Color color, IconData icon) _getProductStatus(Product product) {
    if (product.isArchived) {
      return ('Archived', AppColors.textMuted, PhosphorIcons.archive);
    }
    if (product.hasVariants && product.variants.isNotEmpty) {
      // Base product stock issues
      if (product.isBaseOutOfStock) {
        return ('Base Out', AppColors.error, PhosphorIcons.xCircle);
      }
      if (product.isBaseLowStock) {
        return ('Base Low', AppColors.warning, PhosphorIcons.warning);
      }
      // Variant stock issues
      if (product.hasOutOfStockVariants) {
        return ('Variant Out', AppColors.error, PhosphorIcons.xCircle);
      }
      if (product.hasLowStockVariants) {
        return ('Variant Low', AppColors.warning, PhosphorIcons.warning);
      }
      // If everything is fine
      return ('Active', AppColors.success, PhosphorIcons.checkCircle);
    } else {
      // Non‑variant product
      final totalStock = product.totalStock;
      if (totalStock <= 0) {
        return ('Out of Stock', AppColors.error, PhosphorIcons.xCircle);
      } else if (product.isLowStock) {
        return ('Low Stock', AppColors.warning, PhosphorIcons.warning);
      } else {
        return ('Active', AppColors.success, PhosphorIcons.checkCircle);
      }
    }
  }

  bool _isCategoryArchived(String categoryName, CategoryProvider categoryProvider) {
    try {
      final cat = categoryProvider.categories.firstWhere((c) => c.name == categoryName);
      return cat.isArchived;
    } catch (_) {
      return false;
    }
  }

  // ─── Show product form with improved animation and narrower width ──
  void _showProductForm(BuildContext context, Product? product) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      transitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (context, animation, secondaryAnimation) {
        return AnimatedBuilder(
          animation: animation,
          builder: (context, child) {
            final double bgOpacity = animation.value * 0.4;
            final double slideOffset = 1.0 - animation.value;

            return Stack(
              children: [
                // Fading background
                Container(
                  color: Colors.black.withValues(alpha: bgOpacity),
                ),
                // Sliding panel – narrower width
                Align(
                  alignment: Alignment.centerRight,
                  child: Transform.translate(
                    offset: Offset(slideOffset * MediaQuery.of(context).size.width, 0),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                      child: Material(
                        elevation: 8,
                        color: AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.horizontal(
                            left: Radius.circular(16.0),
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Container(
                          width: MediaQuery.of(context).size.width * 0.45,
                          height: double.infinity,
                          child: ProductFormDialog(
                            product: product,
                            onSave: () {
                              _refreshProducts();
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return child;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ProductProvider>(
      builder: (context, productProvider, child) {
        final categoryProvider = Provider.of<CategoryProvider>(context);
        final allProducts = productProvider.products;

        final screenWidth = MediaQuery.of(context).size.width;
        final isSmall = screenWidth < AppDimensions.breakpointMobile;
        final padding = EdgeInsets.symmetric(
          horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
          vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
        );

        // ─── Filter logic with accurate low/out of stock ──────────────
        List<Product> filteredProducts = allProducts.where((p) {
          if (_showArchived) {
            if (!p.isArchived) return false;
          } else {
            if (p.isArchived) return false;
          }
          if (_stockFilter == 'All') {
            // keep all
          } else if (_stockFilter == 'In Stock') {
            // In stock means not low and not out
            if (_isProductLowStock(p) || _isProductOutOfStock(p)) return false;
          } else if (_stockFilter == 'Low Stock') {
            if (!_isProductLowStock(p)) return false;
          } else if (_stockFilter == 'Out of Stock') {
            if (!_isProductOutOfStock(p)) return false;
          }
          final query = _searchController.text.trim().toLowerCase();
          if (query.isNotEmpty) {
            final nameMatch = p.name.toLowerCase().contains(query);
            final categoryMatch = (p.category?.toLowerCase().contains(query) ?? false);
            final barcodeMatch = (p.barcode?.toLowerCase().contains(query) ?? false);
            if (!nameMatch && !categoryMatch && !barcodeMatch) return false;
          }
          return true;
        }).toList();

        final sortedProducts = _sortProducts(filteredProducts);

        final activeProducts = allProducts.where((p) => !p.isArchived).toList();
        final totalProducts = activeProducts.length;

        // Accurate counts using the helper methods
        int lowStockCount = 0;
        int outOfStockCount = 0;
        List<Product> lowStockProducts = [];
        List<Product> outOfStockProducts = [];
        double totalInventoryValue = 0.0;

        for (final product in activeProducts) {
          if (_isProductOutOfStock(product)) {
            outOfStockCount++;
            outOfStockProducts.add(product);
          } else if (_isProductLowStock(product)) {
            lowStockCount++;
            lowStockProducts.add(product);
          }
          totalInventoryValue += product.price * product.totalStock;
        }

        return Padding(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ─── Header ──────────────────────────────────────────────
              _buildHeader(isSmall, totalProducts, allProducts),
              const SizedBox(height: AppDimensions.md),

              // ─── Collapsible Summary Cards ──────────────────────────
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: _isSummaryExpanded ? 1.0 : 0.0,
                  child: _isSummaryExpanded
                      ? Padding(
                          padding: const EdgeInsets.only(bottom: AppDimensions.md),
                          child: _buildSummaryRow(
                            totalProducts,
                            lowStockCount,
                            outOfStockCount,
                            totalInventoryValue,
                            lowStockProducts,
                            outOfStockProducts,
                            isSmall,
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),

              // ─── Search, Filter & Sort Toolbar ──────────────────────
              _buildToolbar(isSmall),
              const SizedBox(height: AppDimensions.sm),

              // ─── Product List ──────────────────────────────────────────
              Expanded(
                child: productProvider.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : sortedProducts.isEmpty
                        ? _buildEmptyState(isSmall)
                        : Container(
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.cardShadow.withValues(alpha: 0.06),
                                  blurRadius: 16,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
                              child: _buildProductList(sortedProducts, isSmall, categoryProvider),
                            ),
                          ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ─── Header: Title + Count + Eye + Actions ──────────────────────────
  Widget _buildHeader(bool isSmall, int totalProducts, List<Product> products) {
    final titleFontSize = isSmall ? 18.0 : 24.0;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // ─── Left: Icon + Title + Count + Eye ──────────────────────
        Row(
          children: [
            Icon(
              PhosphorIcons.package,
              size: isSmall ? AppDimensions.iconMedium : AppDimensions.iconLarge,
              color: AppColors.textPrimary,
            ),
            const SizedBox(width: AppDimensions.sm),
            Text(
              'Products',
              style: AppTypography.headingLarge.copyWith(
                fontSize: titleFontSize,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            // Product count badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$totalProducts products',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: isSmall ? 10 : 11,
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            // Eye toggle
            IconButton(
              icon: Icon(
                _isSummaryExpanded ? PhosphorIcons.eye : PhosphorIcons.eyeSlash,
                size: isSmall ? AppDimensions.iconMedium : AppDimensions.iconLarge,
                color: AppColors.primary,
              ),
              onPressed: () => setState(() => _isSummaryExpanded = !_isSummaryExpanded),
              tooltip: _isSummaryExpanded ? 'Hide Summary' : 'Show Summary',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              splashRadius: 20,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        // ─── Right: Full Table + Add Button ──────────────────────────
        Row(
          children: [
            IconButton(
              icon: Icon(
                PhosphorIcons.arrowsOut,
                size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                color: AppColors.textSecondary,
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ProductFullTable(products: products),
                  ),
                );
              },
              tooltip: 'View Full Table',
            ),
            if (!isSmall) const SizedBox(width: AppDimensions.sm),
            ElevatedButton.icon(
              onPressed: () => _showProductForm(context, null),
              icon: Icon(
                PhosphorIcons.plus,
                size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                color: AppColors.textLight,
              ),
              label: isSmall ? const Text('Add') : const Text('Add Product'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.textLight,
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

  // ─── Summary Cards Row ──────────────────────────────────────────────
  Widget _buildSummaryRow(
    int totalProducts,
    int lowStock,
    int outOfStock,
    double inventoryValue,
    List<Product> lowStockProducts,
    List<Product> outOfStockProducts,
    bool isSmall,
  ) {
    final items = [
      _SummaryItem(
        title: 'Total Products',
        value: '$totalProducts',
        icon: PhosphorIcons.package,
        color: AppColors.primary,
        tooltip: 'Total active products',
      ),
      _SummaryItem(
        title: 'Low Stock',
        value: '$lowStock',
        icon: PhosphorIcons.warning,
        color: lowStock > 0 ? AppColors.warning : AppColors.success,
        tooltip: _buildStockTooltip(lowStockProducts, true),
      ),
      _SummaryItem(
        title: 'Out of Stock',
        value: '$outOfStock',
        icon: PhosphorIcons.xCircle,
        color: outOfStock > 0 ? AppColors.error : AppColors.success,
        tooltip: _buildStockTooltip(outOfStockProducts, false),
      ),
      _SummaryItem(
        title: 'Inventory Value',
        value: '₱${inventoryValue.toStringAsFixed(2)}',
        icon: PhosphorIcons.storefront,
        color: AppColors.info,
        tooltip: 'Total value of all active stock',
      ),
    ];

    return _ResponsiveSummaryGrid(
      children: items.map((item) => _buildSummaryCard(item, isSmall)).toList(),
    );
  }

  // ─── Summary Card with Tooltip ──────────────────────────────────────
  Widget _buildSummaryCard(_SummaryItem item, bool isSmall) {
    // We use a Tooltip that shows on long press or hover.
    // For hover, we wrap with a MouseRegion to control tooltip visibility.
    // Simpler: use Tooltip with a rich message.
    final tooltipMessage = item.tooltip ?? '';
    return Tooltip(
      message: tooltipMessage,
      preferBelow: false,
      verticalOffset: 30,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.textPrimary,
        borderRadius: BorderRadius.circular(8),
      ),
      textStyle: AppTypography.bodySmall.copyWith(
        color: Colors.white,
        fontSize: 11,
        height: 1.4,
      ),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
          side: BorderSide(color: AppColors.border.withValues(alpha: 0.4), width: 0.5),
        ),
        child: Container(
          padding: EdgeInsets.symmetric(
            vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
            horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(
                item.icon,
                size: isSmall ? AppDimensions.iconSmall : 20,
                color: item.color.withValues(alpha: 0.6),
              ),
              const SizedBox(width: AppDimensions.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.value,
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
                      item.title,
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

  // ─── Toolbar (Search, Filters, Sort) ──────────────────────────────
  Widget _buildToolbar(bool isSmall) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
        vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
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
                    Expanded(child: _buildStockFilterDropdown(isSmall)),
                    const SizedBox(width: AppDimensions.sm),
                    _buildArchivedSwitch(isSmall),
                  ],
                ),
                const SizedBox(height: AppDimensions.xs),
                _buildSortControls(isSmall),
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
              const SizedBox(width: AppDimensions.sm),
              _buildStockFilterDropdown(isSmall),
              const SizedBox(width: AppDimensions.sm),
              _buildArchivedSwitch(isSmall),
              const SizedBox(width: AppDimensions.sm),
              _buildSortControls(isSmall),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSearchField(bool isSmall) {
    final hasFocus = _searchFocusNode.hasFocus;
    return TextField(
      controller: _searchController,
      focusNode: _searchFocusNode,
      decoration: InputDecoration(
        hintText: isSmall ? 'Search...' : 'Search by name, category, barcode...',
        prefixIcon: Icon(
          PhosphorIcons.magnifyingGlass,
          size: AppDimensions.iconSmall,
          color: AppColors.textSecondary,
        ),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: Icon(PhosphorIcons.x, size: AppDimensions.iconSmall, color: AppColors.textMuted),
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
          vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
        ),
        hintStyle: AppTypography.bodyMedium.copyWith(
          fontSize: isSmall ? 12 : 14,
          color: AppColors.textMuted,
        ),
      ),
      onChanged: (_) => setState(() {}),
    );
  }

  Widget _buildStockFilterDropdown(bool isSmall) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.3)),
      ),
      child: DropdownButton<String>(
        value: _stockFilter,
        items: ['All', 'In Stock', 'Low Stock', 'Out of Stock'].map((label) {
          return DropdownMenuItem(
            value: label,
            child: Text(
              label,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textPrimary,
                fontSize: isSmall ? 12 : 14,
              ),
            ),
          );
        }).toList(),
        onChanged: (value) => setState(() => _stockFilter = value!),
        style: AppTypography.bodyMedium.copyWith(
          color: AppColors.textPrimary,
          fontSize: isSmall ? 12 : 14,
        ),
        underline: Container(),
        padding: EdgeInsets.symmetric(horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm),
        dropdownColor: AppColors.surface,
        elevation: AppDimensions.elevationLow.toInt(),
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
      ),
    );
  }

  Widget _buildArchivedSwitch(bool isSmall) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _showArchived ? 'Showing Archived' : 'Show Archived',
          style: AppTypography.labelMedium.copyWith(
            fontSize: isSmall ? 11 : 13,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        Switch(
          value: _showArchived,
          onChanged: (value) {
            setState(() => _showArchived = value);
            Provider.of<ProductProvider>(context, listen: false)
                .loadProducts(includeArchived: value, forceRefresh: true);
          },
          activeThumbColor: AppColors.primary,
          activeTrackColor: AppColors.primary.withValues(alpha: 0.3),
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ],
    );
  }

  Widget _buildSortControls(bool isSmall) {
    return Row(
      children: [
        Text(
          'Sort:',
          style: AppTypography.labelMedium.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
            fontSize: isSmall ? 12 : 13,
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
            color: AppColors.textSecondary,
          ),
          onPressed: () => setState(() => _sortAscending = !_sortAscending),
          tooltip: _sortAscending ? 'Ascending' : 'Descending',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        ),
      ],
    );
  }

  // ─── Empty State ──────────────────────────────────────────────────
  Widget _buildEmptyState(bool isSmall) {
    final isArchivedView = _showArchived;
    final hasSearch = _searchController.text.isNotEmpty;
    String title;
    String subtitle;
    IconData icon;
    if (isArchivedView) {
      title = 'No Archived Products';
      subtitle = 'Archived products will appear here once you archive them.';
      icon = PhosphorIcons.archive;
    } else if (hasSearch) {
      title = 'No Results Found';
      subtitle = 'Try adjusting your search or filters.';
      icon = PhosphorIcons.magnifyingGlass;
    } else {
      title = 'No Products';
      subtitle = 'Get started by adding your first product.';
      icon = PhosphorIcons.package;
    }

    final bool showAddButton = !isArchivedView && !hasSearch;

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
            child: Icon(
              icon,
              size: 80,
              color: AppColors.textMuted.withValues(alpha: 0.4),
            ),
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
          if (showAddButton) ...[
            const SizedBox(height: AppDimensions.lg),
            ElevatedButton.icon(
              onPressed: () => _showProductForm(context, null),
              icon: Icon(
                PhosphorIcons.plus,
                size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                color: AppColors.textLight,
              ),
              label: isSmall ? const Text('Add Product') : const Text('Add Your First Product'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.textLight,
                elevation: AppDimensions.elevationLow,
                padding: EdgeInsets.symmetric(
                  horizontal: isSmall ? AppDimensions.md : AppDimensions.lg,
                  vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                ),
                textStyle: AppTypography.buttonText.copyWith(
                  fontSize: isSmall ? 13 : 14,
                ),
              ),
            ),
          ],
          if (isArchivedView || hasSearch) ...[
            const SizedBox(height: AppDimensions.md),
            TextButton.icon(
              onPressed: () {
                if (isArchivedView) {
                  setState(() => _showArchived = false);
                } else {
                  _searchController.clear();
                  setState(() {});
                }
              },
              icon: Icon(PhosphorIcons.arrowLeft, size: AppDimensions.iconSmall),
              label: Text(
                isArchivedView ? 'Show Active Products' : 'Clear Search',
                style: AppTypography.labelMedium.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ─── Product List ──────────────────────────────────────────────────
  Widget _buildProductList(
    List<Product> products,
    bool isSmall,
    CategoryProvider categoryProvider,
  ) {
    final Map<String, List<Product>> grouped = {};
    for (var product in products) {
      final category = product.category ?? 'Uncategorized';
      grouped.putIfAbsent(category, () => []).add(product);
    }
    final sortedKeys = grouped.keys.toList()..sort();

    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: Column(
        children: [
          // ─── Table Header ──────────────────────────────────────────
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
              vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              border: const Border(
                bottom: BorderSide(color: AppColors.border, width: 1),
              ),
            ),
            child: Row(
              children: [
                _headerLabel('', flex: 1, alignment: Alignment.center, isSmall: isSmall),
                _headerLabel('Product Name', flex: 3, alignment: Alignment.centerLeft, isSmall: isSmall),
                _headerLabel('Price', flex: 1, alignment: Alignment.centerRight, isSmall: isSmall),
                _headerLabel('Stock', flex: 1, alignment: Alignment.centerRight, isSmall: isSmall),
                _headerLabel('Status', flex: 1, alignment: Alignment.center, isSmall: isSmall),
                _headerLabel('Actions', flex: 2, alignment: Alignment.center, isSmall: isSmall),
              ],
            ),
          ),
          // ─── Categories ──────────────────────────────────────────────
          ...sortedKeys.map((category) {
            final categoryProducts = grouped[category]!;
            final isArchivedCategory = _isCategoryArchived(category, categoryProvider);
            String categoryDisplay = category;
            if (isArchivedCategory) {
              categoryDisplay += ' (Archived)';
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Category header
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
                    vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
                  ),
                  decoration: BoxDecoration(
                    color: isArchivedCategory
                        ? AppColors.borderLight.withValues(alpha: 0.3)
                        : AppColors.borderLight.withValues(alpha: 0.5),
                    border: Border(
                      bottom: BorderSide(
                        color: AppColors.border.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        PhosphorIcons.folder,
                        size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                        color: isArchivedCategory ? AppColors.textMuted : AppColors.textSecondary,
                      ),
                      const SizedBox(width: AppDimensions.xs),
                      Text(
                        categoryDisplay,
                        style: AppTypography.labelLarge.copyWith(
                          fontWeight: FontWeight.w600,
                          color: isArchivedCategory ? AppColors.textMuted : AppColors.textSecondary,
                          fontSize: isSmall ? 12 : 13,
                          decoration: isArchivedCategory ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.xs),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${categoryProducts.length}',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: isSmall ? 9 : 10,
                          ),
                        ),
                      ),
                      const Spacer(),
                    ],
                  ),
                ),
                // Products in this category
                ...categoryProducts.map((product) => _buildProductRow(product, isSmall, categoryProvider)),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildProductRow(Product product, bool isSmall, CategoryProvider categoryProvider) {
    final isArchived = product.isArchived;
    final totalStock = product.totalStock;
    final hasVariants = product.hasVariants && product.variants.isNotEmpty;

    // Use enhanced status logic
    final (statusLabel, statusColor, statusIcon) = _getProductStatus(product);

    // Determine if we need to show a warning in the stock column for base stock
    bool showBaseWarning = hasVariants && product.isBaseOutOfStock;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
        vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
      ),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.border.withValues(alpha: 0.15), width: 1),
        ),
      ),
      child: Row(
        children: [
          // Image
          Expanded(
            flex: 1,
            child: Center(
              child: SizedBox(
                width: isSmall ? 32 : 40,
                height: isSmall ? 32 : 40,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                  child: product.imageUrl != null && product.imageUrl!.isNotEmpty
                      ? Image.network(
                          product.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _buildPlaceholder(),
                        )
                      : _buildPlaceholder(),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppDimensions.xs),
          // Name
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        product.name,
                        style: AppTypography.bodyMedium.copyWith(
                          fontWeight: isArchived ? FontWeight.w400 : FontWeight.w600,
                          color: isArchived ? AppColors.textMuted : AppColors.textPrimary,
                          decoration: isArchived ? TextDecoration.lineThrough : null,
                          fontSize: isSmall ? 12 : 13,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isArchived)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                        ),
                        child: Text(
                          'Archived',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                            fontSize: isSmall ? 8 : 9,
                          ),
                        ),
                      ),
                    if (!isArchived && hasVariants && product.isBaseOutOfStock)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                        margin: const EdgeInsets.only(left: AppDimensions.xs),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                        ),
                        child: Text(
                          'Base Out',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.error,
                            fontWeight: FontWeight.w600,
                            fontSize: isSmall ? 8 : 9,
                          ),
                        ),
                      ),
                    if (!isArchived && hasVariants && product.hasLowStockVariants)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                        margin: const EdgeInsets.only(left: AppDimensions.xs),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                        ),
                        child: Text(
                          'Variant Low',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.warning,
                            fontWeight: FontWeight.w600,
                            fontSize: isSmall ? 8 : 9,
                          ),
                        ),
                      ),
                    if (!isArchived && hasVariants && product.hasOutOfStockVariants)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                        margin: const EdgeInsets.only(left: AppDimensions.xs),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                        ),
                        child: Text(
                          'Variant Out',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.error,
                            fontWeight: FontWeight.w600,
                            fontSize: isSmall ? 8 : 9,
                          ),
                        ),
                      ),
                    if (hasVariants)
                      Container(
                        margin: const EdgeInsets.only(left: AppDimensions.xs),
                        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.info.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                        ),
                        child: Text(
                          '${product.variants.length} var.',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.info,
                            fontWeight: FontWeight.w600,
                            fontSize: isSmall ? 8 : 9,
                          ),
                        ),
                      ),
                  ],
                ),
                if (product.barcode != null && product.barcode!.isNotEmpty)
                  Text(
                    'SKU: ${product.barcode}',
                    style: AppTypography.caption.copyWith(
                      color: isArchived ? AppColors.textMuted : AppColors.textSecondary,
                      fontSize: isSmall ? 9 : 10,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppDimensions.xs),
          // Price
          Expanded(
            flex: 1,
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                '₱${product.price.toStringAsFixed(2)}',
                style: AppTypography.bodyMedium.copyWith(
                  fontWeight: isArchived ? FontWeight.w400 : FontWeight.w600,
                  color: isArchived ? AppColors.textMuted : AppColors.textPrimary,
                  fontSize: isSmall ? 12 : 13,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppDimensions.xs),
          // Stock – show total stock and a warning if base is out
          Expanded(
            flex: 1,
            child: Align(
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (showBaseWarning)
                    Icon(
                      PhosphorIcons.warning,
                      size: isSmall ? 12 : 14,
                      color: AppColors.error,
                    ),
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                    decoration: BoxDecoration(
                      color: isArchived
                          ? AppColors.borderLight
                          : (showBaseWarning || product.hasLowStockVariants || product.hasOutOfStockVariants)
                              ? AppColors.error.withValues(alpha: 0.15)
                              : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                    ),
                    child: Text(
                      totalStock.toString(),
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: isArchived
                            ? FontWeight.normal
                            : (showBaseWarning || product.hasLowStockVariants || product.hasOutOfStockVariants)
                                ? FontWeight.w700
                                : FontWeight.normal,
                        color: isArchived
                            ? AppColors.textMuted
                            : showBaseWarning
                                ? AppColors.error
                                : product.hasLowStockVariants || product.hasOutOfStockVariants
                                    ? AppColors.warning
                                    : AppColors.textPrimary,
                        fontSize: isSmall ? 12 : 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppDimensions.xs),
          // Status (premium pill)
          Expanded(
            flex: 1,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: isSmall ? 4 : 6,
                vertical: isSmall ? 2 : 4,
              ),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: statusColor.withValues(alpha: 0.2), width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(statusIcon, size: isSmall ? 10 : 14, color: statusColor),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      statusLabel,
                      style: AppTypography.labelSmall.copyWith(
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                        fontSize: isSmall ? 8 : 9,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppDimensions.xs),
          // Actions
          Expanded(
            flex: 2,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildActionButton(
                  icon: PhosphorIcons.eye,
                  color: AppColors.info,
                  onPressed: () => showDialog(
                    context: context,
                    builder: (_) => ProductDetailDialog(
                      product: product,
                      onEdit: () => _showProductForm(context, product),
                    ),
                  ),
                  tooltip: 'View Details',
                  isSmall: isSmall,
                ),
                _buildActionButton(
                  icon: PhosphorIcons.pencil,
                  color: AppColors.primary,
                  onPressed: () => _showProductForm(context, product),
                  tooltip: 'Edit',
                  isSmall: isSmall,
                ),
                if (!isArchived)
                  _buildActionButton(
                    icon: PhosphorIcons.archive,
                    color: AppColors.textSecondary,
                    onPressed: () => _confirmArchive(context, product.id),
                    tooltip: 'Archive',
                    isSmall: isSmall,
                  )
                else
                  _buildActionButton(
                    icon: PhosphorIcons.archive,
                    color: AppColors.success,
                    onPressed: () => _confirmUnarchive(context, product.id),
                    tooltip: 'Unarchive',
                    isSmall: isSmall,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
    required String tooltip,
    required bool isSmall,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      child: IconButton(
        icon: Icon(icon, size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium),
        color: color,
        onPressed: onPressed,
        tooltip: tooltip,
        splashRadius: 20,
        padding: EdgeInsets.zero,
        constraints: BoxConstraints(
          minWidth: isSmall ? 28 : 32,
          minHeight: isSmall ? 28 : 32,
        ),
        style: IconButton.styleFrom(
          backgroundColor: color.withValues(alpha: 0.08),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
          ),
        ),
      ),
    );
  }

  // ─── Shared Widgets ──────────────────────────────────────────────
  Widget _headerLabel(
    String text, {
    int flex = 1,
    Alignment alignment = Alignment.centerLeft,
    required bool isSmall,
  }) {
    return Expanded(
      flex: flex,
      child: Align(
        alignment: alignment,
        child: Text(
          text,
          style: AppTypography.labelLarge.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
            fontSize: isSmall ? 10 : 12,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      color: AppColors.borderLight,
      child: const Icon(
        PhosphorIcons.image,
        color: AppColors.textMuted,
        size: AppDimensions.iconMedium,
      ),
    );
  }

  // ─── Actions ──────────────────────────────────────────────────────

  void _confirmArchive(BuildContext context, String id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        title: Row(
          children: [
            Icon(PhosphorIcons.archive, color: AppColors.warning, size: 24),
            const SizedBox(width: AppDimensions.sm),
            Text(
              'Archive Product',
              style: AppTypography.headingMedium.copyWith(fontSize: 18),
            ),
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
                await _playSound(_soundArchive);
                await _refreshProducts();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Product archived successfully'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Archive failed: $e'),
                      backgroundColor: AppColors.error,
                    ),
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
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        title: Row(
          children: [
            Icon(PhosphorIcons.archive, color: AppColors.success, size: 24),
            const SizedBox(width: AppDimensions.sm),
            Text(
              'Unarchive Product',
              style: AppTypography.headingMedium.copyWith(fontSize: 18),
            ),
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
                await _playSound(_soundUnarchive);
                await _refreshProducts();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Product unarchived successfully'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Unarchive failed: $e'),
                      backgroundColor: AppColors.error,
                    ),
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
}

// ─── Helper Classes ──────────────────────────────────────────────────
class _SummaryItem {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final String? tooltip;

  const _SummaryItem({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.tooltip,
  });
}

class _ResponsiveSummaryGrid extends StatelessWidget {
  final List<Widget> children;

  const _ResponsiveSummaryGrid({required this.children});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    int crossAxisCount = 4;
    if (screenWidth < AppDimensions.breakpointTablet) crossAxisCount = 2;
    if (screenWidth < AppDimensions.breakpointMobile) crossAxisCount = 1;

    return LayoutBuilder(
      builder: (context, constraints) {
        final spacing = AppDimensions.sm;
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