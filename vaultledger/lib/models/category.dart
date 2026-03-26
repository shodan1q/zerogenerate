import 'package:flutter/material.dart';

class Category {
  final String id;
  final String nameZh;
  final String nameEn;
  final int iconCodePoint;
  final Color color;
  final bool isDefault;

  Category({
    required this.id,
    required this.nameZh,
    required this.nameEn,
    required this.iconCodePoint,
    required this.color,
    this.isDefault = true,
  });

  IconData get icon => IconData(iconCodePoint, fontFamily: 'MaterialIcons');

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nameZh': nameZh,
      'nameEn': nameEn,
      'iconCodePoint': iconCodePoint,
      'color': color.value,
      'isDefault': isDefault ? 1 : 0,
    };
  }

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'] as String,
      nameZh: map['nameZh'] as String,
      nameEn: map['nameEn'] as String,
      iconCodePoint: map['iconCodePoint'] as int,
      color: Color(map['color'] as int),
      isDefault: (map['isDefault'] as int) == 1,
    );
  }
}

class DefaultCategories {
  static final List<Category> all = [
    Category(
      id: 'food',
      nameZh: '\u9910\u996E',
      nameEn: 'Food',
      iconCodePoint: Icons.restaurant.codePoint,
      color: const Color(0xFFFF8A65),
    ),
    Category(
      id: 'transport',
      nameZh: '\u4EA4\u901A',
      nameEn: 'Transport',
      iconCodePoint: Icons.directions_car.codePoint,
      color: const Color(0xFF4FC3F7),
    ),
    Category(
      id: 'shopping',
      nameZh: '\u8D2D\u7269',
      nameEn: 'Shopping',
      iconCodePoint: Icons.shopping_bag.codePoint,
      color: const Color(0xFFBA68C8),
    ),
    Category(
      id: 'housing',
      nameZh: '\u4F4F\u623F',
      nameEn: 'Housing',
      iconCodePoint: Icons.home.codePoint,
      color: const Color(0xFF81C784),
    ),
    Category(
      id: 'entertainment',
      nameZh: '\u5A31\u4E50',
      nameEn: 'Entertainment',
      iconCodePoint: Icons.movie.codePoint,
      color: const Color(0xFFFFD54F),
    ),
    Category(
      id: 'health',
      nameZh: '\u533B\u7597',
      nameEn: 'Health',
      iconCodePoint: Icons.local_hospital.codePoint,
      color: const Color(0xFFE57373),
    ),
    Category(
      id: 'education',
      nameZh: '\u6559\u80B2',
      nameEn: 'Education',
      iconCodePoint: Icons.school.codePoint,
      color: const Color(0xFF64B5F6),
    ),
    Category(
      id: 'other',
      nameZh: '\u5176\u4ED6',
      nameEn: 'Other',
      iconCodePoint: Icons.more_horiz.codePoint,
      color: const Color(0xFF90A4AE),
    ),
  ];

  static Category findById(String id) {
    return all.firstWhere(
      (c) => c.id == id,
      orElse: () => all.last,
    );
  }
}
