import '../../../data/models/food.dart';
import '../../../data/models/meal.dart';

/// A `MealComponent` paired with its resolved `Food`. `food` is null only
/// when the underlying Food was deleted out from under the meal.
class MealComponentWithFood {
  const MealComponentWithFood({required this.component, required this.food});

  final MealComponent component;
  final Food? food;
}

/// Pure-Dart sum of all numeric Food fields, weighted by each component's
/// `servingMultiplier`. Single source of truth for spec §5.1.
class MealTotals {
  const MealTotals({
    required this.kcal,
    required this.proteinG,
    required this.totalCarbsG,
    required this.totalFatG,
    required this.fiberG,
    required this.sodiumMg,
    required this.cholesterolMg,
    required this.saturatedFatG,
    required this.transFatG,
    required this.polyunsaturatedFatG,
    required this.monounsaturatedFatG,
    required this.totalSugarsG,
    required this.addedSugarsG,
    required this.sugarAlcoholsG,
    required this.caloriesFromFat,
    required this.potassiumMg,
    required this.vitaminDMcg,
    required this.calciumMg,
    required this.ironMg,
    required this.vitaminAMcg,
    required this.vitaminCMg,
  });

  final double kcal;
  final double proteinG;
  final double totalCarbsG;
  final double totalFatG;
  final double fiberG;
  final double sodiumMg;
  final double cholesterolMg;
  final double saturatedFatG;
  final double transFatG;
  final double polyunsaturatedFatG;
  final double monounsaturatedFatG;
  final double totalSugarsG;
  final double addedSugarsG;
  final double sugarAlcoholsG;
  final double caloriesFromFat;
  final double potassiumMg;
  final double vitaminDMcg;
  final double calciumMg;
  final double ironMg;
  final double vitaminAMcg;
  final double vitaminCMg;

  int get kcalRounded => kcal.round();

  static const MealTotals zeroValue = MealTotals(
    kcal: 0,
    proteinG: 0,
    totalCarbsG: 0,
    totalFatG: 0,
    fiberG: 0,
    sodiumMg: 0,
    cholesterolMg: 0,
    saturatedFatG: 0,
    transFatG: 0,
    polyunsaturatedFatG: 0,
    monounsaturatedFatG: 0,
    totalSugarsG: 0,
    addedSugarsG: 0,
    sugarAlcoholsG: 0,
    caloriesFromFat: 0,
    potassiumMg: 0,
    vitaminDMcg: 0,
    calciumMg: 0,
    ironMg: 0,
    vitaminAMcg: 0,
    vitaminCMg: 0,
  );

  static MealTotals zero() => zeroValue;

  /// `meal_total(f) = Σ (component.serving_multiplier × component.food.f)`.
  /// Nullable Food fields contribute 0. Components with `food == null`
  /// contribute 0 (the row was deleted from under the meal).
  static MealTotals compute(Iterable<MealComponentWithFood> components) {
    double kcal = 0;
    double protein = 0;
    double carbs = 0;
    double fat = 0;
    double fiber = 0;
    double sodium = 0;
    double cholesterol = 0;
    double satFat = 0;
    double transFat = 0;
    double polyFat = 0;
    double monoFat = 0;
    double totalSugars = 0;
    double addedSugars = 0;
    double sugarAlcohols = 0;
    double caloriesFromFat = 0;
    double potassium = 0;
    double vitaminD = 0;
    double calcium = 0;
    double iron = 0;
    double vitaminA = 0;
    double vitaminC = 0;

    for (final pair in components) {
      final f = pair.food;
      if (f == null) continue;
      final m = pair.component.servingMultiplier.toDouble();
      kcal += f.calories.toDouble() * m;
      protein += f.proteinG.toDouble() * m;
      carbs += f.totalCarbsG.toDouble() * m;
      fat += f.totalFatG.toDouble() * m;
      sodium += f.sodiumMg.toDouble() * m;
      fiber += (f.fiberG?.toDouble() ?? 0) * m;
      cholesterol += (f.cholesterolMg?.toDouble() ?? 0) * m;
      satFat += (f.saturatedFatG?.toDouble() ?? 0) * m;
      transFat += (f.transFatG?.toDouble() ?? 0) * m;
      polyFat += (f.polyunsaturatedFatG?.toDouble() ?? 0) * m;
      monoFat += (f.monounsaturatedFatG?.toDouble() ?? 0) * m;
      totalSugars += (f.totalSugarsG?.toDouble() ?? 0) * m;
      addedSugars += (f.addedSugarsG?.toDouble() ?? 0) * m;
      sugarAlcohols += (f.sugarAlcoholsG?.toDouble() ?? 0) * m;
      caloriesFromFat += (f.caloriesFromFat?.toDouble() ?? 0) * m;
      potassium += (f.potassiumMg?.toDouble() ?? 0) * m;
      vitaminD += (f.vitaminDMcg?.toDouble() ?? 0) * m;
      calcium += (f.calciumMg?.toDouble() ?? 0) * m;
      iron += (f.ironMg?.toDouble() ?? 0) * m;
      vitaminA += (f.vitaminAMcg?.toDouble() ?? 0) * m;
      vitaminC += (f.vitaminCMg?.toDouble() ?? 0) * m;
    }

    return MealTotals(
      kcal: kcal,
      proteinG: protein,
      totalCarbsG: carbs,
      totalFatG: fat,
      fiberG: fiber,
      sodiumMg: sodium,
      cholesterolMg: cholesterol,
      saturatedFatG: satFat,
      transFatG: transFat,
      polyunsaturatedFatG: polyFat,
      monounsaturatedFatG: monoFat,
      totalSugarsG: totalSugars,
      addedSugarsG: addedSugars,
      sugarAlcoholsG: sugarAlcohols,
      caloriesFromFat: caloriesFromFat,
      potassiumMg: potassium,
      vitaminDMcg: vitaminD,
      calciumMg: calcium,
      ironMg: iron,
      vitaminAMcg: vitaminA,
      vitaminCMg: vitaminC,
    );
  }
}
