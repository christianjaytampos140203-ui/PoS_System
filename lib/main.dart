import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:retail_pos/providers/cart_provider.dart';
import 'package:retail_pos/providers/sales_provider.dart';
import 'package:retail_pos/providers/search_provider.dart';

import 'providers/auth_provider.dart';
import 'providers/product_provider.dart';
import 'providers/category_provider.dart';
import 'providers/supplier_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/held_order_provider.dart';

import 'services/notification_service_locator.dart';
import 'services/notification_stream_service.dart';

import 'screens/auth/login_screen.dart';
import 'screens/auth/sign_up_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/admin/admin_dashboard.dart';
import 'screens/cashier/cashier_dashboard.dart';

import 'theme/app_theme.dart';

// -----------------------------------------------------------------------------
// Supabase client configuration
// -----------------------------------------------------------------------------

const String _supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://ckozqswwuobaaiuiolai.supabase.co',
);

const String _supabasePublishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
  defaultValue: 'sb_publishable_iyh8Fw9iwaKUwDSZWNLUwQ_jB0nF8pV',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    // Error presentation is kept; no debugPrint used here.
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    // Silent error handling; return true to prevent default behavior.
    return true;
  };

  try {
    await Supabase.initialize(
      url: _supabaseUrl,
      publishableKey: _supabasePublishableKey,
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
      ),
    );
  } catch (error) {
    runApp(SupabaseInitializationErrorApp(error: error.toString()));
    return;
  }

  runApp(const MyApp());
}

class SupabaseInitializationErrorApp extends StatelessWidget {
  final String error;
  const SupabaseInitializationErrorApp({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Lasay Retail Store POS',
      theme: AppTheme.lightTheme,
      home: SupabaseInitializationErrorScreen(error: error),
    );
  }
}

class SupabaseInitializationErrorScreen extends StatelessWidget {
  final String error;
  const SupabaseInitializationErrorScreen({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.cloud_off_rounded,
                  size: 68,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(height: 20),
                Text(
                  'Service Initialization Failed',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 12),
                Text(
                  error,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Reload or restart the application, then try again.',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
        ChangeNotifierProvider(
          create: (context) => ProductProvider(
            notificationProvider: context.read<NotificationProvider>(),
          ),
        ),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => CategoryProvider()),
        ChangeNotifierProvider(create: (_) => SupplierProvider()),
        ChangeNotifierProvider(create: (_) => SalesProvider()),
        ChangeNotifierProvider(create: (_) => SearchProvider()),
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
        ChangeNotifierProvider(create: (_) => HeldOrderProvider()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Lasay Retail Store POS',
        theme: AppTheme.lightTheme,
        home: const AppRoot(),
        routes: {
          '/login': (_) => const LoginScreen(),
          '/signup': (_) => const SignUpScreen(),
        },
      ),
    );
  }
}

class AppRoot extends StatefulWidget {
  const AppRoot({super.key});

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  bool _isInitialized = false;
  bool _initializationRunning = false;
  String? _initError;
  String? _notificationUserId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _checkAuthAndInitialize();
    });
  }

  Future<void> _checkAuthAndInitialize() async {
    if (_initializationRunning) return;
    _initializationRunning = true;
    if (mounted) {
      setState(() {
        _isInitialized = false;
        _initError = null;
      });
    }

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    try {
      final authenticated = await authProvider.checkAuthStatus();
      if (!mounted) return;
      await _initializeNotificationsIfNeeded(authProvider);
    } catch (error) {
      if (mounted) {
        setState(() {
          _initError = error.toString();
        });
      }
    } finally {
      _initializationRunning = false;
      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    }
  }

  Future<void> _initializeNotificationsIfNeeded(AuthProvider authProvider) async {
    if (!authProvider.isAuthenticated || authProvider.user == null) return;
    final userId = authProvider.user!.id;
    if (_notificationUserId == userId) return;
    final notifService = NotificationStreamService();
    notifService.init(userId);
    NotificationServiceLocator.init(notifService);
    _notificationUserId = userId;
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    if (!_isInitialized || authProvider.isLoading) {
      return const SplashScreen();
    }

    if (_initError != null) {
      return _buildErrorScreen(
        context,
        title: 'Application Initialization Error',
        error: _initError!,
      );
    }

    if (authProvider.errorMessage != null &&
        authProvider.hasSession &&
        !authProvider.isAuthenticated) {
      return _buildErrorScreen(
        context,
        title: 'Account Service Temporarily Unavailable',
        error: authProvider.errorMessage!,
        showLoginAction: false,
      );
    }

    if (!authProvider.isAuthenticated) {
      return const LoginScreen();
    }

    final user = authProvider.user!;

    if (user.role == 'pending') {
      return SignUpScreen(email: user.email);
    }

    if (_notificationUserId != user.id && !_initializationRunning) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final currentAuthProvider = Provider.of<AuthProvider>(context, listen: false);
        await _initializeNotificationsIfNeeded(currentAuthProvider);
      });
    }

    return _buildDashboard(context, user.role);
  }

  Widget _buildErrorScreen(
    BuildContext context, {
    required String title,
    required String error,
    bool showLoginAction = true,
  }) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 68,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    error,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 28),
                  FilledButton(
                    onPressed: () {
                      authProvider.clearError();
                      if (mounted) {
                        setState(() {
                          _initError = null;
                          _isInitialized = false;
                        });
                      }
                      _checkAuthAndInitialize();
                    },
                    child: const Text('Try Again'),
                  ),
                  if (showLoginAction) ...[
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () {
                        authProvider.clearError();
                        if (mounted) {
                          setState(() {
                            _initError = null;
                            _isInitialized = true;
                          });
                        }
                      },
                      child: const Text('Return to Login'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDashboard(BuildContext context, String role) {
    switch (role) {
      case 'admin':
        return const AdminDashboard();
      case 'cashier':
        return const CashierDashboard();
      default:
        return const LoginScreen();
    }
  }
}