// lib/screens/admin/admin_dashboard.dart
import 'dart:async';
import 'dart:html' as html;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

// Project imports
import 'package:retail_pos/screens/admin/search_result_page.dart';
import 'package:retail_pos/screens/admin/widgets/notification_bell.dart';
import 'package:retail_pos/screens/responsive/responsive_breakpoints.dart';
import 'package:retail_pos/screens/responsive/responsive_widgets.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_typography.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/providers/auth_provider.dart';
import 'package:retail_pos/providers/notification_provider.dart';
import 'package:retail_pos/providers/search_provider.dart';
import 'package:retail_pos/services/notification_stream_service.dart';
import 'package:retail_pos/services/status_service.dart';
import 'package:retail_pos/services/stock_movement_service.dart';
import 'package:retail_pos/widgets/global_search_bar.dart';

// Tabs
import 'tabs/OVERVIEW/overview_tab.dart';
import 'tabs/PRODUCT/products_tab.dart';
import 'tabs/CATEGORIES/categories_tab.dart';
import 'tabs/SUPPLIERS/supplier_tab.dart';
import 'tabs/STOCK_MOVEMENT/stock_movement_tab.dart';
import 'tabs/SALES/sales_tab.dart';
import 'tabs/USER/users_tab.dart';
import 'tabs/CASHIER_STATUS/cashier_status_tab.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with WidgetsBindingObserver {
  int _selectedIndex = 0;
  final NotificationStreamService _notifService = NotificationStreamService();
  StreamSubscription? _popStateSubscription;

  int _onlineCashierCount = 0;
  Timer? _onlineTimer;
  final StatusService _statusService = StatusService();

  final GlobalKey<StockMovementsTabState> _stockTabKey =
      GlobalKey<StockMovementsTabState>();
  final GlobalKey<ProductsTabState> _productsTabKey =
      GlobalKey<ProductsTabState>();

  bool _isSidebarCollapsed = false;

  late final List<Widget> _tabs = [
    const OverviewTab(),
    ProductsTab(key: _productsTabKey),
    const CategoriesTab(),
    const SuppliersTab(),
    StockMovementsTab(key: _stockTabKey),
    const SalesTab(),
    const UsersTab(),
    const CashierStatusTab(),
  ];

  // Navigation items with a 'section' property for grouping
  final List<Map<String, dynamic>> _navItems = const [
    {
      'icon': PhosphorIcons.house,
      'selectedIcon': PhosphorIconsFill.house,
      'label': 'Overview',
      'index': 0,
      'section': 'main'
    },
    {
      'icon': PhosphorIcons.package,
      'selectedIcon': PhosphorIconsFill.package,
      'label': 'Products',
      'index': 1,
      'section': 'main'
    },
    {
      'icon': PhosphorIcons.folder,
      'selectedIcon': PhosphorIconsFill.folder,
      'label': 'Categories',
      'index': 2,
      'section': 'main'
    },
    {
      'icon': PhosphorIcons.truck,
      'selectedIcon': PhosphorIconsFill.truck,
      'label': 'Suppliers',
      'index': 3,
      'section': 'main'
    },
    {
      'icon': PhosphorIcons.clock,
      'selectedIcon': PhosphorIconsFill.clock,
      'label': 'Stock',
      'index': 4,
      'badgeKey': 'Stock',
      'section': 'main'
    },
    {
      'icon': PhosphorIcons.receipt,
      'selectedIcon': PhosphorIconsFill.receipt,
      'label': 'Sales',
      'index': 5,
      'badgeKey': 'Sales',
      'section': 'main'
    },
    {
      'icon': PhosphorIcons.users,
      'selectedIcon': PhosphorIconsFill.users,
      'label': 'Users',
      'index': 6,
      'section': 'account'
    },
    {
      'icon': PhosphorIcons.userList,
      'selectedIcon': PhosphorIconsFill.userList,
      'label': 'Cashiers',
      'index': 7,
      'section': 'account'
    },
  ];

  final Map<int, String> _tabPaths = {
    0: 'overview',
    1: 'products',
    2: 'categories',
    3: 'suppliers',
    4: 'stock',
    5: 'sales',
    6: 'users',
    7: 'cashiers',
  };

  int _getTabIndexFromPath(String? path) {
    if (path == null || path.isEmpty || path == '/') return 0;
    final segments = path.split('/');
    final last = segments.last.toLowerCase();
    for (final entry in _tabPaths.entries) {
      if (entry.value == last) return entry.key;
    }
    return 0;
  }

  void _updateUrl(int index) {
    final path = _tabPaths[index] ?? 'overview';
    final newUrl = '${html.window.location.origin}/$path';
    html.window.history.pushState(null, '', newUrl);
  }

  void _onPopState(_) {
    final newIndex = _getTabIndexFromPath(html.window.location.pathname);
    if (newIndex != _selectedIndex) {
      setState(() {
        _selectedIndex = newIndex;
        _onTabSelected();
      });
    }
  }

  Future<void> _updateOnlineCashiers() async {
    try {
      final statuses = await _statusService.fetchCashierStatus();
      final activeCount = statuses.where((s) => s.isActive).length;
      if (mounted && _onlineCashierCount != activeCount) {
        setState(() {
          _onlineCashierCount = activeCount;
        });
      }
    } catch (e) {
      // silent
    }
  }

  Future<void> _refreshStockBadge() async {
    try {
      final notificationProvider = context.read<NotificationProvider>();
      final movementService = StockMovementService(notificationProvider);
      await movementService.refreshBadgeForCurrentUser();
    } catch (e) {
      // silent
    }
  }

  void _navigateToSearchResults() {
    final query = context.read<SearchProvider>().query;
    if (query.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SearchResultsPage(initialQuery: query),
        ),
      );
    }
  }

  void _showMobileSearchDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        contentPadding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        content: Container(
          padding: const EdgeInsets.all(AppDimensions.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GlobalSearchBar(
                onNavigateToResults: () {
                  Navigator.pop(context);
                  _navigateToSearchResults();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _selectedIndex = _getTabIndexFromPath(html.window.location.pathname);
    _popStateSubscription = html.window.onPopState.listen(_onPopState);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        final userId = context.read<AuthProvider>().user?.id;
        if (userId != null) {
          _notifService.init(userId);
        }
      } catch (e) {
        // silent
      }

      _updateOnlineCashiers();
      _onlineTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        _updateOnlineCashiers();
      });

      _onTabSelected();
      _refreshStockBadge();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _popStateSubscription?.cancel();
    _notifService.dispose();
    _onlineTimer?.cancel();
    super.dispose();
  }

  void _onTabSelected() {
    if (_selectedIndex == 4) {
      _stockTabKey.currentState?.onTabSelected();
    }
    if (_selectedIndex == 1) {
      _productsTabKey.currentState?.refreshProducts();
    }
  }

  void _onNavItemTap(int index, String? badgeKey) {
    if (badgeKey != null) {
      context.read<NotificationProvider>().reset(badgeKey);
    }
    setState(() {
      _selectedIndex = index;
      _updateUrl(index);
      _onTabSelected();
    });
  }

  void _toggleSidebar() {
    setState(() {
      _isSidebarCollapsed = !_isSidebarCollapsed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenType = ResponsiveBreakpoints.getScreenType(context);
    final isMobile = screenType == ScreenType.smallMobile ||
        screenType == ScreenType.largeMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isMobile ? _buildMobileAppBar() : null,
      body: isMobile
          ? Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              child: IndexedStack(
                index: _selectedIndex,
                children: _tabs,
              ),
            )
          : Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 0, 0),
                    child: _Sidebar(
                      selectedIndex: _selectedIndex,
                      navItems: _navItems,
                      onItemTap: _onNavItemTap,
                      authProvider: context.read<AuthProvider>(),
                      notificationProvider:
                          context.watch<NotificationProvider>(),
                      screenType: screenType,
                      isCollapsed: _isSidebarCollapsed,
                      onToggle: _toggleSidebar,
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      child: Column(
                        children: [
                          _DashboardHeader(
                            onNavigateToSearchResults:
                                _navigateToSearchResults,
                            onlineCashierCount: _onlineCashierCount,
                            notifService: _notifService,
                          ),
                          const SizedBox(height: 12),
                          Expanded(
                            child: IndexedStack(
                              index: _selectedIndex,
                              children: _tabs,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
      bottomNavigationBar: isMobile
          ? _MobileBottomNav(
              selectedIndex: _selectedIndex,
              navItems: _navItems,
              onItemTap: _onNavItemTap,
              notificationProvider: context.watch<NotificationProvider>(),
            )
          : null,
    );
  }

  PreferredSizeWidget _buildMobileAppBar() {
    return PreferredSize(
      preferredSize: const Size.fromHeight(56),
      child: _AppBar(
        authProvider: context.read<AuthProvider>(),
        notificationProvider: context.watch<NotificationProvider>(),
        notifService: _notifService,
        onlineCashierCount: _onlineCashierCount,
        onSearchTap: () => _showMobileSearchDialog(context),
      ),
    );
  }
}

// ─── Desktop Header ──────────────────────────────────────────────────
class _DashboardHeader extends StatelessWidget {
  final VoidCallback onNavigateToSearchResults;
  final int onlineCashierCount;
  final NotificationStreamService notifService;

  const _DashboardHeader({
    required this.onNavigateToSearchResults,
    required this.onlineCashierCount,
    required this.notifService,
  });

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.user;
    final displayName = user?.displayName ?? user?.email.split('@').first ?? 'Admin';
    final email = user?.email ?? 'admin@example.com';
    final avatarUrl = user?.avatarUrl;

    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 2),
            spreadRadius: -2,
          ),
        ],
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.2),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320, minWidth: 200),
            child: SizedBox(
              height: 36,
              child: GlobalSearchBar(
                onNavigateToResults: onNavigateToSearchResults,
              ),
            ),
          ),
          const Spacer(),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              NotificationBell(
                service: notifService,
                isMobile: false,
                iconColor: AppColors.textPrimary,
                dropdownWidth: 440,
                dropdownHeight: 560,
              ),
              const SizedBox(width: 6),
              Container(
                width: 1,
                height: 28,
                margin: const EdgeInsets.symmetric(horizontal: 6),
                color: AppColors.border.withValues(alpha: 0.4),
              ),
              _OnlineCashierChip(
                count: onlineCashierCount,
                isMobile: false,
              ),
              const SizedBox(width: 10),
              Tooltip(
                message: '$displayName\n$email',
                preferBelow: false,
                verticalOffset: 20,
                decoration: BoxDecoration(
                  color: AppColors.textPrimary,
                  borderRadius: BorderRadius.circular(8),
                ),
                textStyle: AppTypography.bodySmall.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                  backgroundImage: (avatarUrl != null && avatarUrl.isNotEmpty)
                      ? NetworkImage(avatarUrl)
                      : null,
                  child: (avatarUrl == null || avatarUrl.isEmpty)
                      ? Text(
                          displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U',
                          style: AppTypography.labelLarge.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        )
                      : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Mobile App Bar ──────────────────────────────────────────────────
class _AppBar extends StatelessWidget {
  final AuthProvider authProvider;
  final NotificationProvider notificationProvider;
  final NotificationStreamService notifService;
  final int onlineCashierCount;
  final VoidCallback onSearchTap;

  const _AppBar({
    required this.authProvider,
    required this.notificationProvider,
    required this.notifService,
    required this.onlineCashierCount,
    required this.onSearchTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.surface,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleSpacing: 0,
      toolbarHeight: 56,
      leading: Builder(
        builder: (context) => IconButton(
          icon: const Icon(Icons.menu_rounded, color: AppColors.textPrimary),
          onPressed: () => Scaffold.of(context).openDrawer(),
          tooltip: 'Open navigation menu',
        ),
      ),
      title: const SizedBox.shrink(),
      actions: [
        IconButton(
          icon: const Icon(Icons.search_rounded, color: AppColors.textPrimary),
          onPressed: onSearchTap,
          tooltip: 'Search',
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 4.0),
          child: _OnlineCashierChip(
            count: onlineCashierCount,
            isMobile: true,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: AppDimensions.md),
          child: NotificationBell(
            service: notifService,
            isMobile: true,
            iconColor: AppColors.textPrimary,
            dropdownWidth: 320,
            dropdownHeight: 560,
          ),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(0),
        child: Container(
          height: 1,
          color: AppColors.border.withValues(alpha: 0.2),
        ),
      ),
    );
  }
}

// ─── Online Cashier Chip ──────────────────────────────────────────────
class _OnlineCashierChip extends StatelessWidget {
  final int count;
  final bool isMobile;

  const _OnlineCashierChip({required this.count, required this.isMobile});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 8 : 10,
        vertical: isMobile ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.2),
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: AppColors.success,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.success.withValues(alpha: 0.4),
                  blurRadius: 6,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
          const SizedBox(width: 5),
          Text(
            '$count',
            style: AppTypography.labelMedium.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: isMobile ? 12 : 13,
              color: AppColors.textPrimary,
            ),
          ),
          if (!isMobile) ...[
            const SizedBox(width: 4),
            Text(
              'online',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Mobile Bottom Navigation ──────────────────────────────────────
class _MobileBottomNav extends StatelessWidget {
  final int selectedIndex;
  final List<Map<String, dynamic>> navItems;
  final Function(int, String?) onItemTap;
  final NotificationProvider notificationProvider;

  const _MobileBottomNav({
    required this.selectedIndex,
    required this.navItems,
    required this.onItemTap,
    required this.notificationProvider,
  });

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: selectedIndex,
      onTap: (index) {
        final badgeKey = navItems[index]['badgeKey'] as String?;
        onItemTap(index, badgeKey);
      },
      type: BottomNavigationBarType.fixed,
      backgroundColor: AppColors.surface,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: AppColors.textSecondary,
      showUnselectedLabels: true,
      items: navItems.map((item) {
        final badgeKey = item['badgeKey'] as String?;
        final badgeCount = badgeKey != null
            ? notificationProvider.getBadge(badgeKey)
            : 0;
        final icon = Icon(item['icon']);
        final activeIcon = Icon(item['selectedIcon']);
        return BottomNavigationBarItem(
          icon: badgeCount > 0
              ? Badge(
                  label: Text(
                    badgeCount > 99 ? '99+' : '$badgeCount',
                    style: const TextStyle(fontSize: 9),
                  ),
                  child: icon,
                )
              : icon,
          activeIcon: badgeCount > 0
              ? Badge(
                  label: Text(
                    badgeCount > 99 ? '99+' : '$badgeCount',
                    style: const TextStyle(fontSize: 9),
                  ),
                  child: activeIcon,
                )
              : activeIcon,
          label: item['label'],
        );
      }).toList(),
    );
  }
}

