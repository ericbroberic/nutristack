class UserSettings {
  const UserSettings({
    required this.id,
    required this.userId,
    required this.dailyTargetCalories,
    required this.dailyTargetProteinG,
    required this.dailyTargetCarbsG,
    required this.dailyTargetFatsG,
    required this.dailyTargetFiberG,
    required this.dailyTargetSodiumMg,
    required this.dailyTargetCholesterolMg,
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserSettings.fromJson(Map<String, dynamic> j) => UserSettings(
        id: j['id'] as int,
        userId: j['user_id'] as int,
        dailyTargetCalories: j['daily_target_calories'] as num,
        dailyTargetProteinG: j['daily_target_protein_g'] as num,
        dailyTargetCarbsG: j['daily_target_carbs_g'] as num,
        dailyTargetFatsG: j['daily_target_fats_g'] as num,
        dailyTargetFiberG: j['daily_target_fiber_g'] as num,
        dailyTargetSodiumMg: j['daily_target_sodium_mg'] as num,
        dailyTargetCholesterolMg: j['daily_target_cholesterol_mg'] as num,
        createdAt: DateTime.parse(j['created_at'] as String),
        updatedAt: DateTime.parse(j['updated_at'] as String),
      );

  final int id;
  final int userId;
  final num dailyTargetCalories;
  final num dailyTargetProteinG;
  final num dailyTargetCarbsG;
  final num dailyTargetFatsG;
  final num dailyTargetFiberG;
  final num dailyTargetSodiumMg;
  final num dailyTargetCholesterolMg;
  final DateTime createdAt;
  final DateTime updatedAt;
}
