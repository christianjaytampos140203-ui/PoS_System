// lib/screens/admin/admin_dashboard.dart
import 'dart:async';
import 'dart:html' as html;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/screens/admin/search_result_page.dart';
import 'package:retail_pos/screens/admin/widgets/notification_bell.dart';

// Theme
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../theme/app_dimensions.dart';

// Providers
import '../../providers/auth_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/search_provider.dart';

// Services
import '../../services/notification_stream_service.dart';
import '../../services/status_service.dart';
import '../../services/stock_movement_service.dart';

// Widgets
import '../../widgets/global_search_bar.dart';

// Tabs
import 'tabs/overview_tab.dart';
import 'tabs/products_tab.dart';
import 'tabs/categories_tab.dart';
import 'tabs/supplier_tab.dart';
import 'tabs/stock_movement_tab.dart';
import 'tabs/sales_tab.dart';
import 'tabs/users_tab.dart';
import 'tabs/cashier_status_tab.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedIndex = 0;
  final NotificationStreamService _notifService = NotificationStreamService();
  StreamSubscription? _popStateSubscription;

  // ─── Online cashier count ────────────────────────────────────────
  int _onlineCashierCount = 0;
  Timer? _onlineTimer;
  final StatusService _statusService = StatusService();

  // ─── Tab keys ──────────────────────────────────────────────────────
  final GlobalKey<StockMovementsTabState> _stockTabKey = GlobalKey<StockMovementsTabState>();
  final GlobalKey<ProductsTabState> _productsTabKey = GlobalKey<ProductsTabState>(); // NEW

  // ─── Tabs ──────────────────────────────────────────────────────
  late final List<Widget> _tabs = [
    const OverviewTab(),
    ProductsTab(key: _productsTabKey), // UPDATED: added key
    const CategoriesTab(),
    const SuppliersTab(),
    StockMovementsTab(key: _stockTabKey),
    const SalesTab(),
    const UsersTab(),
    const CashierStatusTab(),
  ];

  // ─── Navigation items data ──────────────────────────────────────
  final List<Map<String, dynamic>> _navItems = const [
    {'icon': PhosphorIcons.house, 'selectedIcon': PhosphorIconsFill.house, 'label': 'Overview', 'index': 0},
    {'icon': PhosphorIcons.package, 'selectedIcon': PhosphorIconsFill.package, 'label': 'Products', 'index': 1},
    {'icon': PhosphorIcons.folder, 'selectedIcon': PhosphorIconsFill.folder, 'label': 'Categories', 'index': 2},
    {'icon': PhosphorIcons.truck, 'selectedIcon': PhosphorIconsFill.truck, 'label': 'Suppliers', 'index': 3},
    {'icon': PhosphorIcons.clock, 'selectedIcon': PhosphorIconsFill.clock, 'label': 'Stock', 'index': 4, 'badgeKey': 'Stock'},
    {'icon': PhosphorIcons.receipt, 'selectedIcon': PhosphorIconsFill.receipt, 'label': 'Sales', 'index': 5, 'badgeKey': 'Sales'},
    {'icon': PhosphorIcons.users, 'selectedIcon': PhosphorIconsFill.users, 'label': 'Users', 'index': 6},
    {'icon': PhosphorIcons.userList, 'selectedIcon': PhosphorIconsFill.userList, 'label': 'Cashiers', 'index': 7},
  ];

  // ─── URL Routing ──────────────────────────────────────────────────────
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

  // Breakpoints – kept at 800 and 1200 to avoid layout changes.
  // Consider aligning with AppDimensions.breakpointTablet (900) and
  // AppDimensions.breakpointDesktop (1200) in a future release.
  static const double _mobileBreakpoint = 800;
  static const double _tabletBreakpoint = 1200;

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
        if (_selectedIndex == 4) {
          _stockTabKey.currentState?.onTabSelected();
        }
        if (_selectedIndex == 1) {
          _productsTabKey.currentState?.refreshProducts(); // NEW
        }
      });
    }
  }

  // ─── Online cashier update ──────────────────────────────────────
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
      debugPrint('⚠️ Failed to fetch online cashiers: $e');
    }
  }

  // ─── Refresh stock badge ──────────────────────────────────────────
  Future<void> _refreshStockBadge() async {
    try {
      final notificationProvider = context.read<NotificationProvider>();
      final movementService = StockMovementService(notificationProvider);
      await movementService.refreshBadgeForCurrentUser();
    } catch (e) {
      debugPrint('⚠️ Failed to refresh stock badge: $e');
    }
  }

  // ─── Search navigation ──────────────────────────────────────────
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
    _selectedIndex = _getTabIndexFromPath(html.window.location.pathname);
    _popStateSubscription = html.window.onPopState.listen(_onPopState);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        final userId = context.read<AuthProvider>().user?.id;
        if (userId != null) {
          _notifService.init(userId);
        }
      } catch (e) {
        debugPrint('⚠️ Failed to init notification service: $e');
      }

      _updateOnlineCashiers();
      _onlineTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        _updateOnlineCashiers();
      });

      // ─── FIX: Update timestamp BEFORE refreshing badge ──────────
      // This ensures that when the user refreshes the page while on the Stock tab,
      // the badge is properly reset to 0 because the timestamp is updated first.
      if (_selectedIndex == 4) {
        _stockTabKey.currentState?.onTabSelected();
      }

      // Refresh products if the Products tab is the initial tab
      if (_selectedIndex == 1) {
        _productsTabKey.currentState?.refreshProducts(); // NEW
      }

      // Now refresh the badge using the updated timestamp.
      _refreshStockBadge();
    });
  }

  @override
  void dispose() {
    _popStateSubscription?.cancel();
    _notifService.dispose();
    _onlineTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < _mobileBreakpoint;
    final isTablet = screenWidth >= _mobileBreakpoint && screenWidth < _tabletBreakpoint;

    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(isMobile ? 56 : AppDimensions.appBarHeight),
        child: _AppBar(
          isMobile: isMobile,
          authProvider: context.read<AuthProvider>(),
          notificationProvider: context.watch<NotificationProvider>(),
          notifService: _notifService,
          onlineCashierCount: _onlineCashierCount,
          onSearchTap: () => _showMobileSearchDialog(context),
          onNavigateToSearchResults: _navigateToSearchResults,
        ),
      ),
      body: Row(
        children: [
          if (!isMobile)
            _Sidebar(
              selectedIndex: _selectedIndex,
              navItems: _navItems,
              onItemTap: _onNavItemTap,
              authProvider: context.read<AuthProvider>(),
              notificationProvider: context.watch<NotificationProvider>(),
              isTablet: isTablet,
            ),
          Expanded(
            child: _ContentArea(
              selectedIndex: _selectedIndex,
              tabs: _tabs,
              isMobile: isMobile,
            ),
          ),
        ],
      ),
      drawer: isMobile ? _MobileDrawer(
        selectedIndex: _selectedIndex,
        navItems: _navItems,
        onItemTap: _onNavItemTap,
        authProvider: context.read<AuthProvider>(),
        notificationProvider: context.watch<NotificationProvider>(),
      ) : null,
    );
  }

  // ─── Navigation item tap handler ────────────────────────────────
  void _onNavItemTap(int index, String? badgeKey) {
    if (badgeKey != null) {
      context.read<NotificationProvider>().reset(badgeKey);
    }
    setState(() {
      _selectedIndex = index;
      _updateUrl(index);
      if (_selectedIndex == 4) {
        _stockTabKey.currentState?.onTabSelected();
      }
      if (_selectedIndex == 1) {
        _productsTabKey.currentState?.refreshProducts(); // NEW
      }
    });
  }
}

