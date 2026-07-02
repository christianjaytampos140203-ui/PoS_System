import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

// Theme
import '../../../models/category .dart';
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

  static const List<Color> _categoryColors = [
    Color(0xFF3B82F6), // Blue
    Color(0xFF8B5CF6), // Purple
    Color(0xFFF97316), // Orange
    Color(0xFF22C55E), // Green
    Color(0xFFEF4444), // Red
    Color(0xFFF59E0B), // Amber
    Color(0xFF06B6D4), // Cyan
    Color(0xFFEC4899), // Pink
    Color(0xFF14B8A6), // Teal
    Color(0xFF8B5CF6), // Indigo
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CategoryProvider>(context, listen: false).loadCategories();
      Provider.of<ProductProvider>(context, listen: false).loadProducts(includeArchived: false);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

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
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        title: Row(
          children: [
            Icon(
              _editingId != null ? PhosphorIcons.pencil : PhosphorIcons.plus,
              color: AppColors.primary,
              size: AppDimensions.iconMedium,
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
                fillColor: AppColors.borderLight,
                labelStyle: AppTypography.labelMedium,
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
                fillColor: AppColors.borderLight,
                labelStyle: AppTypography.labelMedium,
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
                  const SnackBar(content: Text('Category name is required')),
                );
                return;
              }
              final provider = Provider.of<CategoryProvider>(context, listen: false);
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
                Navigator.pop(context);
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
                );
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

  @override
  Widget build(BuildContext context) {
    final categoryProvider = Provider.of<CategoryProvider>(context);
    final productProvider = Provider.of<ProductProvider>(context);
    final categories = categoryProvider.categories;

    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < 600;
    final isMedium = screenWidth >= 600 && screenWidth < 900;
    final padding = isSmall ? AppDimensions.md : AppDimensions.lg;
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
    final filteredCategories = categories.where((cat) {
      final nameMatch = cat.name.toLowerCase().contains(query);
      final descMatch = cat.description?.toLowerCase().contains(query) ?? false;
      return nameMatch || descMatch;
    }).toList();

    final totalCategories = categories.length;
    final totalProductsWithCategory = productCountMap.values.fold(0, (sum, count) => sum + count);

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
                    PhosphorIcons.folder,
                    size: isSmall ? AppDimensions.iconMedium : AppDimensions.iconLarge,
                    color: AppColors.textPrimary.withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Text(
                    'Categories',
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
                      categoryProvider.loadCategories();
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

          // ─── Summary Cards ─────────────────────────────────────────────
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
                fontSize: summaryCardFontSize,
              ),
              _buildSummaryCard(
                title: 'Products Categorized',
                value: '$totalProductsWithCategory',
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
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: AppDimensions.lg),

          // ─── Table ────────────────────────────────────────────────────
          Expanded(
            child: categoryProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredCategories.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              PhosphorIcons.folder,
                              size: 80,
                              color: AppColors.textMuted.withValues(alpha: 0.3),
                            ),
                            const SizedBox(height: AppDimensions.md),
                            Text(
                              _searchController.text.isNotEmpty
                                  ? 'No categories match your search.'
                                  : 'No categories yet.',
                              style: AppTypography.headingSmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: AppDimensions.sm),
                            if (_searchController.text.isEmpty)
                              Text(
                                'Add your first category using the "Add Category" button.',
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
                          child: _buildCategoryTable(
                            filteredCategories,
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

  Widget _buildCategoryTable(
    List<Category> categories,
    Map<String, int> productCountMap,
    bool isSmall,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final minWidth = constraints.maxWidth > 0 ? constraints.maxWidth : 600.0;
        final fontSize = isSmall ? 11.0 : 13.0;
        final headerFontSize = isSmall ? 11.0 : 13.0;

        return SingleChildScrollView(
          scrollDirection: Axis.vertical,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: minWidth,
              child: Table(
                columnWidths: {
                  0: const FlexColumnWidth(0.3), // Color indicator
                  1: const FlexColumnWidth(1.5), // Name
                  2: const FlexColumnWidth(2.5), // Description
                  3: const FlexColumnWidth(0.8), // Products count
                  4: const FlexColumnWidth(1.0), // Created
                  5: const FlexColumnWidth(1.0), // Actions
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
                      _headerCell('Description', alignment: Alignment.centerLeft, fontSize: headerFontSize),
                      _headerCell('Products', alignment: Alignment.center, fontSize: headerFontSize),
                      _headerCell('Created', alignment: Alignment.centerLeft, fontSize: headerFontSize),
                      _headerCell('Actions', alignment: Alignment.center, fontSize: headerFontSize),
                    ],
                  ),
                  // Data rows
                  ...categories.asMap().entries.map((entry) {
                    final index = entry.key;
                    final cat = entry.value;
                    final isEven = index % 2 == 0;
                    final colorIndex = index % _categoryColors.length;
                    final color = _categoryColors[colorIndex];
                    final productCount = productCountMap[cat.name] ?? 0;

                    return TableRow(
                      decoration: BoxDecoration(
                        color: isEven ? AppColors.surface : const Color(0xFFF8FAFC),
                      ),
                      children: [
                        // Color indicator
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppDimensions.xs,
                            vertical: AppDimensions.xs,
                          ),
                          child: Center(
                            child: Container(
                              width: isSmall ? 8 : 12,
                              height: isSmall ? 8 : 12,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                        // Name
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
                            vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
                          ),
                          child: Text(
                            cat.name,
                            style: AppTypography.bodyMedium.copyWith(
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                              fontSize: fontSize,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Description
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
                            vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
                          ),
                          child: Text(
                            cat.description ?? '—',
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
                            '${cat.createdAt.day}/${cat.createdAt.month}/${cat.createdAt.year}',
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
                                onPressed: () => _showForm(category: cat),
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
                                      title: const Text('Delete Category'),
                                      content: Text(
                                        'Delete "${cat.name}"? This will not delete products.',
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
                                    await Provider.of<CategoryProvider>(
                                      context,
                                      listen: false,
                                    ).deleteCategory(cat.id);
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