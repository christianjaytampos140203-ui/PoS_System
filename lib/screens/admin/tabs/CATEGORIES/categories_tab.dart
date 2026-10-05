// lib/screens/admin/tabs/categories_tab.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/models/category.dart';
import 'package:retail_pos/models/product.dart';
import 'package:retail_pos/screens/admin/tabs/CATEGORIES/WIDGETS/category%20_card.dart';


// Theme
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_typography.dart';
import '../../../../theme/app_dimensions.dart';

// Models & Providers
import '../../../../providers/category_provider.dart';
import '../../../../providers/product_provider.dart';

class CategoriesTab extends StatefulWidget {
  const CategoriesTab({super.key});

  @override
  State<CategoriesTab> createState() => _CategoriesTabState();
}

class _CategoriesTabState extends State<CategoriesTab> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  String? _editingId;
  String _statusFilter = 'all'; // 'all', 'active', 'archived'

  // ─── Expansion state ──────────────────────────────────────────────
  String? _expandedCategoryId; // Only one expanded at a time

  // ─── Category colors ──────────────────────────────────────────────
  static const List<Color> _categoryColors = [
    Color(0xFF3B82F6),
    Color(0xFF8B5CF6),
    Color(0xFFF97316),
    Color(0xFF22C55E),
    Color(0xFFEF4444),
    Color(0xFFF59E0B),
    Color(0xFF06B6D4),
    Color(0xFFEC4899),
    Color(0xFF14B8A6),
    Color(0xFF8B5CF6),
  ];

  // ─── Helper: Load categories ──────────────────────────────────────
  Future<void> _loadCategories({bool forceRefresh = false}) async {
    final provider = Provider.of<CategoryProvider>(context, listen: false);
    await provider.loadCategories(
      forceRefresh: forceRefresh,
      includeArchived: _statusFilter == 'archived' || _statusFilter == 'all',
    );
  }

  // ─── Helper: Load products ──────────────────────────────────────
  Future<void> _loadProducts({bool forceRefresh = false}) async {
    final provider = Provider.of<ProductProvider>(context, listen: false);
    await provider.loadProducts(
      includeArchived: false, // only active products for category view
      forceRefresh: forceRefresh,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCategories(forceRefresh: false);
      _loadProducts(forceRefresh: false);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  // ─── Toggle expansion ──────────────────────────────────────────────
  void _toggleExpansion(String categoryId) {
    setState(() {
      _expandedCategoryId = (_expandedCategoryId == categoryId) ? null : categoryId;
    });
  }

  // ─── Form Dialog ────────────────────────────────────────────────
  void _showForm({Category? category}) {
    if (category != null) {
      _nameController.text = category.name;
      _descController.text = category.description ?? '';
      _editingId = category.id;
    } else {
      _nameController.clear();
      _descController.clear();
      _editingId = null;
    }

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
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
                _editingId != null ? PhosphorIcons.pencil : PhosphorIcons.plus,
                color: AppColors.primary,
                size: AppDimensions.iconMedium,
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            Text(
              _editingId != null ? 'Edit Category' : 'Add Category',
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
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Category Name',
                prefixIcon: const Icon(PhosphorIcons.folder, size: AppDimensions.iconMedium),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: AppColors.surfaceVariant,
                labelStyle: AppTypography.labelMedium.copyWith(color: AppColors.textSecondary),
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            TextField(
              controller: _descController,
              decoration: InputDecoration(
                labelText: 'Description (optional)',
                prefixIcon: const Icon(PhosphorIcons.textAlignLeft, size: AppDimensions.iconMedium),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: AppColors.surfaceVariant,
                labelStyle: AppTypography.labelMedium.copyWith(color: AppColors.textSecondary),
              ),
              maxLines: 2,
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
            onPressed: () async {
              final name = _nameController.text.trim();
              if (name.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Category name is required'), backgroundColor: AppColors.error),
                );
                return;
              }
              final provider = Provider.of<CategoryProvider>(context, listen: false);
              final productProvider = Provider.of<ProductProvider>(context, listen: false);
              try {
                if (_editingId != null) {
                  await provider.updateCategory(
                    Category(
                      id: _editingId!,
                      name: name,
                      description: _descController.text.trim().isNotEmpty
                          ? _descController.text.trim()
                          : null,
                      createdAt: DateTime.now(),
                    ),
                  );
                } else {
                  await provider.addCategory(
                    Category(
                      id: '',
                      name: name,
                      description: _descController.text.trim().isNotEmpty
                          ? _descController.text.trim()
                          : null,
                      createdAt: DateTime.now(),
                    ),
                  );
                }
                await _loadCategories(forceRefresh: true);
                await _loadProducts(forceRefresh: true);
                if (context.mounted) Navigator.pop(context);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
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
              textStyle: AppTypography.buttonText,
            ),
            child: Text(_editingId != null ? 'Update' : 'Create'),
          ),
        ],
      ),
    );
  }

  // ─── Confirmation Dialogs ──────────────────────────────────────
  void _confirmArchive(BuildContext context, String id, String name) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        title: Row(
          children: [
            const Icon(PhosphorIcons.archive, color: AppColors.warning),
            const SizedBox(width: AppDimensions.sm),
            Text('Archive Category', style: AppTypography.headingMedium.copyWith(fontSize: 18)),
          ],
        ),
        content: Text(
          'Archive "$name"? Products will remain but category will be hidden.',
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
              try {
                await Provider.of<CategoryProvider>(context, listen: false).archiveCategory(id);
                await _loadCategories(forceRefresh: true);
                await _loadProducts(forceRefresh: true);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Category archived successfully'), backgroundColor: AppColors.success),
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
            child: const Text('Archive'),
          ),
        ],
      ),
    );
  }

  void _confirmUnarchive(BuildContext context, String id, String name) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        title: Row(
          children: [
            const Icon(PhosphorIcons.archive, color: AppColors.success),
            const SizedBox(width: AppDimensions.sm),
            Text('Unarchive Category', style: AppTypography.headingMedium.copyWith(fontSize: 18)),
          ],
        ),
        content: Text(
          'Unarchive "$name"? It will become visible again.',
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
              try {
                await Provider.of<CategoryProvider>(context, listen: false).unarchiveCategory(id);
                await _loadCategories(forceRefresh: true);
                await _loadProducts(forceRefresh: true);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Category unarchived successfully'), backgroundColor: AppColors.success),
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
            style: TextButton.styleFrom(foregroundColor: AppColors.success),
            child: const Text('Unarchive'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, String id, String name) async {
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
            Text('Delete Category', style: AppTypography.headingMedium.copyWith(fontSize: 18)),
          ],
        ),
        content: Text(
          'Delete "$name"? This will not delete products.',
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
        await Provider.of<CategoryProvider>(context, listen: false).deleteCategory(id);
        await _loadCategories(forceRefresh: true);
        await _loadProducts(forceRefresh: true);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Category deleted'), backgroundColor: AppColors.success),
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
    final categoryProvider = Provider.of<CategoryProvider>(context);
    final productProvider = Provider.of<ProductProvider>(context);
    final allCategories = categoryProvider.categories;

    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < 600;
    final isMedium = screenWidth >= 600 && screenWidth < 900;
    final padding = AppDimensions.responsivePadding(context);
    final titleFontSize = isSmall ? 18.0 : (isMedium ? 20.0 : 24.0);

    // ─── Product count per category (only active products) ──────────
    final productCountMap = <String, int>{};
    final categoryProductsMap = <String, List<Product>>{};
    for (final product in productProvider.products) {
      if (product.isArchived) continue; // only active products
      final cat = product.category;
      if (cat != null && cat.isNotEmpty) {
        productCountMap[cat] = (productCountMap[cat] ?? 0) + 1;
        categoryProductsMap.putIfAbsent(cat, () => []).add(product);
      }
    }

    final query = _searchController.text.toLowerCase().trim();
    final filteredCategories = allCategories.where((cat) {
      // Status filter
      if (_statusFilter == 'active' && cat.isArchived) return false;
      if (_statusFilter == 'archived' && !cat.isArchived) return false;
      // Search filter
      final nameMatch = cat.name.toLowerCase().contains(query);
      final descMatch = cat.description?.toLowerCase().contains(query) ?? false;
      return nameMatch || descMatch;
    }).toList();

    final totalCategories = allCategories.length;
    final activeCategories = allCategories.where((c) => !c.isArchived).length;
    final totalProductsWithCategory = productCountMap.values.fold(0, (sum, count) => sum + count);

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
                    PhosphorIcons.folder,
                    size: isSmall ? AppDimensions.iconMedium : AppDimensions.iconLarge,
                    color: AppColors.textPrimary,
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Text(
                    'Categories',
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
                    onPressed: () async {
                      await _loadCategories(forceRefresh: true);
                      await _loadProducts(forceRefresh: true);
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
                    label: isSmall ? const Text('Add') : const Text('Add Category'),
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
                title: 'Total Categories',
                value: '$totalCategories',
                icon: PhosphorIcons.folder,
                color: AppColors.primary,
                isSmall: isSmall,
              ),
              _buildSummaryCard(
                title: 'Active Categories',
                value: '$activeCategories',
                icon: PhosphorIcons.folderOpen,
                color: AppColors.success,
                isSmall: isSmall,
              ),
              _buildSummaryCard(
                title: 'Products Categorized',
                value: '$totalProductsWithCategory',
                icon: PhosphorIcons.package,
                color: AppColors.info,
                isSmall: isSmall,
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.lg),

          // ─── Filter Bar (unified with Sales/Stock/Suppliers) ───────
          _buildFilterBar(isSmall),
          const SizedBox(height: AppDimensions.md),

          // ─── Category List ──────────────────────────────────────
          Expanded(
            child: categoryProvider.isLoading || productProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredCategories.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: () async {
                          await _loadCategories(forceRefresh: true);
                          await _loadProducts(forceRefresh: true);
                        },
                        color: AppColors.primary,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(vertical: AppDimensions.xs),
                          itemCount: filteredCategories.length,
                          itemBuilder: (context, index) {
                            final cat = filteredCategories[index];
                            final colorIndex = index % _categoryColors.length;
                            final color = _categoryColors[colorIndex];
                            final productCount = productCountMap[cat.name] ?? 0;
                            final productsInCat = categoryProductsMap[cat.name] ?? [];
                            final isArchived = cat.isArchived;
                            final isExpanded = _expandedCategoryId == cat.id;

                            return CategoryCard(
                              key: ValueKey(cat.id),
                              category: cat,
                              isExpanded: isExpanded,
                              onToggle: () => _toggleExpansion(cat.id),
                              products: productsInCat,
                              color: color,
                              productCount: productCount,
                              isArchived: isArchived,
                              onEdit: () => _showForm(category: cat),
                              onArchive: () => _confirmArchive(context, cat.id, cat.name),
                              onUnarchive: () => _confirmUnarchive(context, cat.id, cat.name),
                              onDelete: () => _confirmDelete(context, cat.id, cat.name),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  // ─── New Filter Bar (matches Sales/Stock/Suppliers style) ──────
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
                  hintText: isSmall ? 'Search...' : 'Search by name or description...',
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
                    setState(() {
                      _statusFilter = value;
                    });
                    _loadCategories(forceRefresh: true);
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
                _loadCategories(forceRefresh: true);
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
      title = 'No Categories';
      subtitle = 'Add your first category using the "Add Category" button.';
      icon = PhosphorIcons.folder;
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
      width: isSmall ? 150 : 200, // increased width to fit labels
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
                      overflow: TextOverflow.ellipsis,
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
}