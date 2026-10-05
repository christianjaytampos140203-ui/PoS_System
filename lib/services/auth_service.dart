import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/app_user.dart';

/// Raised when Supabase Auth has a valid/usable session but an application
/// profile operation cannot be completed.
class ProfileServiceException implements Exception {
  final String message;
  final String? functionName;
  final int? status;
  final Object? details;

  const ProfileServiceException(
    this.message, {
    this.functionName,
    this.status,
    this.details,
  });

  @override
  String toString() => message;
}

/// Internal wrapper used to preserve Edge Function status/data instead of
/// collapsing every failure into `null`.
class _EdgeFunctionException implements Exception {
  final String functionName;
  final int status;
  final Object? data;
  final Object cause;

  const _EdgeFunctionException({
    required this.functionName,
    required this.status,
    required this.data,
    required this.cause,
  });

  bool get looksLikeJwtValidationFailure {
    final text = '$data $cause'.toLowerCase();
    return text.contains('pgrst303') ||
        text.contains('jwt issued at future') ||
        text.contains('jwt');
  }

  @override
  String toString() =>
      'Edge function $functionName failed with HTTP $status: $data';
}

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Session? get currentSession => _supabase.auth.currentSession;

  String _normalizeEmail(String value) {
    return value.trim().toLowerCase();
  }

  Map<String, dynamic> _asMap(Object? data) {
    if (data is Map<String, dynamic>) {
      return data;
    }
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return <String, dynamic>{};
  }

  Future<Map<String, dynamic>> _invokeEdgeFunctionOnce(
    String functionName,
    Map<String, dynamic> body,
  ) async {
    try {
      final response = await _supabase.functions
          .invoke(
            functionName,
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      final data = response.data;

      if (response.status < 200 || response.status >= 300) {
        throw _EdgeFunctionException(
          functionName: functionName,
          status: response.status,
          data: data,
          cause: 'HTTP ${response.status}',
        );
      }

      if (data == null) {
        return <String, dynamic>{};
      }

      return _asMap(data);
    } on FunctionException catch (e) {
      throw _EdgeFunctionException(
        functionName: functionName,
        status: e.status,
        data: e.details,
        cause: e,
      );
    } on _EdgeFunctionException {
      rethrow;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> _refreshSessionAfterAuthFailure() async {
    try {
      final result = await _supabase.auth.refreshSession();
      if (result.session == null) {
        throw const AuthException(
          'Unable to refresh the authentication session.',
        );
      }
    } on AuthException {
      rethrow;
    } catch (e) {
      rethrow;
    }
  }

  /// Calls an authenticated user Edge Function.
  /// A single automatic session refresh/retry is performed for 401/403
  /// or JWT validation failures such as PGRST303.
  Future<Map<String, dynamic>> _invokeAuthenticatedEdgeFunction(
    String functionName,
    Map<String, dynamic> body, {
    bool retryOnAuthFailure = true,
  }) async {
    try {
      return await _invokeEdgeFunctionOnce(
        functionName,
        body,
      );
    } on _EdgeFunctionException catch (firstError) {
      final retryable =
          firstError.status == 401 ||
          firstError.status == 403 ||
          firstError.looksLikeJwtValidationFailure;

      if (!retryOnAuthFailure || !retryable) {
        rethrow;
      }

      await _refreshSessionAfterAuthFailure();
      return _invokeEdgeFunctionOnce(
        functionName,
        body,
      );
    }
  }

  ProfileServiceException _profileError(
    String functionName,
    Object error,
  ) {
    if (error is _EdgeFunctionException) {
      return ProfileServiceException(
        'Profile service unavailable. Please try again.',
        functionName: functionName,
        status: error.status,
        details: error.data,
      );
    }
    return ProfileServiceException(
      'Profile service unavailable. Please try again.',
      functionName: functionName,
      details: error,
    );
  }

  // ─── Sign In with Email/Password ──────────────────────────────
  Future<AppUser> signInWithEmailPassword(
    String email,
    String password,
  ) async {
    final normalizedEmail = _normalizeEmail(email);

    if (normalizedEmail.isEmpty) {
      throw const AuthException('Email is required.');
    }
    if (password.isEmpty) {
      throw const AuthException('Password is required.');
    }

    try {
      final response = await _supabase.auth.signInWithPassword(
        email: normalizedEmail,
        password: password,
      );

      final user = response.user;
      if (user == null) {
        throw const AuthException(
          'Authentication succeeded but no user session was returned.',
        );
      }

      return await _getOrCreateProfile(user);
    } on AuthException {
      rethrow;
    } on ProfileServiceException {
      rethrow;
    } catch (e) {
      throw ProfileServiceException(
        'Authentication succeeded, but your account profile could not be loaded.',
        details: e,
      );
    }
  }

  // ─── Send Magic Link ──────────────────────────────────────────
  Future<void> sendMagicLink(String email) async {
    final normalizedEmail = _normalizeEmail(email);
    if (normalizedEmail.isEmpty) {
      throw const AuthException('Email is required.');
    }

    try {
      await _supabase.auth.signInWithOtp(email: normalizedEmail);
    } on AuthException {
      rethrow;
    } catch (e) {
      throw Exception('Failed to send magic link: $e');
    }
  }

  // ─── Update Password ──────────────────────────────────────────
  Future<void> updatePassword(String newPassword) async {
    if (newPassword.isEmpty) {
      throw const AuthException('Password is required.');
    }

    try {
      await _supabase.auth.updateUser(UserAttributes(password: newPassword));
    } on AuthException {
      rethrow;
    } catch (e) {
      throw Exception('Failed to set password: $e');
    }
  }

  // ─── Update Profile ──────────────────────────────────────────
  Future<void> updateProfile({
    required String userId,
    required String displayName,
    required String phone,
    required String role,
    String? avatarUrl,
  }) async {
    final sessionUser = _supabase.auth.currentUser;
    if (sessionUser == null) {
      throw const AuthException('You must be authenticated to update a profile.');
    }
    if (sessionUser.id != userId) {
      throw const AuthException('You are not authorized to update this profile.');
    }

    final data = <String, dynamic>{
      'display_name': displayName.trim(),
      'phone': phone.trim(),
      'role': role,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    if (avatarUrl != null && avatarUrl.isNotEmpty) {
      data['avatar_url'] = avatarUrl;
    }

    Future<void> performUpdate() async {
      await _supabase.from('profiles').update(data).eq('id', userId);
    }

    try {
      await performUpdate();
    } on PostgrestException catch (e) {
      final lower = '${e.code} ${e.message}'.toLowerCase();
      if (lower.contains('pgrst303') ||
          lower.contains('jwt issued at future') ||
          e.code == 'PGRST301') {
        try {
          await _refreshSessionAfterAuthFailure();
          await performUpdate();
          return;
        } on AuthException {
          rethrow;
        } on PostgrestException {
          rethrow;
        }
      }
      rethrow;
    } catch (e) {
      rethrow;
    }
  }

  // ─── Sign Out (local scope) ──────────────────────────────────
  Future<void> signOut() async {
    try {
      await _supabase.auth.signOut(scope: SignOutScope.local);
    } on AuthException {
      rethrow;
    }
  }

  // ─── Sign Out All Devices ────────────────────────────────────
  Future<void> signOutAllDevices() async {
    try {
      await _supabase.auth.signOut(scope: SignOutScope.global);
    } on AuthException {
      rethrow;
    }
  }

  // ─── Get Current User ────────────────────────────────────────
  Future<AppUser?> getCurrentUser() async {
    final session = _supabase.auth.currentSession;
    if (session == null) return null;
    final user = session.user;
    return _getOrCreateProfile(user);
  }

  // ─── Helper: Get or create profile ───────────────────────────
  Future<AppUser> _getOrCreateProfile(User user) async {
    final email = user.email?.trim().toLowerCase();
    if (email == null || email.isEmpty) {
      throw const ProfileServiceException(
        'Authenticated account does not have an email address.',
      );
    }

    try {
      final profileData = await _invokeAuthenticatedEdgeFunction(
        'get-profile',
        {'userId': user.id},
      );

      if (profileData['found'] == false) {
        return await _createMissingProfile(user, email);
      }

      final role = profileData['role'];
      if (role is! String || role.trim().isEmpty) {
        throw const ProfileServiceException(
          'Your profile is missing a valid role.',
        );
      }

      return AppUser(
        id: user.id,
        email: email,
        role: role,
        displayName: profileData['display_name'] as String?,
        avatarUrl: profileData['avatar_url'] as String?,
      );
    } on _EdgeFunctionException catch (e) {
      if (e.status == 404) {
        return await _createMissingProfile(user, email);
      }
      throw _profileError('get-profile', e);
    } on ProfileServiceException {
      rethrow;
    } catch (e) {
      throw _profileError('get-profile', e);
    }
  }

  Future<AppUser> _createMissingProfile(
    User user,
    String email,
  ) async {
    final metadata = user.userMetadata ?? <String, dynamic>{};
    final nameFromMetadata = metadata['name'];
    final phoneFromMetadata = metadata['phone'];

    final data = <String, dynamic>{
      'userId': user.id,
      'name': nameFromMetadata is String && nameFromMetadata.trim().isNotEmpty
          ? nameFromMetadata.trim()
          : email.split('@').first,
      'phone': phoneFromMetadata is String ? phoneFromMetadata.trim() : '',
    };

    try {
      final profileData = await _invokeAuthenticatedEdgeFunction(
        'create-profile',
        data,
      );

      final role = profileData['role'];
      if (role is! String || role.trim().isEmpty) {
        throw const ProfileServiceException(
          'The newly created profile did not return a valid role.',
        );
      }

      return AppUser(
        id: user.id,
        email: email,
        role: role,
        displayName: profileData['display_name'] as String?,
        avatarUrl: profileData['avatar_url'] as String?,
      );
    } on ProfileServiceException {
      rethrow;
    } catch (e) {
      throw _profileError('create-profile', e);
    }
  }
}