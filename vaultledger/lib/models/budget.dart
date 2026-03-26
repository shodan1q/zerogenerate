class Budget {
  final String id;
  final String categoryId;
  final String monthKey;
  final double limitAmount;

  Budget({
    required this.id,
    required this.categoryId,
    required this.monthKey,
    required this.limitAmount,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'categoryId': categoryId,
      'monthKey': monthKey,
      'limitAmount': limitAmount,
    };
  }

  factory Budget.fromMap(Map<String, dynamic> map) {
    return Budget(
      id: map['id'] as String,
      categoryId: map['categoryId'] as String,
      monthKey: map['monthKey'] as String,
      limitAmount: (map['limitAmount'] as num).toDouble(),
    );
  }

  Budget copyWith({
    String? id,
    String? categoryId,
    String? monthKey,
    double? limitAmount,
  }) {
    return Budget(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      monthKey: monthKey ?? this.monthKey,
      limitAmount: limitAmount ?? this.limitAmount,
    );
  }
}
