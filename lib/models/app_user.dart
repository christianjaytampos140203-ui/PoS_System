class AppUser {
  final String id;
  final String email;
  final String role; // 'admin' or 'cashier'
  final String? displayName;
  final String? avatarUrl;

  AppUser({
    required this.id,
    required this.email,
    required this.role,
    this.displayName,
    this.avatarUrl,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as String,
      email: json['email'] as String,
      role: json['role'] as String,
      displayName: json['display_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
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
    return data;
  }

  AppUser copyWith({
    String? id,
    String? email,
    String? role,
    String? displayName,
    String? avatarUrl,
  }) {
    return AppUser(
      id: id ?? this.id,
      email: email ?? this.email,
      role: role ?? this.role,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }

  @override
  String toString() {
    return 'AppUser(id: $id, email: $email, role: $role, displayName: $displayName, avatarUrl: $avatarUrl)';
  }
}