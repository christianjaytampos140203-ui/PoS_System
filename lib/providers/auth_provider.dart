// lib/providers/auth_provider.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/notification_service_locator.dart';
import '../services/user_service.dart';
import '../services/status_service.dart'; // NEW: for session logging
import '../utils/logger.dart'; // NEW

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final UserService _userService = UserService();
  final StatusService _statusService = StatusService(); // NEW

  StreamSubscription<AuthState>? _authStateSubscription;
  Timer? _activityTimer;
  static const Duration _activityInterval = Duration(seconds: 60); // was 45

  AppUser? _user;
  bool _isLoading = false;
  String? _errorMessage;
  bool _initialized = false;

  bool _loginInProgress = false;
  bool _signedInHandlerRunning = false;

  String? _verifyingEmail;
  bool _emailVerified = false;

  AppUser? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _user != null;
  bool get isEmailVerified => _emailVerified;
  String? get verifyingEmail => _verifyingEmail;
  bool get hasSession => _authService.currentSession != null;

  AuthProvider() {
    _authStateSubscription = Supabase.instance.client.auth.onAuthStateChange.listen(
      (data) {
        final event = data.event;
        final session = data.session;

        switch (event) {
          case AuthChangeEvent.initialSession:
            break;
          case AuthChangeEvent.signedIn:
            unawaited(_handleSignedIn(session));
            break;
          case AuthChangeEvent.signedOut:
            unawaited(_handleSignedOut());
            break;
          case AuthChangeEvent.tokenRefreshed:
            break;
          case AuthChangeEvent.userUpdated:
            if (session != null && _user != null && session.user.id == _user!.id) {
              unawaited(_fetchUserProfile());
            }
            break;
          case AuthChangeEvent.passwordRecovery:
            break;
          default:
            break;
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        // silent
      },
    );
  }

  @override
  void dispose() {
    _activityTimer?.cancel();
    _authStateSubscription?.cancel();
    super.dispose();
  }

  Future<void> _handleSignedIn(Session? session) async {
    if (session == null) return;
    if (_loginInProgress || _signedInHandlerRunning) return;

    _signedInHandlerRunning = true;
    try {
      final user = await _authService.getCurrentUser();
      if (user == null) return;

      _user = user;
      _initialized = true;

      await _userService.updateLastLogin(_user!.id);
      await _userService.updateLastActivity(_user!.id);

      // Log session start in cashier_sessions
      if (_user!.role == 'cashier' || _user!.role == 'admin') {
        await _statusService.logSessionStart(_user!.id);
      }

      if (_user!.role == 'pending') {
        _emailVerified = true;
        _verifyingEmail = _user!.email;
      } else {
        _emailVerified = true;
      }

      _startActivityTimer();
      notifyListeners();
    } on ProfileServiceException catch (e) {
      _setError(e.toString());
    } on AuthException catch (e) {
      _setError(e.message);
    } catch (e) {
      _setError('Unable to load your account right now.');
    } finally {
      _signedInHandlerRunning = false;
      notifyListeners();
    }
  }

  Future<void> _handleSignedOut() async {
    _activityTimer?.cancel();
    _activityTimer = null;

    // Log session end if user was logged in
    if (_user != null) {
      try {
        await _statusService.logSessionEnd(_user!.id);
      } catch (e) {
        // silent
      }
    }

    _user = null;
    _verifyingEmail = null;
    _emailVerified = false;
    _initialized = false;
    notifyListeners();
  }

  Future<bool> _checkLockStatus(String email) async {
    final normalizedEmail = _normalizeEmail(email);
    if (normalizedEmail.isEmpty) return false;

    try {
      final response = await Supabase.instance.client.functions
          .invoke('pre-check-lock', body: {'email': normalizedEmail})
          .timeout(const Duration(seconds: 10));

      if (response.status < 200 || response.status >= 300) return false;

      final raw = response.data;
      final data = raw is Map<String, dynamic>
          ? raw
          : raw is Map
              ? Map<String, dynamic>.from(raw)
              : <String, dynamic>{};

      return data['locked'] == true;
    } catch (e) {
      return false;
    }
  }

  Future<void> _recordLoginAttempt(String email, bool success) async {
    final normalizedEmail = _normalizeEmail(email);
    if (normalizedEmail.isEmpty) return;

    try {
      await Supabase.instance.client.functions
          .invoke('record-login-attempt', body: {'email': normalizedEmail, 'success': success})
          .timeout(const Duration(seconds: 10));
    } catch (e) {
      // silent
    }
  }

  Future<bool> login(String email, String password) async {
    if (_loginInProgress) return false;

    _loginInProgress = true;
    _setLoading(true);
    _clearError();

    final normalizedEmail = _normalizeEmail(email);

    try {
      if (normalizedEmail.isEmpty) {
        _setError('Please enter your email.');
        return false;
      }
      if (password.isEmpty) {
        _setError('Please enter your password.');
        return false;
      }

      final locked = await _checkLockStatus(normalizedEmail);
      if (locked) {
        _setError('Account is temporarily locked due to too many failed attempts. Please try again after 15 minutes.');
        return false;
      }

      try {
        final authenticatedUser = await _authService.signInWithEmailPassword(normalizedEmail, password);

        _user = authenticatedUser;
        _initialized = true;
        _emailVerified = authenticatedUser.role != 'pending';

        if (authenticatedUser.role == 'pending') {
          _verifyingEmail = authenticatedUser.email;
        } else {
          _verifyingEmail = null;
        }

        await _recordLoginAttempt(normalizedEmail, true);
        await _userService.updateLastLogin(_user!.id);
        await _userService.updateLastActivity(_user!.id);

        // Log session start for cashier/admin
        if (_user!.role == 'cashier' || _user!.role == 'admin') {
          await _statusService.logSessionStart(_user!.id);
        }

        _startActivityTimer();

        notifyListeners();
        return true;
      } on AuthException catch (e) {
        await _recordLoginAttempt(normalizedEmail, false);
        final lower = e.message.toLowerCase();
        if (lower.contains('invalid login credentials')) {
          _setError('Invalid email or password.');
        } else if (lower.contains('email not confirmed')) {
          _setError('Please verify your email before logging in.');
        } else {
          _setError(e.message);
        }
        return false;
      } on ProfileServiceException catch (e) {
        _setError(e.toString());
        return false;
      } catch (e) {
        _setError('Login service is temporarily unavailable. Please try again.');
        return false;
      }
    } finally {
      _loginInProgress = false;
      _setLoading(false);
    }
  }

  Future<bool> sendEmailVerification(String email) async {
    _setLoading(true);
    _clearError();

    try {
      final normalizedEmail = _normalizeEmail(email);
      if (!normalizedEmail.endsWith('@gmail.com')) {
        _setError('Only Gmail addresses are allowed.');
        return false;
      }

      await _authService.sendMagicLink(normalizedEmail);
      _verifyingEmail = normalizedEmail;
      _emailVerified = false;
      return true;
    } on AuthException catch (e) {
      _setError(e.message);
      return false;
    } catch (e) {
      _setError('Failed to send verification email.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> checkEmailVerification() async {
    final verifyingEmail = _verifyingEmail;
    if (verifyingEmail == null) return false;

    try {
      final normalizedExpected = _normalizeEmail(verifyingEmail);
      final session = _authService.currentSession;
      if (session == null) return false;

      final userEmail = session.user.email;
      if (userEmail == null || _normalizeEmail(userEmail) != normalizedExpected) {
        return false;
      }

      _emailVerified = true;

      final user = await _authService.getCurrentUser();
      if (user != null) {
        _user = user;
        _initialized = true;
        await _fetchUserProfile();
        _startActivityTimer();
      }

      notifyListeners();
      return true;
    } on ProfileServiceException catch (e) {
      _setError(e.toString());
      return false;
    } catch (e) {
      return false;
    }
  }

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
        if (user == null) {
          _setError('User not found. Please try again.');
          return false;
        }
        _user = user;
      }

      final normalizedEmail = _normalizeEmail(email);

      if (_user!.role == 'pending' && _normalizeEmail(_user!.email) == normalizedEmail) {
        _emailVerified = true;
        _verifyingEmail = normalizedEmail;
      } else if (!_emailVerified || _normalizeEmail(_verifyingEmail ?? '') != normalizedEmail) {
        _setError('Email not verified. Please verify your email first.');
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

      try {
        await NotificationServiceLocator.I.addNotification(
          title: 'New User Registration',
          message: '$name ($normalizedEmail) registered as $role.',
          icon: 'userPlus',
          color: 'primary',
        );
      } catch (e) {
        // silent
      }

      _user = null;
      _emailVerified = false;
      _verifyingEmail = null;
      _initialized = false;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _setError(e.message);
      return false;
    } on ProfileServiceException catch (e) {
      _setError(e.toString());
      return false;
    } catch (e) {
      _setError('Unable to complete registration. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> logout() async {
    await _performLogout(scope: SignOutScope.local);
  }

  Future<void> logoutAllDevices() async {
    await _performLogout(scope: SignOutScope.global);
  }

  Future<void> _performLogout({required SignOutScope scope}) async {
    _setLoading(true);

    try {
      final currentUser = _user;
      if (currentUser != null) {
        try {
          await _userService.clearLastActivity(currentUser.id);
          // Log session end before logging out
          await _statusService.logSessionEnd(currentUser.id);
        } catch (e) {
          // silent
        }
      }

      _activityTimer?.cancel();
      _activityTimer = null;

      if (scope == SignOutScope.global) {
        await _authService.signOutAllDevices();
      } else {
        await _authService.signOut();
      }

      _user = null;
      _verifyingEmail = null;
      _emailVerified = false;
      _initialized = false;
      _loginInProgress = false;

      await _clearLocalPersistentData();
      notifyListeners();
    } on AuthException catch (e) {
      _user = null;
      _verifyingEmail = null;
      _emailVerified = false;
      _initialized = false;
      _loginInProgress = false;
      _setError('Logout failed: ${e.message}');
    } catch (e) {
      _user = null;
      _verifyingEmail = null;
      _emailVerified = false;
      _initialized = false;
      _loginInProgress = false;
      _setError('Logout failed. Please try again.');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> _clearLocalPersistentData() async {
    // placeholder
  }

  Future<bool> checkAuthStatus() async {
    if (_user != null && _initialized) return true;

    _setLoading(true);
    _clearError();

    try {
      final session = _authService.currentSession;
      if (session == null) {
        _user = null;
        _initialized = false;
        _activityTimer?.cancel();
        _activityTimer = null;
        return false;
      }

      final user = await _authService.getCurrentUser();
      if (user == null) {
        _user = null;
        _initialized = false;
        return false;
      }

      _user = user;
      _initialized = true;

      if (_user!.role == 'pending') {
        _emailVerified = true;
        _verifyingEmail = _user!.email;
      } else {
        _emailVerified = true;
        _verifyingEmail = null;
      }

      await _userService.updateLastActivity(_user!.id);
      _startActivityTimer();
      notifyListeners();
      return true;
    } on ProfileServiceException catch (e) {
      _initialized = false;
      _setError(e.toString());
      return false;
    } on AuthException catch (e) {
      _user = null;
      _initialized = false;
      _setError(e.message);
      return false;
    } catch (e) {
      _initialized = false;
      _setError('Unable to restore your session right now.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void _startActivityTimer() {
    _activityTimer?.cancel();
    _activityTimer = Timer.periodic(
      _activityInterval,
      (timer) async {
        final currentUser = _user;
        if (currentUser == null) {
          timer.cancel();
          _activityTimer = null;
          return;
        }
        try {
          await _userService.updateLastActivity(currentUser.id);
        } catch (e) {
          // silent
        }
      },
    );
  }

  void setVerificationState(String email, {bool verified = true}) {
    _emailVerified = verified;
    _verifyingEmail = _normalizeEmail(email);
    notifyListeners();
  }

  Future<void> refreshUser() async {
    final currentUser = _user;
    if (currentUser == null) return;

    try {
      final refreshedUser = await _authService.getCurrentUser();
      if (refreshedUser == null) return;
      _user = refreshedUser;
      if (_user!.role == 'pending') {
        _verifyingEmail = _user!.email;
      }
      notifyListeners();
    } catch (e) {
      // silent
    }
  }

  Future<bool> _fetchUserProfile() async {
    final currentUser = _user;
    if (currentUser == null) return false;

    try {
      final refreshedUser = await _authService.getCurrentUser();
      if (refreshedUser == null) return false;

      _user = refreshedUser;
      notifyListeners();
      return true;
    } catch (e) {
      return false;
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

  void setError(String error) {
    _errorMessage = error;
    notifyListeners();
  }

  void resetVerification() {
    _verifyingEmail = null;
    _emailVerified = false;
    notifyListeners();
  }

  String getInitialRoute() {
    if (_user == null) return '/login';
    if (_user!.role == 'pending') return '/signup';
    return _user!.role == 'admin' ? '/admin-dashboard' : '/cashier-dashboard';
  }

  String _normalizeEmail(String email) {
    return email.trim().toLowerCase();
  }
}