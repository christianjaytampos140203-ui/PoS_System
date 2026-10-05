class AppUser {
  final String id;
  final String email;
  final String role; // 'admin' or 'cashier' or 'pending'
  final String? displayName;
  final String? avatarUrl;
  final String? phone;
  final DateTime? lastLoginAt;
  final DateTime? createdAt;
  final int? failedLoginAttempts;
  final DateTime? lockedUntil;

  AppUser({
    required this.id,
    required this.email,
    required this.role,
    this.displayName,
    this.avatarUrl,
    this.phone,
    this.lastLoginAt,
    this.createdAt,
    this.failedLoginAttempts,
    this.lockedUntil,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as String,
      email: json['email'] as String,
      role: json['role'] as String,
      displayName: json['display_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      phone: json['phone'] as String?,
      lastLoginAt: json['last_login_at'] != null
          ? DateTime.parse(json['last_login_at'])
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
      failedLoginAttempts: json['failed_login_attempts'] as int?,
      lockedUntil: json['locked_until'] != null
          ? DateTime.parse(json['locked_until'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'id': id,
      'email': email,
      'role': role,
    };
    if (displayName != null && displayName!.isNotEmpty) {
      data['display_name'] = displayName;
    }
    if (avatarUrl != null && avatarUrl!.isNotEmpty) {
      data['avatar_url'] = avatarUrl;
    }
    if (phone != null && phone!.isNotEmpty) {
      data['phone'] = phone;
    }
    if (lastLoginAt != null) {
      data['last_login_at'] = lastLoginAt!.toIso8601String();
    }
    if (createdAt != null) {
      data['created_at'] = createdAt!.toIso8601String();
    }
    if (failedLoginAttempts != null) {
      data['failed_login_attempts'] = failedLoginAttempts;
    }
    if (lockedUntil != null) {
      data['locked_until'] = lockedUntil!.toIso8601String();
    }
    return data;
  }

  AppUser copyWith({
    String? id,
    String? email,
    String? role,
    String? displayName,
    String? avatarUrl,
    String? phone,
    DateTime? lastLoginAt,
    DateTime? createdAt,
    int? failedLoginAttempts,
    DateTime? lockedUntil,
  }) {
    return AppUser(
      id: id ?? this.id,
      email: email ?? this.email,
      role: role ?? this.role,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      phone: phone ?? this.phone,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      createdAt: createdAt ?? this.createdAt,
      failedLoginAttempts: failedLoginAttempts ?? this.failedLoginAttempts,
      lockedUntil: lockedUntil ?? this.lockedUntil,
    );
  }

  @override
  String toString() {
    return 'AppUser(id: $id, email: $email, role: $role, displayName: $displayName, avatarUrl: $avatarUrl, phone: $phone, lastLoginAt: $lastLoginAt, createdAt: $createdAt, failedLoginAttempts: $failedLoginAttempts, lockedUntil: $lockedUntil)';
  }
}