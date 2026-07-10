import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:retail_pos/providers/cart_provider.dart';
import 'package:retail_pos/providers/sales_provider.dart';
import 'package:retail_pos/providers/search_provider.dart';
import 'package:retail_pos/screens/cashier/cashier_dashboard.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'providers/product_provider.dart';
import 'providers/category_provider.dart';
import 'providers/supplier_provider.dart';
import 'providers/notification_provider.dart';
// ❌ Remove: import 'providers/system_notification_provider.dart';
import 'services/notification_service_locator.dart';
import 'services/notification_stream_service.dart';  // ✅ new
import 'screens/auth/login_screen.dart';
import 'screens/auth/sign_up_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/admin/admin_dashboard.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ─── Global error handling ──────────────────────────────────────────
  // Catches Flutter framework errors (widget tree, rendering, etc.)
  FlutterError.onError = (FlutterErrorDetails details) {
    debugPrint('🔥 Flutter error: ${details.exception}');
    debugPrint('📚 Stack trace: ${details.stack}');
    // You could also send to a logging service here.
  };

  // Catches platform-level errors (e.g., async errors, unhandled exceptions)
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('🔥 Platform error: $error');
    debugPrint('📚 Stack trace: $stack');
    return true; // Return true to indicate the error was handled.
  };

  try {
    await Supabase.initialize(
      url: 'https://ckozqswwuobaaiuiolai.supabase.co',
      publishableKey: 'sb_publishable_iyh8Fw9iwaKUwDSZWNLUwQ_jB0nF8pV',
    );
    debugPrint('✅ Supabase initialized');

    final uri = Uri.base;
    final hash = uri.fragment;
    if (hash.contains('access_token') || hash.contains('refresh_token')) {
      debugPrint('🔑 Magic link detected, recovering session...');
      try {
        await Supabase.instance.client.auth.recoverSession(hash);
        final session = Supabase.instance.client.auth.currentSession;
        if (session != null) {
          debugPrint('✅ Session restored: ${session.user.email}');
        } else {
          debugPrint('⚠️ Session recovery succeeded but no session?');
        }
      } catch (e) {
        debugPrint('❌ Session recovery error: $e');
      }
    } else {
      if (hash.isNotEmpty) {
        debugPrint('ℹ️ URL hash present but no access/refresh token: $hash');
      } else {
        debugPrint('ℹ️ No magic link hash detected');
      }
    }
  } catch (e, stackTrace) {
    debugPrint('❌ Supabase init failed: $e');
    debugPrint(stackTrace.toString());
  }

  runApp(const MyApp());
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
        // ❌ REMOVED: SystemNotificationProvider
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Lasay Retail Store POS',
        theme: AppTheme.lightTheme,
        home: const AppRoot(),
        routes: {
          '/login': (context) => const LoginScreen(),
          '/signup': (context) => const SignUpScreen(),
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
  String? _initError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAuthAndInitialize();
    });
  }

  Future<void> _checkAuthAndInitialize() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    try {
      debugPrint('🔍 AppRoot: Checking auth...');
      await authProvider.checkAuthStatus();
      debugPrint('✅ AppRoot: Auth check completed. User: ${authProvider.user?.email}');

      // ─── Initialize NotificationStreamService after auth ──────
      if (authProvider.isAuthenticated && authProvider.user != null) {
        final userId = authProvider.user!.id;
        final notifService = NotificationStreamService();
        notifService.init(userId);
        NotificationServiceLocator.init(notifService);
        debugPrint('✅ NotificationStreamService initialized');
      }
    } catch (e, stack) {
      debugPrint('❌ AppRoot: Auth check error: $e');
      debugPrint(stack.toString());
      setState(() {
        _initError = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    if (!_isInitialized || authProvider.isLoading) {
      return const SplashScreen();
    }

    if (_initError != null || authProvider.errorMessage != null) {
      return _buildErrorScreen(
        context,
        authProvider.errorMessage ?? _initError!,
      );
    }

    if (!authProvider.isAuthenticated) {
      return const LoginScreen();
    }

    final user = authProvider.user!;

    if (user.role == 'pending' || user.displayName == null || user.displayName!.isEmpty) {
      return SignUpScreen(email: user.email);
    }

    return _buildDashboard(context, user.role);
  }

  Widget _buildErrorScreen(BuildContext context, String error) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                'Something went wrong',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                error,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  authProvider.clearError();
                  setState(() {
                    _initError = null;
                    _isInitialized = false;
                  });
                  _checkAuthAndInitialize();
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDashboard(BuildContext context, String role) {
    return role == 'admin' ? const AdminDashboard() : const CashierDashboard();
  }
}