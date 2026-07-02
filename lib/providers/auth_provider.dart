import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final UserService _userService = UserService();

  AppUser? _user;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isChecking = false; // 🔒 Prevent overlapping checks

  AppUser? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _user != null;

  // ─── Login ──────────────────────────────────────────────────────────
  Future<bool> login(String email, String password) async {
    _setLoading(true);
    _clearError();
    try {
      final user = await _authService.signInWithEmailPassword(email, password);
      if (user != null) {
        _user = user;
        await _fetchUserProfile();
        _setLoading(false);
        return true;
      } else {
        _setError('Invalid credentials');
        _setLoading(false);
        return false;
      }
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  // ─── Sign Up (without OTP – fallback) ────────────────────────────
  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
    String? phone,
    String role = 'cashier',
  }) async {
    _setLoading(true);
    _clearError();
    try {
      final user = await _authService.signUpWithEmailPassword(
        email: email,
        password: password,
        name: name,
        phone: phone,
        role: role,
      );
      if (user != null) {
        _setLoading(false);
        return true;
      } else {
        _setError('Sign-up failed. Please try again.');
        _setLoading(false);
        return false;
      }
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  // ─── Send Magic Link ──────────────────────────────────────────────
  Future<void> sendMagicLink(String email) async {
    _setLoading(true);
    _clearError();
    try {
      await _authService.sendMagicLink(email);
      _setLoading(false);
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      rethrow;
    }
  }

  Future<void> sendOtp(String email) => sendMagicLink(email);

  Future<bool> verifyOtp(String email, String token) async {
    _setLoading(true);
    _clearError();
    try {
      final response = await _authService.verifyOtp(email, token);
      if (response.user != null) {
        await checkAuthStatus();
        _setLoading(false);
        return true;
      } else {
        _setLoading(false);
        return false;
      }
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  Future<bool> resendConfirmation(String email) async {
    _setLoading(true);
    _clearError();
    try {
      await _authService.resendConfirmationEmail(email);
      _setError('Confirmation email resent. Please check your inbox.');
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  Future<void> completeSignUp({
    required String displayName,
    required String phone,
    required String role,
    required String password,
  }) async {
    _setLoading(true);
    _clearError();
    try {
      final currentUser = await _authService.getCurrentUser();
      if (currentUser == null) {
        throw Exception('No authenticated user found. Please sign in first.');
      }

      await _authService.updateProfile(
        userId: currentUser.id,
        displayName: displayName,
        phone: phone,
        role: role,
      );

      await _authService.updatePassword(password);

      _user = await _authService.getCurrentUser();
      _setLoading(false);
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      rethrow;
    }
  }

  Future<void> logout() async {
    _setLoading(true);
    try {
      await _authService.signOut();
      _user = null;
      _setLoading(false);
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
    }
  }

  // ─── Check existing session (returns bool) ──────────────────────
  Future<bool> checkAuthStatus() async {
    if (_isChecking) return _user != null; // Prevent concurrent calls
    _isChecking = true;
    _setLoading(true);
    _clearError();
    try {
      if (kIsWeb) {
        final uri = Uri.base;
        final session = await _authService.getSessionFromUrl(uri);
        if (session != null) {
          debugPrint('✅ Magic link session captured');
        }
      }

      final user = await _authService.getCurrentUser();
      if (user != null) {
        _user = user;
        await _fetchUserProfile();
      } else {
        _user = null;
      }
      return _user != null;
    } catch (e) {
      _user = null;
      _setError(e.toString());
      return false;
    } finally {
      _isChecking = false;
      _setLoading(false);
    }
  }

  Future<void> _fetchUserProfile() async {
    if (_user == null) return;
    try {
      final profile = await _userService.fetchUserProfile(_user!.id);
      if (profile != null) {
        _user = _user!.copyWith(
          displayName: profile.displayName,
          avatarUrl: profile.avatarUrl,
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Failed to fetch user profile: $e');
    }
  }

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

  String getInitialRoute() {
    if (_user == null) return '/login';
    if (_user!.role == 'pending') return '/sign-up';
    return _user!.role == 'admin' ? '/admin-dashboard' : '/cashier-dashboard';
  }
}