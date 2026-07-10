// lib/screens/admin/tabs/categories_tab.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/models/category.dart';

// Theme
import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../theme/app_dimensions.dart';

// Models & Providers
import '../../../providers/category_provider.dart';
import '../../../providers/product_provider.dart';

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
  bool _showArchived = false;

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

  // ─── Helper: Load categories respecting the archived toggle ──────
  Future<void> _loadCategories({bool forceRefresh = false}) async {
    final provider = Provider.of<CategoryProvider>(context, listen: false);
    await provider.loadCategories(
      forceRefresh: forceRefresh,
      includeArchived: _showArchived,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCategories(forceRefresh: false);
      Provider.of<ProductProvider>(context, listen: false)
          .loadProducts(includeArchived: false, forceRefresh: false);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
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
                await productProvider.loadProducts(includeArchived: false, forceRefresh: true);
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
                await Provider.of<ProductProvider>(context, listen: false)
                    .loadProducts(includeArchived: false, forceRefresh: true);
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
                await Provider.of<ProductProvider>(context, listen: false)
                    .loadProducts(includeArchived: false, forceRefresh: true);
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
        await Provider.of<ProductProvider>(context, listen: false)
            .loadProducts(includeArchived: false, forceRefresh: true);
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
    final summaryCardFontSize = isSmall ? 14.0 : 18.0;

    // Product count per category
    final productCountMap = <String, int>{};
    for (final product in productProvider.products) {
      if (product.isArchived) continue;
      final cat = product.category;
      if (cat != null && cat.isNotEmpty) {
        productCountMap[cat] = (productCountMap[cat] ?? 0) + 1;
      }
    }

    final query = _searchController.text.toLowerCase();
    final filteredCategories = allCategories.where((cat) {
      if (!_showArchived && cat.isArchived) return false;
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
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppColors.primaryGradient,
                    ),
                    child: Icon(
                      PhosphorIcons.folder,
                      size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                      color: Colors.white,
                    ),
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
                      await productProvider.loadProducts(includeArchived: false, forceRefresh: true);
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

          // ─── Summary Cards ──────────────────────────────────────
          Wrap(
            spacing: AppDimensions.md,
            runSpacing: AppDimensions.md,
            children: [
              _buildSummaryCard(
                title: 'Total Categories',
                value: '$totalCategories',
                icon: PhosphorIcons.folder,
                gradient: AppColors.primaryGradient,
                isSmall: isSmall,
                fontSize: summaryCardFontSize,
              ),
              _buildSummaryCard(
                title: 'Active Categories',
                value: '$activeCategories',
                icon: PhosphorIcons.folderOpen,
                gradient: AppColors.successGradient,
                isSmall: isSmall,
                fontSize: summaryCardFontSize,
              ),
              _buildSummaryCard(
                title: 'Products Categorized',
                value: '$totalProductsWithCategory',
                icon: PhosphorIcons.package,
                gradient: AppColors.infoGradient,
                isSmall: isSmall,
                fontSize: summaryCardFontSize,
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.lg),

          // ─── Search & Archived Toggle ──────────────────────────
          Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                    border: Border.all(color: AppColors.border.withValues(alpha: 0.3)),
                  ),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: isSmall ? 'Search...' : 'Search by name or description...',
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
                        color: AppColors.textMuted,
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Row(
                children: [
                  Text(
                    _showArchived ? 'Show Archived' : 'Hide Archived',
                    style: AppTypography.labelMedium.copyWith(
                      fontSize: isSmall ? 11 : 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Switch(
                    value: _showArchived,
                    onChanged: (value) async {
                      setState(() {
                        _showArchived = value;
                      });
                      // Reload categories with the new archived flag
                      await _loadCategories(forceRefresh: true);
                    },
                    activeThumbColor: AppColors.primary,
                    activeTrackColor: AppColors.primary.withValues(alpha: 0.3),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.lg),

          // ─── Category List ──────────────────────────────────────
          Expanded(
            child: categoryProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredCategories.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: () async {
                          await _loadCategories(forceRefresh: true);
                          await productProvider.loadProducts(includeArchived: false, forceRefresh: true);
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
                            final isArchived = cat.isArchived;

                            return _buildCategoryCard(
                              cat,
                              color,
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

  // ─── Category Card ──────────────────────────────────────────────
  Widget _buildCategoryCard(
    Category cat,
    Color color,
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
            // Color indicator
            Container(
              width: isSmall ? 8 : 12,
              height: isSmall ? 8 : 12,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppDimensions.md),
            // Name and description
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cat.name,
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: isArchived ? FontWeight.w400 : FontWeight.w600,
                      color: isArchived ? AppColors.textMuted : AppColors.textPrimary,
                      fontSize: isSmall ? 13 : 14,
                      decoration: isArchived ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  if (cat.description != null && cat.description!.isNotEmpty)
                    Text(
                      cat.description!,
                      style: AppTypography.bodySmall.copyWith(
                        color: isArchived ? AppColors.textMuted : AppColors.textSecondary,
                        fontSize: isSmall ? 11 : 12,
                        decoration: isArchived ? TextDecoration.lineThrough : null,
                      ),
                      overflow: TextOverflow.ellipsis,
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
                  onPressed: () => _showForm(category: cat),
                  tooltip: 'Edit',
                  isSmall: isSmall,
                ),
                if (!isArchived)
                  _actionButton(
                    icon: PhosphorIcons.archive,
                    color: AppColors.textSecondary,
                    onPressed: () => _confirmArchive(context, cat.id, cat.name),
                    tooltip: 'Archive',
                    isSmall: isSmall,
                  )
                else
                  _actionButton(
                    icon: PhosphorIcons.archive,
                    color: AppColors.success,
                    onPressed: () => _confirmUnarchive(context, cat.id, cat.name),
                    tooltip: 'Unarchive',
                    isSmall: isSmall,
                  ),
                _actionButton(
                  icon: PhosphorIcons.trash,
                  color: AppColors.error,
                  onPressed: () => _confirmDelete(context, cat.id, cat.name),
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
    final isArchivedView = _showArchived;
    final hasSearch = _searchController.text.isNotEmpty;
    String title;
    String subtitle;
    IconData icon;
    if (isArchivedView) {
      title = 'No Archived Categories';
      subtitle = 'Archived categories will appear here.';
      icon = PhosphorIcons.archive;
    } else if (hasSearch) {
      title = 'No Results Found';
      subtitle = 'Try adjusting your search.';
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

  // ─── Summary Card ──────────────────────────────────────────────
  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Gradient gradient,
    required bool isSmall,
    required double fontSize,
  }) {
    return SizedBox(
      width: isSmall ? 160 : 200,
      child: Card(
        elevation: AppDimensions.elevationLow,
        shadowColor: AppColors.cardShadow.withValues(alpha: 0.06),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        child: Container(
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
          ),
          padding: const EdgeInsets.symmetric(
            vertical: AppDimensions.sm,
            horizontal: AppDimensions.sm,
          ),
          child: Row(
            children: [
              Icon(icon, size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium, color: Colors.white.withValues(alpha: 0.8)),
              const SizedBox(width: AppDimensions.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.labelMedium.copyWith(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: isSmall ? 10 : 12,
                    ),
                  ),
                  Text(
                    value,
                    style: AppTypography.headingSmall.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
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