// ─── Sidebar with smooth animations ────────────────────────────────
class _Sidebar extends StatefulWidget {
  final int selectedIndex;
  final List<Map<String, dynamic>> navItems;
  final Function(int, String?) onItemTap;
  final AuthProvider authProvider;
  final NotificationProvider notificationProvider;
  final ScreenType screenType;
  final bool isCollapsed;
  final VoidCallback onToggle;

  const _Sidebar({
    required this.selectedIndex,
    required this.navItems,
    required this.onItemTap,
    required this.authProvider,
    required this.notificationProvider,
    required this.screenType,
    required this.isCollapsed,
    required this.onToggle,
  });

  @override
  State<_Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<_Sidebar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _widthAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 350),
      vsync: this,
    );
    _widthAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.fastOutSlowIn,
    );
    if (widget.isCollapsed) {
      _controller.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant _Sidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isCollapsed != widget.isCollapsed) {
      if (widget.isCollapsed) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double expandedWidth = ResponsiveValue<double>(
      smallMobile: 180,
      largeMobile: 190,
      tablet: 200,
      smallDesktop: 210,
      desktop: 218,
      ultraWide: 224,
    ).resolve(context);
    const double collapsedWidth = 76;

    final mainItems = widget.navItems
        .where((item) => item['section'] == 'main')
        .toList();
    final accountItems = widget.navItems
        .where((item) => item['section'] == 'account')
        .toList();

    return AnimatedBuilder(
      animation: _widthAnimation,
      builder: (context, child) {
        final double currentWidth = expandedWidth -
            (expandedWidth - collapsedWidth) * _widthAnimation.value;
        return Container(
          width: currentWidth,
          height: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: AppColors.cardShadow.withValues(alpha: 0.08),
                blurRadius: 28,
                offset: const Offset(0, 10),
                spreadRadius: -4,
              ),
            ],
            border: Border.all(
              color: AppColors.border.withValues(alpha: 0.25),
              width: 1,
            ),
          ),
          child: Column(
            children: [
              // ─── Header ──────────────────────────────────────────────
              Padding(
                padding: EdgeInsets.fromLTRB(
                  widget.isCollapsed ? 0 : 14,
                  14,
                  widget.isCollapsed ? 0 : 10,
                  10,
                ),
                child: Row(
                  mainAxisAlignment: widget.isCollapsed
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.start,
                  children: [
                    if (!widget.isCollapsed)
                      Row(
                        children: [
                          Container(
                            width: 3,
                            height: 18,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppColors.brandGreenLight,
                                  AppColors.brandGreenDark
                                ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            switchInCurve: Curves.easeOut,
                            switchOutCurve: Curves.easeIn,
                            child: Text(
                              'Lasay Store',
                              key: const ValueKey('expanded'),
                              style: AppTypography.headingMedium.copyWith(
                                color: AppColors.textPrimary,
                                fontSize: ResponsiveValue<double>(
                                  smallMobile: 15,
                                  largeMobile: 15.5,
                                  tablet: 16,
                                  smallDesktop: 16.5,
                                  desktop: 17,
                                  ultraWide: 18,
                                ).resolve(context),
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.4,
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        switchInCurve: Curves.easeOut,
                        switchOutCurve: Curves.easeIn,
                        child: Text(
                          'LS',
                          key: const ValueKey('collapsed'),
                          style: AppTypography.headingMedium.copyWith(
                            color: AppColors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // ─── Divider ──────────────────────────────────────────────
              Padding(
                padding:
                    EdgeInsets.symmetric(horizontal: widget.isCollapsed ? 12 : 16),
                child: Divider(
                  color: AppColors.border.withValues(alpha: 0.35),
                  thickness: 1,
                  height: 1,
                ),
              ),

              // ─── Navigation Items with sections ──────────────────────
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    ...mainItems.map((item) {
                      final isSelected = widget.selectedIndex == item['index'];
                      final badgeKey = item['badgeKey'] as String?;
                      // Use Selector to only rebuild when this specific badge changes
                      return Consumer<NotificationProvider>(
                        builder: (context, notifProvider, child) {
                          final badgeCount = badgeKey != null
                              ? notifProvider.getBadge(badgeKey)
                              : 0;
                          return _NavItem(
                            icon: isSelected ? item['selectedIcon'] : item['icon'],
                            label: item['label'],
                            isSelected: isSelected,
                            badgeCount: badgeCount,
                            onTap: () => widget.onItemTap(item['index'], badgeKey),
                            screenType: widget.screenType,
                            isCollapsed: widget.isCollapsed,
                          );
                        },
                      );
                    }).toList(),

                    // Section divider (only when expanded)
                    if (!widget.isCollapsed) ...[
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Divider(
                                color: AppColors.border.withValues(alpha: 0.4),
                                thickness: 1,
                              ),
                            ),
                            const SizedBox(width: 8),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 150),
                              child: Text(
                                'ACCOUNT',
                                key: const ValueKey('account_label'),
                                style: AppTypography.labelSmall.copyWith(
                                  color: AppColors.textMuted,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Divider(
                                color: AppColors.border.withValues(alpha: 0.4),
                                thickness: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],

                    // Account section items
                    ...accountItems.map((item) {
                      final isSelected = widget.selectedIndex == item['index'];
                      final badgeKey = item['badgeKey'] as String?;
                      return Consumer<NotificationProvider>(
                        builder: (context, notifProvider, child) {
                          final badgeCount = badgeKey != null
                              ? notifProvider.getBadge(badgeKey)
                              : 0;
                          return _NavItem(
                            icon:
                                isSelected ? item['selectedIcon'] : item['icon'],
                            label: item['label'],
                            isSelected: isSelected,
                            badgeCount: badgeCount,
                            onTap: () => widget.onItemTap(item['index'], badgeKey),
                            screenType: widget.screenType,
                            isCollapsed: widget.isCollapsed,
                          );
                        },
                      );
                    }).toList(),

                    const Spacer(),
                  ],
                ),
              ),

              // ─── Logout Button ──────────────────────────────────────
              _LogoutButton(
                isCollapsed: widget.isCollapsed,
                onLogout: () => widget.authProvider.logout(),
              ),

              // ─── Separator ──────────────────────────────────────────
              Padding(
                padding:
                    EdgeInsets.symmetric(horizontal: widget.isCollapsed ? 12 : 16),
                child: Divider(
                  color: AppColors.border.withValues(alpha: 0.35),
                  thickness: 1,
                  height: 1,
                ),
              ),

              // ─── Collapse Toggle ────────────────────────────────────
              Padding(
                padding: const EdgeInsets.only(bottom: 10, top: 4),
                child: AnimatedScale(
                  scale: widget.isCollapsed ? 1.0 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  child: IconButton(
                    icon: AnimatedRotation(
                      turns: widget.isCollapsed ? 0.0 : 0.5,
                      duration: const Duration(milliseconds: 300),
                      child: Icon(
                        widget.isCollapsed
                            ? PhosphorIcons.caretRight
                            : PhosphorIcons.caretLeft,
                        size: 17,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    onPressed: widget.onToggle,
                    tooltip: widget.isCollapsed
                        ? 'Expand sidebar'
                        : 'Collapse sidebar',
                    splashRadius: 18,
                    style: IconButton.styleFrom(
                      backgroundColor:
                          AppColors.surfaceVariant.withValues(alpha: 0.4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.all(7),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── Enhanced Logout Button with hover animation ──────────────────
class _LogoutButton extends StatefulWidget {
  final bool isCollapsed;
  final VoidCallback onLogout;

  const _LogoutButton({required this.isCollapsed, required this.onLogout});

  @override
  State<_LogoutButton> createState() => _LogoutButtonState();
}

class _LogoutButtonState extends State<_LogoutButton>
    with SingleTickerProviderStateMixin {
  bool _isHovered = false;
  late final AnimationController _hoverController;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _elevationAnimation;

  @override
  void initState() {
    super.initState();
    _hoverController = AnimationController(
      duration: const Duration(milliseconds: 250),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.04).animate(
      CurvedAnimation(parent: _hoverController, curve: Curves.easeOutCubic),
    );
    _elevationAnimation = Tween<double>(begin: 0, end: 6).animate(
      CurvedAnimation(parent: _hoverController, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _hoverController.dispose();
    super.dispose();
  }

  void _handleHover(bool hovering) {
    setState(() {
      _isHovered = hovering;
      if (hovering) {
        _hoverController.forward();
      } else {
        _hoverController.reverse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isCollapsed = widget.isCollapsed;

    if (isCollapsed) {
      return Tooltip(
        message: 'Logout',
        child: MouseRegion(
          onEnter: (_) => _handleHover(true),
          onExit: (_) => _handleHover(false),
          child: IconButton(
            icon: Icon(
              PhosphorIcons.signOut,
              size: 20,
              color: _isHovered ? AppColors.error : AppColors.textSecondary,
            ),
            onPressed: widget.onLogout,
            splashRadius: 18,
            style: IconButton.styleFrom(
              backgroundColor: _isHovered
                  ? AppColors.error.withValues(alpha: 0.15)
                  : AppColors.error.withValues(alpha: 0.08),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.all(8),
            ),
          ),
        ),
      );
    }

    // Expanded version with animation
    return MouseRegion(
      onEnter: (_) => _handleHover(true),
      onExit: (_) => _handleHover(false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onLogout,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: _isHovered
                ? AppColors.error.withValues(alpha: 0.12)
                : Colors.transparent,
            border: Border.all(
              color: _isHovered
                  ? AppColors.error.withValues(alpha: 0.4)
                  : AppColors.border.withValues(alpha: 0.1),
              width: 1,
            ),
            boxShadow: _isHovered
                ? [
                    BoxShadow(
                      color: AppColors.error.withValues(alpha: 0.15),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: Row(
              children: [
                Icon(
                  PhosphorIcons.signOut,
                  size: 18,
                  color: _isHovered ? AppColors.error : AppColors.textSecondary,
                ),
                const SizedBox(width: 10),
                Text(
                  'Logout',
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: _isHovered ? FontWeight.w700 : FontWeight.w600,
                    fontSize: 13,
                    color: _isHovered ? AppColors.error : AppColors.textSecondary,
                    letterSpacing: -0.15,
                  ),
                ),
                const Spacer(),
                if (_isHovered)
                  Icon(
                    PhosphorIcons.caretRight,
                    size: 14,
                    color: AppColors.error,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Navigation Item (iOS-like hover & animation) ──────────────────
class _NavItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final int badgeCount;
  final VoidCallback onTap;
  final ScreenType screenType;
  final bool isCollapsed;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    this.badgeCount = 0,
    required this.onTap,
    required this.screenType,
    required this.isCollapsed,
  });

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem>
    with SingleTickerProviderStateMixin {
  bool _isHovered = false;
  late final AnimationController _hoverController;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _elevationAnimation;

  @override
  void initState() {
    super.initState();
    _hoverController = AnimationController(
      duration: const Duration(milliseconds: 250),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.04).animate(
      CurvedAnimation(parent: _hoverController, curve: Curves.easeOutCubic),
    );
    _elevationAnimation = Tween<double>(begin: 0, end: 6).animate(
      CurvedAnimation(parent: _hoverController, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _hoverController.dispose();
    super.dispose();
  }

  void _handleHover(bool hovering) {
    setState(() {
      _isHovered = hovering;
      if (hovering) {
        _hoverController.forward();
      } else {
        _hoverController.reverse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool selected = widget.isSelected;
    final Color accent = AppColors.primary;

    final double iconSize = ResponsiveValue<double>(
      smallMobile: 18,
      largeMobile: 19,
      tablet: 20,
      smallDesktop: 20.5,
      desktop: 21,
      ultraWide: 22,
    ).resolve(context);

    final double fontSize = ResponsiveValue<double>(
      smallMobile: 13,
      largeMobile: 13.5,
      tablet: 14,
      smallDesktop: 14,
      desktop: 14.5,
      ultraWide: 15,
    ).resolve(context);

    final Color textColor = selected
        ? Colors.white
        : _isHovered
            ? AppColors.textPrimary
            : AppColors.textSecondary;

    final Color iconColor = selected
        ? Colors.white
        : _isHovered
            ? accent
            : AppColors.textSecondary;

    final BoxDecoration? bgDecoration = selected
        ? BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primary, AppColors.primaryLight],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.25),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          )
        : _isHovered
            ? BoxDecoration(
                color: AppColors.surfaceVariant.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.cardShadow.withValues(alpha: 0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              )
            : null;

    return MouseRegion(
      onEnter: (_) => _handleHover(true),
      onExit: (_) => _handleHover(false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          padding: EdgeInsets.symmetric(
            horizontal: widget.isCollapsed ? 0 : 12,
            vertical: 6,
          ),
          decoration: bgDecoration,
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: widget.isCollapsed
                ? Center(
                    child: Icon(
                      widget.icon,
                      size: iconSize,
                      color: iconColor,
                    ),
                  )
                : Row(
                    children: [
                      Icon(
                        widget.icon,
                        size: iconSize,
                        color: iconColor,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                widget.label,
                                style: AppTypography.bodyMedium.copyWith(
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: textColor,
                                  fontSize: fontSize,
                                  letterSpacing: -0.15,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (widget.badgeCount > 0) ...[
                              const SizedBox(width: 8),
                              Container(
                                constraints: const BoxConstraints(minWidth: 20),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color:
                                      selected ? Colors.white : AppColors.error,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Text(
                                  widget.badgeCount > 99
                                      ? '99+'
                                      : '${widget.badgeCount}',
                                  style: AppTypography.labelSmall.copyWith(
                                    color: selected
                                        ? AppColors.primary
                                        : Colors.white,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    height: 1.1,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}