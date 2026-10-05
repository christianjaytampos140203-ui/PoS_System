// lib/screens/cashier/cashier_dashboard.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/models/product.dart';
import 'package:retail_pos/screens/cashier/widgets/barcode_service.dart';
import 'package:retail_pos/screens/responsive/responsive_breakpoints.dart';
import 'package:retail_pos/screens/responsive/responsive_widgets.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../theme/app_dimensions.dart';
import '../../providers/auth_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/category_provider.dart';
import '../../services/status_service.dart';
import 'widgets/product_card.dart';
import 'widgets/cart_panel.dart';

class CashierDashboard extends StatefulWidget {
  const CashierDashboard({super.key});

  @override
  State<CashierDashboard> createState() => _CashierDashboardState();
}

class _CashierDashboardState extends State<CashierDashboard>
    with WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final FocusNode _keyboardFocusNode = FocusNode();
  final GlobalKey _searchFieldKey = GlobalKey();
  String _stockFilter = 'All';
  String? _selectedCategory;
  bool _isInitialized = false;

  // ─── Barcode input buffer ──────────────────────────────────────────
  final _BarcodeBuffer _barcodeBuffer = _BarcodeBuffer();
  Timer? _barcodeTimer;
  static const Duration _barcodeTimeout = Duration(milliseconds: 200);
  String _lastProcessedBarcode = '';
  DateTime _lastProcessedTime = DateTime.now();
  static const Duration _dedupeWindow = Duration(milliseconds: 200);

  // ─── Scanner mode toggle ──────────────────────────────────────────
  bool _isScannerMode = true;

  // ─── Processing lock ──────────────────────────────────────────────
  bool _processingBarcode = false;

  // ─── Cart full‑screen mode ────────────────────────────────────────
  bool _isCartFullScreen = false;

  void _toggleCartFullScreen() {
    setState(() {
      _isCartFullScreen = !_isCartFullScreen;
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _searchFocusNode.addListener(_onSearchFocusChanged);

    if (!_isInitialized) {
      _isInitialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Provider.of<ProductProvider>(context, listen: false)
            .loadProducts(forceRefresh: false);
        Provider.of<CategoryProvider>(context, listen: false)
            .loadCategories(forceRefresh: false);

        if (_isScannerMode) {
          _requestScannerFocus();
        }
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    _searchFocusNode.removeListener(_onSearchFocusChanged);
    _searchFocusNode.dispose();
    _keyboardFocusNode.dispose();
    _barcodeTimer?.cancel();
    super.dispose();
  }

  void _onSearchFocusChanged() {
    if (!_searchFocusNode.hasFocus && _isScannerMode) {
      _requestScannerFocus();
    }
  }

  void _requestScannerFocus() {
    if (!_isScannerMode) return;
    Future.delayed(const Duration(milliseconds: 50), () {
      if (mounted) {
        FocusScope.of(context).requestFocus(_keyboardFocusNode);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isScannerMode) {
      _requestScannerFocus();
    }
  }

  void _toggleScannerMode() {
    setState(() {
      _isScannerMode = !_isScannerMode;
      if (_isScannerMode) {
        _requestScannerFocus();
      } else {
        _keyboardFocusNode.unfocus();
        FocusScope.of(context).requestFocus(_searchFocusNode);
      }
    });
  }

  void _showCompactSnackbar(BuildContext context, String message,
      {bool isError = false}) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Center(
          child: Container(
            width: ResponsiveValue<double>(
              smallMobile: 120,
              largeMobile: 140,
              tablet: 150,
              smallDesktop: 150,
              desktop: 150,
              ultraWide: 160,
            ).resolve(context),
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.sm,
              vertical: AppDimensions.xxs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isError ? PhosphorIcons.warning : PhosphorIcons.checkCircle,
                  color: Colors.white,
                  size: AppDimensions.iconSmall,
                ),
                const SizedBox(width: AppDimensions.xs),
                Flexible(
                  child: Text(
                    message,
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.only(
            top: AppDimensions.xl3, left: AppDimensions.md, right: AppDimensions.md),
        padding: EdgeInsets.zero,
        backgroundColor:
            isError ? AppColors.error.withValues(alpha: 0.9) : AppColors.primary.withValues(alpha: 0.9),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            ResponsiveValue<double>(
              smallMobile: AppDimensions.radiusMedium,
              largeMobile: AppDimensions.radiusLarge,
              tablet: AppDimensions.radiusLarge,
              smallDesktop: AppDimensions.radiusLarge,
              desktop: AppDimensions.radiusLarge,
              ultraWide: AppDimensions.radiusXLarge,
            ).resolve(context),
          ),
        ),
        duration: const Duration(milliseconds: 600),
        elevation: AppDimensions.elevationNone,
      ),
    );
  }

  Future<void> _processBarcode(String rawValue) async {
    final trimmed = rawValue.trim();
    if (trimmed.isEmpty || _processingBarcode) return;

    final now = DateTime.now();
    if (trimmed == _lastProcessedBarcode &&
        now.difference(_lastProcessedTime) < _dedupeWindow) {
      return;
    }
    _lastProcessedBarcode = trimmed;
    _lastProcessedTime = now;

    _processingBarcode = true;

    try {
      final productProvider = Provider.of<ProductProvider>(context, listen: false);
      final cartProvider = Provider.of<CartProvider>(context, listen: false);

      final result = await BarcodeService.findProductWithFallback(
        trimmed,
        productProvider,
      );

      if (result.product != null) {
        BarcodeService.addToCart(result.product!, result.variant, cartProvider);
        final label = result.variant != null
            ? '${result.product!.name} (${result.variant!.variantName})'
            : result.product!.name;
        _showCompactSnackbar(context, '$label added');
      } else {
        _showCompactSnackbar(context, 'Product not found', isError: true);
      }
    } catch (e) {
      _showCompactSnackbar(context, 'Error: $e', isError: true);
    } finally {
      _processingBarcode = false;
      _barcodeBuffer.clear();
      _barcodeTimer?.cancel();
      _barcodeTimer = null;
    }

    if (_searchController.text == trimmed) {
      _searchController.clear();
    }

    if (_isScannerMode) {
      _requestScannerFocus();
    }
  }

  void _handleKeyEvent(KeyEvent event) {
    if (!_isScannerMode) return;
    if (event is! KeyDownEvent) return;

    if (event.logicalKey == LogicalKeyboardKey.enter) {
      _barcodeTimer?.cancel();
      _barcodeTimer = null;
      final barcode = _barcodeBuffer.finalise();
      if (barcode.isNotEmpty) {
        _processBarcode(barcode);
      }
      return;
    }

    final character = event.character;
    if (character != null && character.isNotEmpty) {
      final codeUnit = character.codeUnitAt(0);
      if (codeUnit >= 32 && codeUnit <= 126) {
        _barcodeBuffer.append(character);
        _barcodeTimer?.cancel();
        _barcodeTimer = Timer(_barcodeTimeout, () {
          final barcode = _barcodeBuffer.finalise();
          if (barcode.isNotEmpty) {
            _processBarcode(barcode);
          }
        });
      }
    }
  }

  void _onSearchChanged(String value) {
    final trimmed = value.trim();
    final bool looksLikeBarcode = trimmed.isNotEmpty &&
        RegExp(r'^[0-9]+$').hasMatch(trimmed) &&
        trimmed.length >= 5;

    if (!looksLikeBarcode) {
      Provider.of<ProductProvider>(context, listen: false)
          .searchProducts(value);
    }
  }

  void _onSubmitted(String value) {
    if (!_isScannerMode) {
      final trimmed = value.trim();
      if (trimmed.isNotEmpty) {
        Provider.of<ProductProvider>(context, listen: false)
            .searchProducts(trimmed);
      }
    }
  }

  bool get _hasActiveFilters {
    return _stockFilter != 'All' ||
        (_selectedCategory != null && _selectedCategory != 'All') ||
        _searchController.text.isNotEmpty;
  }

  int get _activeFilterCount {
    int count = 0;
    if (_stockFilter != 'All') count++;
    if (_selectedCategory != null && _selectedCategory != 'All') count++;
    if (_searchController.text.isNotEmpty) count++;
    return count;
  }

  void _clearAllFilters() {
    setState(() {
      _stockFilter = 'All';
      _selectedCategory = null;
      _searchController.clear();
    });
    Provider.of<ProductProvider>(context, listen: false).searchProducts('');
    if (_isScannerMode) {
      _requestScannerFocus();
    }
  }

  Future<void> _performLogout(AuthProvider authProvider) async {
    final userId = authProvider.user?.id;
    if (userId != null) {
      try {
        await StatusService().logSessionEnd(userId);
        debugPrint('✅ Logged session end for cashier $userId');
      } catch (e) {
        debugPrint('⚠️ Failed to log session end: $e');
      }
    }
    authProvider.logout();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final categoryProvider = Provider.of<CategoryProvider>(context);
    final screenType = ResponsiveBreakpoints.getScreenType(context);
    final isMobile = screenType == ScreenType.smallMobile ||
        screenType == ScreenType.largeMobile;
    final isDesktop = screenType == ScreenType.smallDesktop ||
        screenType == ScreenType.desktop ||
        screenType == ScreenType.ultraWide;

    // ─── Responsive grid parameters (fine‑tuned) ────────────────────
    final int crossAxisCount = ResponsiveValue<int>(
      smallMobile: 2,
      largeMobile: 2,      // better fit on larger phones
      tablet: 3,
      smallDesktop: 4,
      desktop: 5,
      ultraWide: 6,
    ).resolve(context);

    final double childAspectRatio = ResponsiveValue<double>(
      smallMobile: 0.80,
      largeMobile: 0.82,
      tablet: 0.85,
      smallDesktop: 0.88,
      desktop: 0.86,
      ultraWide: 0.84,
    ).resolve(context);

    final double spacing = ResponsiveValue<double>(
      smallMobile: AppDimensions.xs,
      largeMobile: AppDimensions.xs,
      tablet: AppDimensions.sm,
      smallDesktop: AppDimensions.sm,
      desktop: AppDimensions.md,
      ultraWide: AppDimensions.md,
    ).resolve(context);

    final categories = categoryProvider.categories.map((c) => c.name).toList();
    final allCategories = ['All', ...categories];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(isMobile, authProvider),
      body: KeyboardListener(
        focusNode: _keyboardFocusNode,
        onKeyEvent: _handleKeyEvent,
        child: _isCartFullScreen
            ? CartPanel(
                isFullScreen: true,
                onToggleFullScreen: _toggleCartFullScreen,
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: isDesktop ? 2 : 1,
                    child: Container(
                      color: AppColors.background,
                      child: ResponsivePadding(
                        smallMobile: const EdgeInsets.all(AppDimensions.sm),
                        largeMobile: const EdgeInsets.all(AppDimensions.sm),
                        tablet: const EdgeInsets.all(AppDimensions.md),
                        smallDesktop: const EdgeInsets.all(AppDimensions.md),
                        desktop: const EdgeInsets.all(AppDimensions.lg),
                        ultraWide: const EdgeInsets.all(AppDimensions.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // ─── Search & Scanner toggle ──────────
                            _buildSearchAndFilters(isMobile),
                            const SizedBox(height: AppDimensions.sm),
                            // ─── Quick filters ──────────────────────
                            _buildQuickFilters(isMobile),
                            const SizedBox(height: AppDimensions.xs),
                            // ─── Category filters ──────────────────
                            _buildCategoryFilters(allCategories, isMobile),
                            const SizedBox(height: AppDimensions.xs),
                            // ─── Active filters indicator ──────────
                            _buildActiveFiltersIndicator(isMobile),
                            // ─── Product grid ──────────────────────
                            Expanded(
                              child: Consumer3<ProductProvider, CartProvider,
                                  CategoryProvider>(
                                builder: (context, productProvider, cartProvider,
                                    categoryProvider, child) {
                                  final allProducts = productProvider.products;
                                  final products = _applyFilters(allProducts);

                                  if (productProvider.isLoading) {
                                    return const Center(
                                        child: CircularProgressIndicator());
                                  }
                                  if (products.isEmpty) {
                                    return _buildEmptyState(isMobile);
                                  }

                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(
                                            bottom: AppDimensions.xs),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              '${products.length} product${products.length > 1 ? 's' : ''}',
                                              style: AppTypography.caption
                                                  .copyWith(
                                                color: AppColors.textMuted,
                                                fontSize: ResponsiveValue<
                                                    double>(
                                                  smallMobile: 10,
                                                  largeMobile: 10,
                                                  tablet: 11,
                                                  smallDesktop: 11,
                                                  desktop: 11,
                                                  ultraWide: 12,
                                                ).resolve(context),
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            if (!isMobile)
                                              Text(
                                                '${cartProvider.itemCount} in cart',
                                                style: AppTypography.caption
                                                    .copyWith(
                                                  color: AppColors.primary,
                                                  fontSize: ResponsiveValue<
                                                      double>(
                                                    smallMobile: 10,
                                                    largeMobile: 10,
                                                    tablet: 10,
                                                    smallDesktop: 10,
                                                    desktop: 10,
                                                    ultraWide: 11,
                                                  ).resolve(context),
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      Expanded(
                                        child: GridView.builder(
                                          key: const PageStorageKey(
                                              'product_grid'),
                                          padding: const EdgeInsets.only(
                                              bottom: AppDimensions.xs),
                                          gridDelegate:
                                              SliverGridDelegateWithFixedCrossAxisCount(
                                            crossAxisCount: crossAxisCount,
                                            crossAxisSpacing: spacing,
                                            mainAxisSpacing: spacing,
                                            childAspectRatio: childAspectRatio,
                                          ),
                                          itemCount: products.length,
                                          itemBuilder: (context, index) {
                                            final product = products[index];
                                            int reserved = 0;
                                            for (final item
                                                in cartProvider.items) {
                                              if (item.product.id ==
                                                  product.id) {
                                                reserved += item.quantity;
                                              }
                                            }
                                            final availableStock =
                                                product.totalStock - reserved;
                                            return ProductCard(
                                              product: product,
                                              availableStock: availableStock,
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (isDesktop)
                    Container(
                      width: ResponsiveValue<double>(
                        smallMobile: double.infinity,
                        largeMobile: double.infinity,
                        tablet: AppDimensions.cartPanelWidthTablet,
                        smallDesktop: AppDimensions.cartPanelWidthDesktop,
                        desktop: AppDimensions.cartPanelWidthDesktop,
                        ultraWide: AppDimensions.cartPanelWidthDesktop + 40,
                      ).resolve(context),
                      child: CartPanel(
                        isFullScreen: false,
                        onToggleFullScreen: _toggleCartFullScreen,
                      ),
                    )
                  else
                    Container(),
                ],
              ),
      ),
      floatingActionButton: !isDesktop
          ? Consumer<CartProvider>(
              builder: (context, cartProvider, child) {
                final itemCount = cartProvider.itemCount;
                return Stack(
                  children: [
                    FloatingActionButton(
                      onPressed: () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (_) => Container(
                            height: MediaQuery.of(context).size.height * 0.8,
                            decoration: const BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(
                                      AppDimensions.radiusLarge)),
                            ),
                            child: CartPanel(
                              isFullScreen: false,
                              onToggleFullScreen: () {
                                Navigator.pop(context);
                                _toggleCartFullScreen();
                              },
                            ),
                          ),
                        );
                      },
                      backgroundColor: AppColors.primary,
                      elevation: AppDimensions.elevationMedium,
                      child: Icon(PhosphorIcons.shoppingCart,
                          color: Colors.white,
                          size: ResponsiveValue<double>(
                            smallMobile: AppDimensions.iconMedium,
                            largeMobile: AppDimensions.iconMedium,
                            tablet: AppDimensions.iconLarge,
                            smallDesktop: AppDimensions.iconLarge,
                            desktop: AppDimensions.iconLarge,
                            ultraWide: AppDimensions.iconXLarge,
                          ).resolve(context)),
                    ),
                    if (itemCount > 0)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          padding: const EdgeInsets.all(AppDimensions.xxs),
                          decoration: const BoxDecoration(
                            color: AppColors.error,
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                              minWidth: 20, minHeight: 20),
                          child: Center(
                            child: Text(
                              '$itemCount',
                              style: AppTypography.labelSmall.copyWith(
                                fontSize: ResponsiveValue<double>(
                                  smallMobile: 9,
                                  largeMobile: 10,
                                  tablet: 10,
                                  smallDesktop: 10,
                                  desktop: 10,
                                  ultraWide: 11,
                                ).resolve(context),
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            )
          : null,
    );
  }

  // ─── AppBar ──────────────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar(bool isMobile, AuthProvider authProvider) {
    final double iconSize = ResponsiveValue<double>(
      smallMobile: AppDimensions.iconSmall,
      largeMobile: AppDimensions.iconSmall,
      tablet: AppDimensions.iconMedium,
      smallDesktop: AppDimensions.iconMedium,
      desktop: AppDimensions.iconMedium,
      ultraWide: AppDimensions.iconMedium,
    ).resolve(context);

    final double titleFontSize = ResponsiveValue<double>(
      smallMobile: 18,
      largeMobile: 20,
      tablet: 22,
      smallDesktop: 22,
      desktop: 22,
      ultraWide: 24,
    ).resolve(context);

    return AppBar(
      backgroundColor: AppColors.surface,
      elevation: 0,
      toolbarHeight: AppDimensions.appBarHeight,
      title: Row(
        children: [
          if (!isMobile)
            Padding(
              padding: const EdgeInsets.only(right: AppDimensions.sm),
              child: Icon(
                PhosphorIcons.storefront,
                color: AppColors.primary,
                size: AppDimensions.iconMedium,
              ),
            ),
          Text(
            'Cashier',
            style: AppTypography.headingMedium.copyWith(
              fontSize: titleFontSize,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: Icon(
            PhosphorIcons.arrowsClockwise,
            size: iconSize,
            color: AppColors.textSecondary,
          ),
          onPressed: () {
            Provider.of<ProductProvider>(context, listen: false)
                .loadProducts(forceRefresh: true);
            _showCompactSnackbar(context, 'Products refreshed');
            if (_isScannerMode) {
              _requestScannerFocus();
            }
          },
          tooltip: 'Refresh products',
        ),
        // ─── Vertical divider ──────────────────────────────────────
        Container(
          width: 1,
          height: 28,
          color: AppColors.border.withValues(alpha: 0.4),
          margin: const EdgeInsets.symmetric(horizontal: AppDimensions.xs),
        ),
        IconButton(
          icon: Icon(
            PhosphorIcons.signOut,
            size: iconSize,
            color: AppColors.textSecondary,
          ),
          onPressed: () => _performLogout(authProvider),
          tooltip: 'Logout',
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          height: 1,
          color: AppColors.border.withValues(alpha: 0.15),
        ),
      ),
    );
  }

  // ─── Search & Filters with integrated scanner toggle ──────────────
  Widget _buildSearchAndFilters(bool isMobile) {
    final double fontSize = ResponsiveValue<double>(
      smallMobile: 13,
      largeMobile: 14,
      tablet: 15,
      smallDesktop: 15,
      desktop: 15,
      ultraWide: 16,
    ).resolve(context);

    final double verticalPadding = ResponsiveValue<double>(
      smallMobile: AppDimensions.sm,
      largeMobile: AppDimensions.sm,
      tablet: AppDimensions.md,
      smallDesktop: AppDimensions.md,
      desktop: AppDimensions.md,
      ultraWide: AppDimensions.md,
    ).resolve(context);

    return Container(
      key: _searchFieldKey,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(
          ResponsiveValue<double>(
            smallMobile: AppDimensions.radiusMedium,
            largeMobile: AppDimensions.radiusMedium,
            tablet: AppDimensions.radiusMedium,
            smallDesktop: AppDimensions.radiusMedium,
            desktop: AppDimensions.radiusMedium,
            ultraWide: AppDimensions.radiusMedium,
          ).resolve(context),
        ),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          // ─── Scanner toggle (Segmented control) ──────────────────
          _buildScannerToggle(isMobile),
          const SizedBox(width: AppDimensions.xs),
          // ─── Search text field ────────────────────────────────────
          Expanded(
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocusNode,
              autofocus: true,
              decoration: InputDecoration(
                hintText: isMobile ? 'Search...' : 'Search products...',
                prefixIcon: Icon(
                  PhosphorIcons.magnifyingGlass,
                  color: AppColors.textMuted,
                  size: ResponsiveValue<double>(
                    smallMobile: AppDimensions.iconSmall,
                    largeMobile: AppDimensions.iconSmall,
                    tablet: AppDimensions.iconMedium,
                    smallDesktop: AppDimensions.iconMedium,
                    desktop: AppDimensions.iconMedium,
                    ultraWide: AppDimensions.iconMedium,
                  ).resolve(context),
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          PhosphorIcons.x,
                          size: ResponsiveValue<double>(
                            smallMobile: AppDimensions.iconSmall,
                            largeMobile: AppDimensions.iconSmall,
                            tablet: AppDimensions.iconMedium,
                            smallDesktop: AppDimensions.iconMedium,
                            desktop: AppDimensions.iconMedium,
                            ultraWide: AppDimensions.iconMedium,
                          ).resolve(context),
                          color: AppColors.textMuted,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          Provider.of<ProductProvider>(context, listen: false)
                              .searchProducts('');
                          if (_isScannerMode) {
                            _requestScannerFocus();
                          }
                        },
                        splashRadius: 20,
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: ResponsiveValue<double>(
                    smallMobile: AppDimensions.sm,
                    largeMobile: AppDimensions.md,
                    tablet: AppDimensions.md,
                    smallDesktop: AppDimensions.md,
                    desktop: AppDimensions.md,
                    ultraWide: AppDimensions.lg,
                  ).resolve(context),
                  vertical: verticalPadding,
                ),
                hintStyle: AppTypography.bodyMedium.copyWith(
                  fontSize: fontSize,
                  color: AppColors.textMuted,
                ),
              ),
              onChanged: _onSearchChanged,
              onSubmitted: _onSubmitted,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Custom scanner toggle widget ──────────────────────────────────
  Widget _buildScannerToggle(bool isMobile) {
    final double height = ResponsiveValue<double>(
      smallMobile: 30,
      largeMobile: 32,
      tablet: 34,
      smallDesktop: 34,
      desktop: 34,
      ultraWide: 36,
    ).resolve(context);

    final double iconSize = ResponsiveValue<double>(
      smallMobile: 13,
      largeMobile: 14,
      tablet: 14,
      smallDesktop: 14,
      desktop: 14,
      ultraWide: 15,
    ).resolve(context);

    final double fontSize = ResponsiveValue<double>(
      smallMobile: 10,
      largeMobile: 11,
      tablet: 11,
      smallDesktop: 11,
      desktop: 11,
      ultraWide: 12,
    ).resolve(context);

    final EdgeInsets padding = EdgeInsets.symmetric(
      horizontal: ResponsiveValue<double>(
        smallMobile: AppDimensions.xs,
        largeMobile: AppDimensions.xs,
        tablet: AppDimensions.xs,
        smallDesktop: AppDimensions.xs,
        desktop: AppDimensions.xs,
        ultraWide: AppDimensions.xs,
      ).resolve(context),
    );

    return Padding(
      padding: padding,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
          border: Border.all(
            color: AppColors.border.withValues(alpha: 0.15),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ToggleSegment(
              isActive: _isScannerMode,
              icon: PhosphorIcons.barcode,
              label: 'Scan',
              height: height,
              iconSize: iconSize,
              fontSize: fontSize,
              onTap: () {
                if (!_isScannerMode) _toggleScannerMode();
              },
            ),
            _ToggleSegment(
              isActive: !_isScannerMode,
              icon: PhosphorIcons.magnifyingGlass,
              label: 'Search',
              height: height,
              iconSize: iconSize,
              fontSize: fontSize,
              onTap: () {
                if (_isScannerMode) _toggleScannerMode();
              },
            ),
          ],
        ),
      ),
    );
  }

  // ─── Quick Filters ──────────────────────────────────────────────────
  Widget _buildQuickFilters(bool isMobile) {
    final filters = ['All', 'Low Stock', 'Out of Stock'];
    final double fontSize = ResponsiveValue<double>(
      smallMobile: 10,
      largeMobile: 11,
      tablet: 12,
      smallDesktop: 12,
      desktop: 12,
      ultraWide: 13,
    ).resolve(context);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppDimensions.xxs),
      child: Wrap(
        spacing: ResponsiveValue<double>(
          smallMobile: AppDimensions.xs,
          largeMobile: AppDimensions.xs,
          tablet: AppDimensions.sm,
          smallDesktop: AppDimensions.sm,
          desktop: AppDimensions.sm,
          ultraWide: AppDimensions.sm,
        ).resolve(context),
        runSpacing: ResponsiveValue<double>(
          smallMobile: AppDimensions.xs,
          largeMobile: AppDimensions.xs,
          tablet: AppDimensions.sm,
          smallDesktop: AppDimensions.sm,
          desktop: AppDimensions.sm,
          ultraWide: AppDimensions.sm,
        ).resolve(context),
        children: filters.map((label) {
          final isSelected = _stockFilter == label;
          return FilterChip(
            label: Text(
              label,
              style: AppTypography.labelMedium.copyWith(
                fontSize: fontSize,
                color: isSelected ? Colors.white : AppColors.textSecondary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            selected: isSelected,
            onSelected: (selected) {
              setState(() {
                _stockFilter = selected ? label : 'All';
              });
            },
            showCheckmark: false,
            backgroundColor: AppColors.surfaceAlt,
            selectedColor: AppColors.primary,
            side: BorderSide(
              color: isSelected
                  ? Colors.transparent
                  : AppColors.border.withValues(alpha: 0.5),
              width: 1,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: ResponsiveValue<double>(
                smallMobile: AppDimensions.xs,
                largeMobile: AppDimensions.sm,
                tablet: AppDimensions.sm,
                smallDesktop: AppDimensions.sm,
                desktop: AppDimensions.sm,
                ultraWide: AppDimensions.sm,
              ).resolve(context),
              vertical: AppDimensions.xs,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(
                ResponsiveValue<double>(
                  smallMobile: AppDimensions.radiusSmall,
                  largeMobile: AppDimensions.radiusSmall,
                  tablet: AppDimensions.radiusMedium,
                  smallDesktop: AppDimensions.radiusMedium,
                  desktop: AppDimensions.radiusMedium,
                  ultraWide: AppDimensions.radiusMedium,
                ).resolve(context),
              ),
            ),
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.padded,
          );
        }).toList(),
      ),
    );
  }

  // ─── Category Filters ──────────────────────────────────────────────
  Widget _buildCategoryFilters(List<String> categories, bool isMobile) {
    if (categories.length <= 1) return const SizedBox.shrink();

    final double fontSize = ResponsiveValue<double>(
      smallMobile: 10,
      largeMobile: 11,
      tablet: 12,
      smallDesktop: 12,
      desktop: 12,
      ultraWide: 13,
    ).resolve(context);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: categories.map((category) {
          final isSelected = _selectedCategory == category;
          return Padding(
            padding: const EdgeInsets.only(right: AppDimensions.xs),
            child: FilterChip(
              label: Text(
                category,
                style: AppTypography.labelMedium.copyWith(
                  fontSize: fontSize,
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  _selectedCategory = selected ? category : null;
                  if (!selected) _selectedCategory = 'All';
                  if (_selectedCategory == 'All') _selectedCategory = null;
                });
              },
              showCheckmark: false,
              backgroundColor: AppColors.surfaceAlt,
              selectedColor: AppColors.primary,
              side: BorderSide(
                color: isSelected
                    ? Colors.transparent
                    : AppColors.border.withValues(alpha: 0.5),
                width: 1,
              ),
              padding: EdgeInsets.symmetric(
                horizontal: ResponsiveValue<double>(
                  smallMobile: AppDimensions.xs,
                  largeMobile: AppDimensions.sm,
                  tablet: AppDimensions.sm,
                  smallDesktop: AppDimensions.sm,
                  desktop: AppDimensions.sm,
                  ultraWide: AppDimensions.sm,
                ).resolve(context),
                vertical: AppDimensions.xs,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  ResponsiveValue<double>(
                    smallMobile: AppDimensions.radiusSmall,
                    largeMobile: AppDimensions.radiusSmall,
                    tablet: AppDimensions.radiusMedium,
                    smallDesktop: AppDimensions.radiusMedium,
                    desktop: AppDimensions.radiusMedium,
                    ultraWide: AppDimensions.radiusMedium,
                  ).resolve(context),
                ),
              ),
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.padded,
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─── Active Filters Indicator ──────────────────────────────────────
  Widget _buildActiveFiltersIndicator(bool isMobile) {
    if (!_hasActiveFilters) return const SizedBox.shrink();
    final double fontSize = ResponsiveValue<double>(
      smallMobile: 10,
      largeMobile: 10,
      tablet: 11,
      smallDesktop: 11,
      desktop: 11,
      ultraWide: 12,
    ).resolve(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$_activeFilterCount filter${_activeFilterCount > 1 ? 's' : ''} active',
            style: AppTypography.caption.copyWith(
              fontSize: fontSize,
              color: AppColors.primary,
              fontWeight: FontWeight.w500,
            ),
          ),
          TextButton.icon(
            onPressed: _clearAllFilters,
            icon: Icon(
              PhosphorIcons.xCircle,
              size: ResponsiveValue<double>(
                smallMobile: AppDimensions.iconXSmall,
                largeMobile: AppDimensions.iconSmall,
                tablet: AppDimensions.iconSmall,
                smallDesktop: AppDimensions.iconSmall,
                desktop: AppDimensions.iconSmall,
                ultraWide: AppDimensions.iconSmall,
              ).resolve(context),
              color: AppColors.error,
            ),
            label: Text(
              'Clear All',
              style: AppTypography.labelMedium.copyWith(
                fontSize: fontSize,
                color: AppColors.error,
                fontWeight: FontWeight.w500,
              ),
            ),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.xs, vertical: AppDimensions.xxs),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Empty State ────────────────────────────────────────────────────
  Widget _buildEmptyState(bool isMobile) {
    final double iconSize = ResponsiveValue<double>(
      smallMobile: 48,
      largeMobile: 56,
      tablet: 64,
      smallDesktop: 64,
      desktop: 64,
      ultraWide: 72,
    ).resolve(context);

    final double titleFontSize = ResponsiveValue<double>(
      smallMobile: 16,
      largeMobile: 17,
      tablet: 18,
      smallDesktop: 18,
      desktop: 18,
      ultraWide: 20,
    ).resolve(context);

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(AppDimensions.lg),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Icon(
              PhosphorIcons.package,
              size: iconSize,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: AppDimensions.md),
          Text(
            'No products available',
            style: AppTypography.headingMedium.copyWith(
              fontSize: titleFontSize,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          Text(
            'Try adjusting your search or filters.',
            style: AppTypography.bodyMedium.copyWith(
              fontSize: ResponsiveValue<double>(
                smallMobile: 13,
                largeMobile: 14,
                tablet: 14,
                smallDesktop: 14,
                desktop: 14,
                ultraWide: 15,
              ).resolve(context),
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Filter Logic ───────────────────────────────────────────────────
  List<Product> _applyFilters(List<Product> products) {
    var filtered = products;

    if (_stockFilter == 'Low Stock') {
      filtered = filtered.where((p) => p.isLowStock && !p.isArchived).toList();
    } else if (_stockFilter == 'Out of Stock') {
      filtered = filtered.where((p) => p.totalStock <= 0 && !p.isArchived).toList();
    } else {
      filtered = filtered.where((p) => !p.isArchived).toList();
    }

    if (_selectedCategory != null && _selectedCategory != 'All') {
      filtered = filtered.where((p) => p.category == _selectedCategory).toList();
    }

    return filtered;
  }
}

// ─── Helper class for barcode buffering ──────────────────────────────
class _BarcodeBuffer {
  final StringBuffer _buffer = StringBuffer();

  void append(String char) {
    _buffer.write(char);
  }

  String finalise() {
    final result = _buffer.toString().trim();
    _buffer.clear();
    return result;
  }

  void clear() {
    _buffer.clear();
  }
}

// ─── Custom toggle segment widget ─────────────────────────────────────
class _ToggleSegment extends StatefulWidget {
  final bool isActive;
  final IconData icon;
  final String label;
  final double height;
  final double iconSize;
  final double fontSize;
  final VoidCallback onTap;

  const _ToggleSegment({
    required this.isActive,
    required this.icon,
    required this.label,
    required this.height,
    required this.iconSize,
    required this.fontSize,
    required this.onTap,
  });

  @override
  State<_ToggleSegment> createState() => _ToggleSegmentState();
}

class _ToggleSegmentState extends State<_ToggleSegment> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeInOut,
          height: widget.height,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: widget.isActive
                ? AppColors.primary
                : _isHovered
                    ? AppColors.primary.withValues(alpha: 0.08)
                    : Colors.transparent,
            borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
            boxShadow: widget.isActive
                ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    )
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.icon,
                size: widget.iconSize,
                color: widget.isActive
                    ? Colors.white
                    : _isHovered
                        ? AppColors.primary
                        : AppColors.textSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                widget.label,
                style: AppTypography.labelSmall.copyWith(
                  fontSize: widget.fontSize,
                  fontWeight: widget.isActive ? FontWeight.w600 : FontWeight.w500,
                  color: widget.isActive
                      ? Colors.white
                      : _isHovered
                          ? AppColors.primary
                          : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}