// ─── App Bar ──────────────────────────────────────────────────────────
class _AppBar extends StatelessWidget {
  final bool isMobile;
  final AuthProvider authProvider;
  final NotificationProvider notificationProvider;
  final NotificationStreamService notifService;
  final int onlineCashierCount;
  final VoidCallback onSearchTap;
  final VoidCallback onNavigateToSearchResults;

  const _AppBar({
    required this.isMobile,
    required this.authProvider,
    required this.notificationProvider,
    required this.notifService,
    required this.onlineCashierCount,
    required this.onSearchTap,
    required this.onNavigateToSearchResults,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.primaryDark,
      elevation: 0,
      titleSpacing: 0,
      leading: isMobile
          ? Builder(
              builder: (context) => IconButton(
                icon: const Icon(Icons.menu, color: AppColors.textLight),
                onPressed: () => Scaffold.of(context).openDrawer(),
                tooltip: 'Open navigation menu',
              ),
            )
          : null,
      title: isMobile
          ? null
          : Container(
              constraints: const BoxConstraints(maxWidth: 600),
              child: GlobalSearchBar(
                onNavigateToResults: onNavigateToSearchResults,
              ),
            ),
      centerTitle: true,
      actions: [
        if (isMobile)
          IconButton(
            icon: const Icon(Icons.search, color: AppColors.textLight),
            onPressed: onSearchTap,
            tooltip: 'Search',
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
          child: _OnlineCashierChip(
            count: onlineCashierCount,
            isMobile: isMobile,
          ),
        ),
        const SizedBox(width: AppDimensions.sm),
        Padding(
          padding: const EdgeInsets.only(right: AppDimensions.md),
          child: NotificationBell(
            service: notifService,
            isMobile: isMobile,
            iconColor: AppColors.textLight,
            dropdownWidth: 480,
            dropdownHeight: 560,
          ),
        ),
      ],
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
    final double chipWidth = isMobile ? 50 : 80;
    return SizedBox(
      width: chipWidth,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.sm,
          vertical: AppDimensions.xs,
        ),
        decoration: BoxDecoration(
          color: AppColors.textLight.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
          border: Border.all(
            color: AppColors.textLight.withValues(alpha: 0.15),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: AppColors.success,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '$count',
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.textLight,
                fontWeight: FontWeight.w600,
                fontSize: isMobile ? 12 : 13,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
            if (!isMobile) ...[
              const SizedBox(width: 4),
              Text(
                'online',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textLight.withValues(alpha: 0.7),
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Sidebar ───────────────────────────────────────────────────────────
class _Sidebar extends StatelessWidget {
  final int selectedIndex;
  final List<Map<String, dynamic>> navItems;
  final Function(int, String?) onItemTap;
  final AuthProvider authProvider;
  final NotificationProvider notificationProvider;
  final bool isTablet;

  const _Sidebar({
    required this.selectedIndex,
    required this.navItems,
    required this.onItemTap,
    required this.authProvider,
    required this.notificationProvider,
    required this.isTablet,
  });

  @override
  Widget build(BuildContext context) {
    final user = authProvider.user;
    final email = user?.email ?? 'User';
    final displayName = user?.displayName ?? email.split('@').first;
    final avatarUrl = user?.avatarUrl;

    final double width = isTablet ? 220 : 260;

    return Container(
      width: width,
      decoration: BoxDecoration(
        color: AppColors.primaryDark,
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow.withValues(alpha: 0.12),
            blurRadius: 20,
            offset: const Offset(4, 0),
          ),
        ],
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Column(
        children: [
          // ─── Brand Header ───────────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(
              vertical: AppDimensions.lg,
              horizontal: AppDimensions.md,
            ),
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  child: Image.asset(
                    'assets/images/logo.png',
                    width: 28,
                    height: 28,
                    fit: BoxFit.fill,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Lasay Store',
                  style: AppTypography.headingMedium.copyWith(
                    color: AppColors.textLight,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: AppColors.textLight, thickness: 1, height: 0),

          // ─── Navigation Items ──────────────────────────────────────
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              itemCount: navItems.length,
              itemBuilder: (context, index) {
                final item = navItems[index];
                final isSelected = selectedIndex == item['index'];
                final badgeKey = item['badgeKey'] as String?;
                final badgeCount = badgeKey != null
                    ? notificationProvider.getBadge(badgeKey)
                    : 0;
                return _NavItem(
                  icon: isSelected ? item['selectedIcon'] : item['icon'],
                  label: item['label'],
                  isSelected: isSelected,
                  badgeCount: badgeCount,
                  onTap: () => onItemTap(item['index'], badgeKey),
                );
              },
            ),
          ),

          // ─── User Profile ──────────────────────────────────────────
          Container(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: AppColors.textLight.withValues(alpha: 0.08)),
              ),
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.md,
              vertical: AppDimensions.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppDimensions.sm),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: AppColors.textLight.withValues(alpha: 0.15),
                      backgroundImage: (avatarUrl != null && avatarUrl.isNotEmpty)
                          ? NetworkImage(avatarUrl)
                          : null,
                      child: (avatarUrl == null || avatarUrl.isEmpty)
                          ? Text(
                              displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U',
                              style: AppTypography.labelLarge.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textLight,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            style: AppTypography.bodyMedium.copyWith(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: AppColors.textLight,
                            ),
                          ),
                          Text(
                            email,
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textLight.withValues(alpha: 0.54),
                              fontSize: 11,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        PhosphorIcons.signOut,
                        color: AppColors.textLight.withValues(alpha: 0.54),
                        size: 18,
                      ),
                      onPressed: () => authProvider.logout(),
                      tooltip: 'Logout',
                      padding: const EdgeInsets.all(4),
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.xs),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Navigation Item (shared between sidebar and drawer) ────────────
class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final int badgeCount;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 1),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.md,
              vertical: AppDimensions.sm,
            ),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.textLight.withValues(alpha: 0.12)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: isSelected ? AppColors.textLight : AppColors.textLight.withValues(alpha: 0.6),
                  size: 20,
                ),
                const SizedBox(width: AppDimensions.md),
                Expanded(
                  child: Text(
                    label,
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                      color: isSelected ? AppColors.textLight : AppColors.textLight.withValues(alpha: 0.7),
                      fontSize: 13,
                    ),
                  ),
                ),
                if (badgeCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      badgeCount > 99 ? '99+' : '$badgeCount',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.textLight,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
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

// ─── Content Area ──────────────────────────────────────────────────────
class _ContentArea extends StatelessWidget {
  final int selectedIndex;
  final List<Widget> tabs;
  final bool isMobile;

  const _ContentArea({
    required this.selectedIndex,
    required this.tabs,
    required this.isMobile,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(isMobile ? AppDimensions.sm : AppDimensions.md),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(isMobile ? AppDimensions.radiusMedium : AppDimensions.radiusXLarge),
          boxShadow: [
            BoxShadow(
              color: AppColors.cardShadow.withValues(alpha: 0.12),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(isMobile ? AppDimensions.radiusMedium : AppDimensions.radiusXLarge),
          child: IndexedStack(
            index: selectedIndex,
            children: tabs,
          ),
        ),
      ),
    );
  }
}

// ─── Mobile Drawer ────────────────────────────────────────────────────
class _MobileDrawer extends StatelessWidget {
  final int selectedIndex;
  final List<Map<String, dynamic>> navItems;
  final Function(int, String?) onItemTap;
  final AuthProvider authProvider;
  final NotificationProvider notificationProvider;

  const _MobileDrawer({
    required this.selectedIndex,
    required this.navItems,
    required this.onItemTap,
    required this.authProvider,
    required this.notificationProvider,
  });

  @override
  Widget build(BuildContext context) {
    final user = authProvider.user;
    final email = user?.email ?? 'User';
    final displayName = user?.displayName ?? email.split('@').first;
    final avatarUrl = user?.avatarUrl;

    return Drawer(
      child: Container(
        color: AppColors.primaryDark,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // ─── Brand Header ─────────────────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(
                vertical: AppDimensions.lg,
                horizontal: AppDimensions.md,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      shape: BoxShape.circle,
                    ),
                    child: Image.asset(
                      'assets/images/logo.png',
                      width: 24,
                      height: 24,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Lasay Store',
                    style: AppTypography.headingMedium.copyWith(
                      color: AppColors.textLight,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: AppColors.textLight, thickness: 1, height: 0),

            // ─── Navigation label ────────────────────────────────────
            Padding(
              padding: const EdgeInsets.only(
                left: AppDimensions.md,
                top: AppDimensions.md,
                bottom: AppDimensions.xs,
              ),
              child: Text(
                'NAVIGATION',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.textLight.withValues(alpha: 0.38),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                ),
              ),
            ),

            // ─── Navigation Items ────────────────────────────────────
            ...navItems.map((item) {
              final isSelected = selectedIndex == item['index'];
              final badgeKey = item['badgeKey'] as String?;
              final badgeCount = badgeKey != null
                  ? notificationProvider.getBadge(badgeKey)
                  : 0;
              return ListTile(
                leading: Icon(
                  isSelected ? item['selectedIcon'] : item['icon'],
                  color: isSelected ? AppColors.textLight : AppColors.textLight.withValues(alpha: 0.6),
                  size: 22,
                ),
                title: Text(
                  item['label'],
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected ? AppColors.textLight : AppColors.textLight.withValues(alpha: 0.7),
                    fontSize: 14,
                  ),
                ),
                trailing: badgeCount > 0
                    ? Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          badgeCount > 99 ? '99+' : '$badgeCount',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.textLight,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      )
                    : null,
                selected: isSelected,
                selectedTileColor: AppColors.textLight.withValues(alpha: 0.1),
                onTap: () {
                  Navigator.pop(context);
                  onItemTap(item['index'], badgeKey);
                },
              );
            }).toList(),

            const Divider(color: AppColors.textLight, thickness: 1, height: 16),

            // ─── User Section ────────────────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.md,
                vertical: AppDimensions.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'USER ACCOUNT',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.textLight.withValues(alpha: 0.38),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.textLight.withValues(alpha: 0.15),
                        backgroundImage: (avatarUrl != null && avatarUrl.isNotEmpty)
                            ? NetworkImage(avatarUrl)
                            : null,
                        child: (avatarUrl == null || avatarUrl.isEmpty)
                            ? Text(
                                displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U',
                                style: AppTypography.labelLarge.copyWith(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textLight,
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName,
                              style: AppTypography.bodyMedium.copyWith(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: AppColors.textLight,
                              ),
                            ),
                            Text(
                              email,
                              style: AppTypography.caption.copyWith(
                                color: AppColors.textLight.withValues(alpha: 0.54),
                                fontSize: 11,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  ListTile(
                    leading: Icon(
                      PhosphorIcons.signOut,
                      color: AppColors.textLight.withValues(alpha: 0.6),
                      size: 20,
                    ),
                    title: Text(
                      'Logout',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textLight.withValues(alpha: 0.6),
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      authProvider.logout();
                    },
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.md),
          ],
        ),
      ),
    );
  }
}