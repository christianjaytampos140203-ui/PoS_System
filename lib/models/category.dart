class Category {
  final String id;
  final String name;
  final String? description;
  final DateTime createdAt;
  final bool isArchived; // NEW

  Category({
    required this.id,
    required this.name,
    this.description,
    required this.createdAt,
    this.isArchived = false,
  });

  factory Category.fromJson(Map<String, dynamic> json) => Category(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
        isArchived: json['is_archived'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'description': description,
        'is_archived': isArchived,
      };

  Category copyWith({
    String? id,
    String? name,
    String? description,
    DateTime? createdAt,
    bool? isArchived,
  }) {
    return Category(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      isArchived: isArchived ?? this.isArchived,
    );
  }
}