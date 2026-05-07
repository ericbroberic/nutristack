enum FoodSource {
  manual('manual'),
  scanLabel('scan_label');

  const FoodSource(this.json);
  final String json;

  static FoodSource fromJson(String value) {
    for (final s in FoodSource.values) {
      if (s.json == value) return s;
    }
    throw FormatException('Unknown FoodSource: $value');
  }
}

const Object _sentinel = Object();

class Food {
  const Food({
    required this.id,
    required this.userId,
    required this.name,
    this.brand,
    required this.servingSizeAmount,
    required this.servingSizeUnit,
    this.description,
    this.servingsPerContainer,
    required this.calories,
    required this.totalFatG,
    required this.totalCarbsG,
    required this.proteinG,
    required this.sodiumMg,
    this.caloriesFromFat,
    this.saturatedFatG,
    this.transFatG,
    this.polyunsaturatedFatG,
    this.monounsaturatedFatG,
    this.fiberG,
    this.totalSugarsG,
    this.addedSugarsG,
    this.sugarAlcoholsG,
    this.cholesterolMg,
    this.potassiumMg,
    this.vitaminDMcg,
    this.calciumMg,
    this.ironMg,
    this.vitaminAMcg,
    this.vitaminCMg,
    required this.source,
    this.ocrConfidence,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Food.fromJson(Map<String, dynamic> j) => Food(
        id: j['id'] as int,
        userId: j['user_id'] as int,
        name: j['name'] as String,
        brand: j['brand'] as String?,
        servingSizeAmount: j['serving_size_amount'] as num,
        servingSizeUnit: j['serving_size_unit'] as String,
        description: j['description'] as String?,
        servingsPerContainer: j['servings_per_container'] as num?,
        calories: j['calories'] as num,
        totalFatG: j['total_fat_g'] as num,
        totalCarbsG: j['total_carbs_g'] as num,
        proteinG: j['protein_g'] as num,
        sodiumMg: j['sodium_mg'] as num,
        caloriesFromFat: j['calories_from_fat'] as num?,
        saturatedFatG: j['saturated_fat_g'] as num?,
        transFatG: j['trans_fat_g'] as num?,
        polyunsaturatedFatG: j['polyunsaturated_fat_g'] as num?,
        monounsaturatedFatG: j['monounsaturated_fat_g'] as num?,
        fiberG: j['fiber_g'] as num?,
        totalSugarsG: j['total_sugars_g'] as num?,
        addedSugarsG: j['added_sugars_g'] as num?,
        sugarAlcoholsG: j['sugar_alcohols_g'] as num?,
        cholesterolMg: j['cholesterol_mg'] as num?,
        potassiumMg: j['potassium_mg'] as num?,
        vitaminDMcg: j['vitamin_d_mcg'] as num?,
        calciumMg: j['calcium_mg'] as num?,
        ironMg: j['iron_mg'] as num?,
        vitaminAMcg: j['vitamin_a_mcg'] as num?,
        vitaminCMg: j['vitamin_c_mg'] as num?,
        source: FoodSource.fromJson(j['source'] as String),
        ocrConfidence: j['ocr_confidence'] as num?,
        createdAt: DateTime.parse(j['created_at'] as String),
        updatedAt: DateTime.parse(j['updated_at'] as String),
      );

  final int id;
  final int userId;
  final String name;
  final String? brand;
  final num servingSizeAmount;
  final String servingSizeUnit;
  final String? description;
  final num? servingsPerContainer;

  final num calories;
  final num totalFatG;
  final num totalCarbsG;
  final num proteinG;
  final num sodiumMg;

  final num? caloriesFromFat;
  final num? saturatedFatG;
  final num? transFatG;
  final num? polyunsaturatedFatG;
  final num? monounsaturatedFatG;
  final num? fiberG;
  final num? totalSugarsG;
  final num? addedSugarsG;
  final num? sugarAlcoholsG;

  final num? cholesterolMg;
  final num? potassiumMg;
  final num? vitaminDMcg;
  final num? calciumMg;
  final num? ironMg;
  final num? vitaminAMcg;
  final num? vitaminCMg;

  final FoodSource source;
  final num? ocrConfidence;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'name': name,
        'brand': brand,
        'serving_size_amount': servingSizeAmount,
        'serving_size_unit': servingSizeUnit,
        'description': description,
        'servings_per_container': servingsPerContainer,
        'calories': calories,
        'total_fat_g': totalFatG,
        'total_carbs_g': totalCarbsG,
        'protein_g': proteinG,
        'sodium_mg': sodiumMg,
        'calories_from_fat': caloriesFromFat,
        'saturated_fat_g': saturatedFatG,
        'trans_fat_g': transFatG,
        'polyunsaturated_fat_g': polyunsaturatedFatG,
        'monounsaturated_fat_g': monounsaturatedFatG,
        'fiber_g': fiberG,
        'total_sugars_g': totalSugarsG,
        'added_sugars_g': addedSugarsG,
        'sugar_alcohols_g': sugarAlcoholsG,
        'cholesterol_mg': cholesterolMg,
        'potassium_mg': potassiumMg,
        'vitamin_d_mcg': vitaminDMcg,
        'calcium_mg': calciumMg,
        'iron_mg': ironMg,
        'vitamin_a_mcg': vitaminAMcg,
        'vitamin_c_mg': vitaminCMg,
        'source': source.json,
        'ocr_confidence': ocrConfidence,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  Food copyWith({
    int? id,
    int? userId,
    String? name,
    Object? brand = _sentinel,
    num? servingSizeAmount,
    String? servingSizeUnit,
    Object? description = _sentinel,
    Object? servingsPerContainer = _sentinel,
    num? calories,
    num? totalFatG,
    num? totalCarbsG,
    num? proteinG,
    num? sodiumMg,
    Object? caloriesFromFat = _sentinel,
    Object? saturatedFatG = _sentinel,
    Object? transFatG = _sentinel,
    Object? polyunsaturatedFatG = _sentinel,
    Object? monounsaturatedFatG = _sentinel,
    Object? fiberG = _sentinel,
    Object? totalSugarsG = _sentinel,
    Object? addedSugarsG = _sentinel,
    Object? sugarAlcoholsG = _sentinel,
    Object? cholesterolMg = _sentinel,
    Object? potassiumMg = _sentinel,
    Object? vitaminDMcg = _sentinel,
    Object? calciumMg = _sentinel,
    Object? ironMg = _sentinel,
    Object? vitaminAMcg = _sentinel,
    Object? vitaminCMg = _sentinel,
    FoodSource? source,
    Object? ocrConfidence = _sentinel,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) =>
      Food(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        name: name ?? this.name,
        brand: identical(brand, _sentinel) ? this.brand : brand as String?,
        servingSizeAmount: servingSizeAmount ?? this.servingSizeAmount,
        servingSizeUnit: servingSizeUnit ?? this.servingSizeUnit,
        description: identical(description, _sentinel)
            ? this.description
            : description as String?,
        servingsPerContainer: identical(servingsPerContainer, _sentinel)
            ? this.servingsPerContainer
            : servingsPerContainer as num?,
        calories: calories ?? this.calories,
        totalFatG: totalFatG ?? this.totalFatG,
        totalCarbsG: totalCarbsG ?? this.totalCarbsG,
        proteinG: proteinG ?? this.proteinG,
        sodiumMg: sodiumMg ?? this.sodiumMg,
        caloriesFromFat: identical(caloriesFromFat, _sentinel)
            ? this.caloriesFromFat
            : caloriesFromFat as num?,
        saturatedFatG: identical(saturatedFatG, _sentinel)
            ? this.saturatedFatG
            : saturatedFatG as num?,
        transFatG: identical(transFatG, _sentinel)
            ? this.transFatG
            : transFatG as num?,
        polyunsaturatedFatG: identical(polyunsaturatedFatG, _sentinel)
            ? this.polyunsaturatedFatG
            : polyunsaturatedFatG as num?,
        monounsaturatedFatG: identical(monounsaturatedFatG, _sentinel)
            ? this.monounsaturatedFatG
            : monounsaturatedFatG as num?,
        fiberG: identical(fiberG, _sentinel) ? this.fiberG : fiberG as num?,
        totalSugarsG: identical(totalSugarsG, _sentinel)
            ? this.totalSugarsG
            : totalSugarsG as num?,
        addedSugarsG: identical(addedSugarsG, _sentinel)
            ? this.addedSugarsG
            : addedSugarsG as num?,
        sugarAlcoholsG: identical(sugarAlcoholsG, _sentinel)
            ? this.sugarAlcoholsG
            : sugarAlcoholsG as num?,
        cholesterolMg: identical(cholesterolMg, _sentinel)
            ? this.cholesterolMg
            : cholesterolMg as num?,
        potassiumMg: identical(potassiumMg, _sentinel)
            ? this.potassiumMg
            : potassiumMg as num?,
        vitaminDMcg: identical(vitaminDMcg, _sentinel)
            ? this.vitaminDMcg
            : vitaminDMcg as num?,
        calciumMg: identical(calciumMg, _sentinel)
            ? this.calciumMg
            : calciumMg as num?,
        ironMg: identical(ironMg, _sentinel) ? this.ironMg : ironMg as num?,
        vitaminAMcg: identical(vitaminAMcg, _sentinel)
            ? this.vitaminAMcg
            : vitaminAMcg as num?,
        vitaminCMg: identical(vitaminCMg, _sentinel)
            ? this.vitaminCMg
            : vitaminCMg as num?,
        source: source ?? this.source,
        ocrConfidence: identical(ocrConfidence, _sentinel)
            ? this.ocrConfidence
            : ocrConfidence as num?,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}
