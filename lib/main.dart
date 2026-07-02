import 'package:flutter/material.dart';
import 'package:retail_pos/providers/cart_provider.dart';
import 'package:retail_pos/providers/sales_provider.dart';
import 'package:retail_pos/screens/cashier/cashier_dashboard.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'providers/product_provider.dart';
import 'providers/category_provider.dart';
import 'providers/supplier_provider.dart';
import 'providers/notification_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/otp_verification_screen.dart';
import 'screens/auth/sign_up_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/admin/admin_dashboard.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Supabase.initialize(
      url: 'https://ckozqswwuobaaiuiolai.supabase.co',
      publishableKey: 'sb_publishable_iyh8Fw9iwaKUwDSZWNLUwQ_jB0nF8pV',
    );
    debugPrint('✅ Supabase initialized');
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
        // Do NOT call checkAuthStatus() during provider creation!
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
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Retail POS',
        theme: AppTheme.lightTheme,
        home: const AppRoot(),
        routes: {
          '/login': (context) => const LoginScreen(),
          '/sign-up': (context) => const SignUpScreen(),
          '/verify-email': (context) => const OtpVerificationScreen(),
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

  @override
  void initState() {
    super.initState();
    // Schedule the auth check after the first frame to avoid build-time notify.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAuthAndNavigate();
    });

    // Optional fallback timeout (if check takes too long)
    Future.delayed(const Duration(seconds: 8), () {
      if (!_isInitialized && mounted) {
        debugPrint('⚠️ Auth loading timeout – retrying...');
        final auth = Provider.of<AuthProvider>(context, listen: false);
        auth.checkAuthStatus().then((_) {
          if (mounted) {
            setState(() {
              _isInitialized = true;
            });
          }
        });
      }
    });
  }

  Future<void> _checkAuthAndNavigate() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.checkAuthStatus();
    if (mounted) {
      setState(() {
        _isInitialized = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    // Show splash screen while checking auth or before first frame
    if (!_isInitialized || authProvider.isLoading) {
      return const SplashScreen();
    }

    // Handle error state
    if (authProvider.errorMessage != null) {
      return _buildErrorScreen(context);
    }

    // Not authenticated → login
    if (!authProvider.isAuthenticated) {
      return const LoginScreen();
    }

    final user = authProvider.user!;

    // If role is 'pending' or displayName is missing → go to sign-up completion
    if (user.role == 'pending' || user.displayName == null || user.displayName!.isEmpty) {
      // Pass the email to pre-fill the sign-up form
      return SignUpScreen(preFilledEmail: user.email);
    }

    // Otherwise, show the appropriate dashboard
    return _buildDashboard(context, user.role);
  }

  Widget _buildErrorScreen(BuildContext context) {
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
                'Authentication Error',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                authProvider.errorMessage!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  authProvider.clearError();
                  setState(() {
                    _isInitialized = false;
                  });
                  _checkAuthAndNavigate();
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
    if (role == 'admin') {
      return const AdminDashboard();
    } else {
      return const CashierDashboard();
    }
  }
}