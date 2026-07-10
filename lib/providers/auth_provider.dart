import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';
import '../services/notification_service_locator.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final UserService _userService = UserService();
  StreamSubscription<AuthState>? _authStateSubscription;
  Timer? _activityTimer; // ✅ New: periodic heartbeat to update last_activity_at

  AppUser? _user;
  bool _isLoading = false;
  String? _errorMessage;
  bool _initialized = false; // Prevents double init

  // Email verification state
  String? _verifyingEmail;
  bool _emailVerified = false;

  AppUser? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _user != null;
  bool get isEmailVerified => _emailVerified;
  String? get verifyingEmail => _verifyingEmail;

  AuthProvider() {
    _authStateSubscription = Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      final event = data.event;
      final session = data.session;
      debugPrint('🔄 Auth state change: $event');

      switch (event) {
        case AuthChangeEvent.signedIn:
          _handleSignedIn(session);
          break;
        case AuthChangeEvent.signedOut:
          _handleSignedOut();
          break;
        case AuthChangeEvent.tokenRefreshed:
          debugPrint('🔑 Token refreshed – ignoring');
          break;
        case AuthChangeEvent.userUpdated:
          if (session != null && _user != null && session.user.id == _user!.id) {
            _fetchUserProfile();
          }
          break;
        default:
          break;
      }
    });
  }

  @override
  void dispose() {
    _activityTimer?.cancel(); // ✅ Cancel timer on dispose
    _authStateSubscription?.cancel();
    super.dispose();
  }

  // ─── Cross‑tab handlers ─────────────────────────────────────────
  Future<void> _handleSignedIn(Session? session) async {
    if (session == null || _initialized) return;
    _initialized = true;
    try {
      final user = await _authService.getCurrentUser();
      if (user != null) {
        _user = user;
        await _fetchUserProfile();
        await _userService.updateLastLogin(_user!.id);
        await _userService.updateLastActivity(_user!.id); // ✅ Update activity on sign‑in
        _startActivityTimer(); // ✅ Start periodic heartbeat
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error handling cross‑tab sign‑in: $e');
    } finally {
      _initialized = false;
    }
  }

  Future<void> _handleSignedOut() async {
    debugPrint('🚪 Cross‑tab sign‑out detected');
    _activityTimer?.cancel(); // ✅ Stop timer on sign‑out
    _activityTimer = null;
    _user = null;
    _verifyingEmail = null;
    _emailVerified = false;
    _initialized = false;
    notifyListeners();
  }

  // ─── Login ──────────────────────────────────────────────────────────
  Future<bool> login(String email, String password) async {
    _setLoading(true);
    _clearError();
    try {
      final user = await _authService.signInWithEmailPassword(email, password);
      if (user != null) {
        _user = user;
        await _fetchUserProfile();
        await _userService.updateLastLogin(_user!.id);
        await _userService.updateLastActivity(_user!.id); // ✅ Update activity on login
        _startActivityTimer(); // ✅ Start periodic heartbeat
        _setLoading(false);
        return true;
      } else {
        _setError('Invalid credentials');
        _setLoading(false);
        return false;
      }
    } catch (e) {
      String message = 'Login failed. Please try again.';
      if (e.toString().contains('Invalid login credentials')) {
        message = 'Invalid email or password.';
      } else if (e.toString().contains('email not confirmed')) {
        message = 'Please verify your email before logging in.';
      }
      _setError(message);
      _setLoading(false);
      return false;
    }
  }

  // ─── Step 1: Send verification email (magic link) ──────────────
  Future<bool> sendEmailVerification(String email) async {
    _setLoading(true);
    _clearError();
    try {
      if (!email.toLowerCase().endsWith('@gmail.com')) {
        _setError('Only Gmail addresses are allowed');
        _setLoading(false);
        return false;
      }
      await _authService.sendMagicLink(email);
      _verifyingEmail = email;
      _emailVerified = false;
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  // ─── Check if the current session matches the verifying email ──
  Future<bool> checkEmailVerification() async {
    if (_verifyingEmail == null) return false;
    try {
      final session = _authService.currentSession;
      if (session != null) {
        final userEmail = session.user.email;
        if (userEmail != null && userEmail == _verifyingEmail) {
          _emailVerified = true;
          final user = await _authService.getCurrentUser();
          if (user != null) {
            _user = user;
            await _fetchUserProfile();
          }
          notifyListeners();
          return true;
        }
      }
      return false;
    } catch (e) {
      debugPrint('Error checking verification: $e');
      return false;
    }
  }

  // ─── Step 2: Complete sign‑up (set password + profile) ──────────
  Future<bool> completeSignUp({
    required String name,
    required String email,
    required String password,
    String? phone,
    String role = 'cashier',
  }) async {
    _setLoading(true);
    _clearError();
    try {
      if (_user == null) {
        final user = await _authService.getCurrentUser();
        if (user != null) {
          _user = user;
          await _fetchUserProfile();
        } else {
          _setError('User not found. Please try again.');
          _setLoading(false);
          return false;
        }
      }

      if (_user!.role == 'pending' && _user!.email == email) {
        debugPrint('✅ User is pending and email matches – skipping verification check.');
        _emailVerified = true;
        _verifyingEmail = email;
      } else if (!_emailVerified || email != _verifyingEmail) {
        _setError('Email not verified. Please verify your email first.');
        _setLoading(false);
        return false;
      }

      await _authService.updatePassword(password);
      await _authService.updateProfile(
        userId: _user!.id,
        displayName: name,
        phone: phone ?? '',
        role: role,
        avatarUrl: null,
      );

      await _authService.signOut();

      // ─── System notification for new user registration ──────────
      try {
        await NotificationServiceLocator.I.addNotification(
          title: 'New User Registration',
          message: '$name ($email) registered as $role.',
          icon: 'userPlus',
          color: 'primary',
        );
      } catch (e) {
        debugPrint('⚠️ Failed to add new user notification: $e');
      }

      _user = null;
      _emailVerified = false;
      _verifyingEmail = null;
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  // ─── Logout ────────────────────────────────────────────────────────
  Future<void> logout() async {
    _setLoading(true);
    try {
      // ✅ Clear last_activity to mark offline before signing out
      if (_user != null) {
        await _userService.clearLastActivity(_user!.id);
      }
      // Stop the heartbeat timer
      _activityTimer?.cancel();
      _activityTimer = null;
      await _authService.signOut();
      _user = null;
      _verifyingEmail = null;
      _emailVerified = false;
      _setLoading(false);
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
    }
  }

  // ─── Check existing session ──────────────────────────────────────
  Future<bool> checkAuthStatus() async {
    // Avoid re‑checking if we already have a valid user
    if (_user != null && _initialized) return true;

    _setLoading(true);
    _clearError();
    try {
      final user = await _authService.getCurrentUser();
      if (user != null) {
        _user = user;
        await _fetchUserProfile();
        if (_user?.role == 'pending') {
          _emailVerified = true;
          _verifyingEmail = _user!.email;
          debugPrint('✅ Email verified for pending user: ${_user!.email}');
        }
        _initialized = true;
        // ✅ Update activity on every auth check (page refresh, navigation)
        await _userService.updateLastActivity(_user!.id);
        _startActivityTimer(); // ✅ Start heartbeat if not already running
      } else {
        _user = null;
        _initialized = false;
        _activityTimer?.cancel();
        _activityTimer = null;
      }
      return _user != null;
    } catch (e) {
      _user = null;
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ─── Periodic heartbeat to keep last_activity_at fresh ────────────
  void _startActivityTimer() {
    _activityTimer?.cancel(); // Cancel any existing timer
    // Update every 45 seconds to keep activity fresh (within 2‑minute threshold)
    _activityTimer = Timer.periodic(const Duration(seconds: 45), (timer) async {
      if (_user != null) {
        await _userService.updateLastActivity(_user!.id);
        debugPrint('💓 Heartbeat: updated last_activity_at for ${_user!.email}');
      } else {
        timer.cancel();
        _activityTimer = null;
      }
    });
  }

  // ─── Public setter to manually set verification state ────────────
  void setVerificationState(String email, {bool verified = true}) {
    _emailVerified = verified;
    _verifyingEmail = email;
    notifyListeners();
    debugPrint('🔄 setVerificationState: email=$email, verified=$verified');
  }

  // ─── Refresh user profile ────────────────────────────────────────
  Future<void> refreshUser() async {
    if (_user == null) return;
    try {
      final profile = await _userService.fetchUserProfile(_user!.id);
      if (profile != null) {
        _user = _user!.copyWith(
          displayName: profile.displayName,
          avatarUrl: profile.avatarUrl,
          role: profile.role,
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Failed to refresh user profile: $e');
    }
  }

  // ─── Fetch full profile ──────────────────────────────────────────
  Future<void> _fetchUserProfile() async {
    if (_user == null) return;
    try {
      final profile = await _userService.fetchUserProfile(_user!.id);
      if (profile != null) {
        final oldRole = _user!.role;
        final newRole = profile.role;
        if (oldRole != newRole) {
          debugPrint('⚠️ Role change detected in _fetchUserProfile: $oldRole → $newRole for user ${_user!.email}');
        } else {
          debugPrint('✅ _fetchUserProfile: role unchanged ($oldRole) for user ${_user!.email}');
        }

        _user = _user!.copyWith(
          displayName: profile.displayName,
          avatarUrl: profile.avatarUrl,
          role: profile.role,
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Failed to fetch user profile: $e');
    }
  }

  // ─── Setters ──────────────────────────────────────────────────────
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String? error) {
    _errorMessage = error;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void setError(String error) {
    _errorMessage = error;
    notifyListeners();
  }

  void resetVerification() {
    _verifyingEmail = null;
    _emailVerified = false;
    notifyListeners();
  }

  // ─── Route resolution ────────────────────────────────────────────
  String getInitialRoute() {
    if (_user == null) return '/login';
    if (_user!.role == 'pending') return '/signup';
    return _user!.role == 'admin' ? '/admin-dashboard' : '/cashier-dashboard';
  }
}