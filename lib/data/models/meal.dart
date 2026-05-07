const Object _sentinel = Object();

class Meal {
  const Meal({
    required this.id,
    required this.userId,
    required this.name,
    this.notes,
    required this.components,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Meal.fromJson(Map<String, dynamic> j) => Meal(
        id: j['id'] as int,
        userId: j['user_id'] as int,
        name: j['name'] as String,
        notes: j['notes'] as String?,
        components: (j['components'] as List<dynamic>)
            .map((e) => MealComponent.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
        createdAt: DateTime.parse(j['created_at'] as String),
        updatedAt: DateTime.parse(j['updated_at'] as String),
      );

  final int id;
  final int userId;
  final String name;
  final String? notes;
  final List<MealComponent> components;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'name': name,
        'notes': notes,
        'components': components.map((c) => c.toJson()).toList(),
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  Meal copyWith({
    int? id,
    int? userId,
    String? name,
    Object? notes = _sentinel,
    List<MealComponent>? components,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) =>
      Meal(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        name: name ?? this.name,
        notes: identical(notes, _sentinel) ? this.notes : notes as String?,
        components: components ?? this.components,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}

class MealComponent {
  const MealComponent({
    required this.id,
    required this.mealId,
    required this.foodId,
    required this.servingMultiplier,
    required this.position,
  });

  factory MealComponent.fromJson(Map<String, dynamic> j) => MealComponent(
        id: j['id'] as int,
        mealId: j['meal_id'] as int,
        foodId: j['food_id'] as int,
        servingMultiplier: j['serving_multiplier'] as num,
        position: j['position'] as int,
      );

  final int id;
  final int mealId;
  final int foodId;
  final num servingMultiplier;
  final int position;

  Map<String, dynamic> toJson() => {
        'id': id,
        'meal_id': mealId,
        'food_id': foodId,
        'serving_multiplier': servingMultiplier,
        'position': position,
      };

  MealComponent copyWith({
    int? id,
    int? mealId,
    int? foodId,
    num? servingMultiplier,
    int? position,
  }) =>
      MealComponent(
        id: id ?? this.id,
        mealId: mealId ?? this.mealId,
        foodId: foodId ?? this.foodId,
        servingMultiplier: servingMultiplier ?? this.servingMultiplier,
        position: position ?? this.position,
      );
}
