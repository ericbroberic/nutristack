import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../data/foods_repository.dart';
import '../../data/models/food.dart';
import '../../theme/ns_tokens.dart';
import 'widgets/ns_field.dart';

class FoodFormScreen extends ConsumerStatefulWidget {
  const FoodFormScreen.create({super.key}) : existing = null;
  const FoodFormScreen.edit(Food food, {super.key}) : existing = food;

  final Food? existing;

  @override
  ConsumerState<FoodFormScreen> createState() => _FoodFormScreenState();
}

class _FoodFormScreenState extends ConsumerState<FoodFormScreen> {
  late final Map<String, TextEditingController> _controllers;
  final Map<String, String?> _errors = {};
  final ScrollController _scroll = ScrollController();
  final Map<String, GlobalKey> _fieldKeys = {};

  static const _userIdFallback = 1;

  // Field IDs
  static const fName = 'name';
  static const fBrand = 'brand';
  static const fServingAmount = 'serving_size_amount';
  static const fServingUnit = 'serving_size_unit';
  static const fDescription = 'description';
  static const fServingsPerContainer = 'servings_per_container';
  static const fCalories = 'calories';
  static const fCaloriesFromFat = 'calories_from_fat';
  static const fTotalFat = 'total_fat_g';
  static const fSaturatedFat = 'saturated_fat_g';
  static const fTransFat = 'trans_fat_g';
  static const fPolyFat = 'polyunsaturated_fat_g';
  static const fMonoFat = 'monounsaturated_fat_g';
  static const fTotalCarbs = 'total_carbs_g';
  static const fFiber = 'fiber_g';
  static const fTotalSugars = 'total_sugars_g';
  static const fAddedSugars = 'added_sugars_g';
  static const fSugarAlcohols = 'sugar_alcohols_g';
  static const fProtein = 'protein_g';
  static const fCholesterol = 'cholesterol_mg';
  static const fSodium = 'sodium_mg';
  static const fPotassium = 'potassium_mg';
  static const fVitaminD = 'vitamin_d_mcg';
  static const fCalcium = 'calcium_mg';
  static const fIron = 'iron_mg';
  static const fVitaminA = 'vitamin_a_mcg';
  static const fVitaminC = 'vitamin_c_mg';

  static const _requiredString = {fName, fServingUnit};
  static const _requiredNumeric = {
    fServingAmount,
    fCalories,
    fTotalFat,
    fTotalCarbs,
    fProtein,
    fSodium,
  };
  static const _optionalNumeric = {
    fServingsPerContainer,
    fCaloriesFromFat,
    fSaturatedFat,
    fTransFat,
    fPolyFat,
    fMonoFat,
    fFiber,
    fTotalSugars,
    fAddedSugars,
    fSugarAlcohols,
    fCholesterol,
    fPotassium,
    fVitaminD,
    fCalcium,
    fIron,
    fVitaminA,
    fVitaminC,
  };

  @override
  void initState() {
    super.initState();
    _controllers = {};
    for (final id in _allIds) {
      _controllers[id] = TextEditingController(text: _initial(id));
      _fieldKeys[id] = GlobalKey();
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  static const _allIds = {
    fName,
    fBrand,
    fServingAmount,
    fServingUnit,
    fDescription,
    fServingsPerContainer,
    fCalories,
    fCaloriesFromFat,
    fTotalFat,
    fSaturatedFat,
    fTransFat,
    fPolyFat,
    fMonoFat,
    fTotalCarbs,
    fFiber,
    fTotalSugars,
    fAddedSugars,
    fSugarAlcohols,
    fProtein,
    fCholesterol,
    fSodium,
    fPotassium,
    fVitaminD,
    fCalcium,
    fIron,
    fVitaminA,
    fVitaminC,
  };

  String _initial(String id) {
    final f = widget.existing;
    if (f == null) return '';
    final j = f.toJson();
    final v = j[id];
    if (v == null) return '';
    return v.toString();
  }

  bool _isEdit() => widget.existing != null;

  void _validate() {
    _errors.clear();
    for (final id in _requiredString) {
      final v = _controllers[id]!.text.trim();
      if (v.isEmpty) _errors[id] = 'Required';
    }
    for (final id in _requiredNumeric) {
      final v = _controllers[id]!.text.trim();
      if (v.isEmpty) {
        _errors[id] = 'Required';
      } else {
        final parsed = num.tryParse(v);
        if (parsed == null || parsed < 0) {
          _errors[id] = 'Must be a number ≥ 0';
        }
      }
    }
    for (final id in _optionalNumeric) {
      final v = _controllers[id]!.text.trim();
      if (v.isEmpty) continue;
      final parsed = num.tryParse(v);
      if (parsed == null || parsed < 0) {
        _errors[id] = 'Must be a number ≥ 0';
      }
    }
  }

  num? _readNum(String id) {
    final v = _controllers[id]!.text.trim();
    if (v.isEmpty) return null;
    return num.tryParse(v);
  }

  String? _readStr(String id) {
    final v = _controllers[id]!.text.trim();
    if (v.isEmpty) return null;
    return v;
  }

  Future<void> _save() async {
    setState(_validate);
    if (_errors.isNotEmpty) {
      _scrollToFirstError();
      return;
    }

    final repo = ref.read(foodsRepositoryProvider);
    final now = DateTime.now();

    final draftBase = Food(
      id: widget.existing?.id ?? 0,
      userId: widget.existing?.userId ?? _userIdFallback,
      name: _controllers[fName]!.text.trim(),
      brand: _readStr(fBrand),
      servingSizeAmount: _readNum(fServingAmount)!,
      servingSizeUnit: _controllers[fServingUnit]!.text.trim(),
      description: _readStr(fDescription),
      servingsPerContainer: _readNum(fServingsPerContainer),
      calories: _readNum(fCalories)!,
      totalFatG: _readNum(fTotalFat)!,
      totalCarbsG: _readNum(fTotalCarbs)!,
      proteinG: _readNum(fProtein)!,
      sodiumMg: _readNum(fSodium)!,
      caloriesFromFat: _readNum(fCaloriesFromFat),
      saturatedFatG: _readNum(fSaturatedFat),
      transFatG: _readNum(fTransFat),
      polyunsaturatedFatG: _readNum(fPolyFat),
      monounsaturatedFatG: _readNum(fMonoFat),
      fiberG: _readNum(fFiber),
      totalSugarsG: _readNum(fTotalSugars),
      addedSugarsG: _readNum(fAddedSugars),
      sugarAlcoholsG: _readNum(fSugarAlcohols),
      cholesterolMg: _readNum(fCholesterol),
      potassiumMg: _readNum(fPotassium),
      vitaminDMcg: _readNum(fVitaminD),
      calciumMg: _readNum(fCalcium),
      ironMg: _readNum(fIron),
      vitaminAMcg: _readNum(fVitaminA),
      vitaminCMg: _readNum(fVitaminC),
      source: widget.existing?.source ?? FoodSource.manual,
      ocrConfidence: widget.existing?.ocrConfidence,
      createdAt: widget.existing?.createdAt ?? now,
      updatedAt: now,
    );

    if (_isEdit()) {
      await repo.update(draftBase);
    } else {
      await repo.create(draftBase);
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  void _scrollToFirstError() {
    for (final id in _allIds) {
      if (_errors.containsKey(id)) {
        final ctx = _fieldKeys[id]?.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(
            ctx,
            duration: const Duration(milliseconds: 220),
            alignment: 0.2,
          );
        }
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ns = context.ns;
    final isEdit = _isEdit();
    return Scaffold(
      backgroundColor: ns.bg,
      appBar: AppBar(
        backgroundColor: ns.bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(
            PhosphorIconsRegular.arrowLeft,
            size: 22,
            color: ns.fg1,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          isEdit ? 'Edit food' : 'Add food',
          style: TextStyle(
            fontFamily: 'InterTight',
            fontSize: 16,
            fontVariations: const [FontVariation('wght', 600)],
            color: ns.fg1,
          ),
        ),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: _save,
            child: Text(
              'Save',
              style: TextStyle(
                fontFamily: 'InterTight',
                fontSize: 15,
                fontVariations: const [FontVariation('wght', 600)],
                color: ns.brand,
              ),
            ),
          ),
        ],
        shape: Border(bottom: BorderSide(color: ns.border)),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            _section('Basic', [
              _field(fName, label: 'Name', placeholder: 'e.g., Whole Milk'),
              const SizedBox(height: 12),
              _field(fBrand, label: 'Brand', placeholder: 'Optional'),
            ]),
            _section('Serving', [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _field(
                      fServingAmount,
                      label: 'Amount',
                      numeric: true,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _field(
                      fServingUnit,
                      label: 'Unit',
                      placeholder: 'cup, g, oz',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _field(
                fDescription,
                label: 'Description',
                placeholder: '1 patty (113g)',
              ),
              const SizedBox(height: 12),
              _field(
                fServingsPerContainer,
                label: 'Servings per container',
                numeric: true,
              ),
            ]),
            _section('Calories', [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _field(
                      fCalories,
                      label: 'Calories',
                      numeric: true,
                      unit: 'kcal',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _field(
                      fCaloriesFromFat,
                      label: 'From fat',
                      numeric: true,
                      unit: 'kcal',
                    ),
                  ),
                ],
              ),
            ]),
            _section('Fats', [
              _twoCol(
                _field(fTotalFat, label: 'Total fat', numeric: true, unit: 'g'),
                _field(
                  fSaturatedFat,
                  label: 'Saturated',
                  numeric: true,
                  unit: 'g',
                ),
              ),
              const SizedBox(height: 12),
              _twoCol(
                _field(fTransFat, label: 'Trans fat', numeric: true, unit: 'g'),
                _field(
                  fPolyFat,
                  label: 'Polyunsaturated',
                  numeric: true,
                  unit: 'g',
                ),
              ),
              const SizedBox(height: 12),
              _field(
                fMonoFat,
                label: 'Monounsaturated',
                numeric: true,
                unit: 'g',
              ),
            ]),
            _section('Carbs & sugars', [
              _twoCol(
                _field(
                  fTotalCarbs,
                  label: 'Total carbs',
                  numeric: true,
                  unit: 'g',
                ),
                _field(fFiber, label: 'Fiber', numeric: true, unit: 'g'),
              ),
              const SizedBox(height: 12),
              _twoCol(
                _field(
                  fTotalSugars,
                  label: 'Total sugars',
                  numeric: true,
                  unit: 'g',
                ),
                _field(
                  fAddedSugars,
                  label: 'Added sugars',
                  numeric: true,
                  unit: 'g',
                ),
              ),
              const SizedBox(height: 12),
              _field(
                fSugarAlcohols,
                label: 'Sugar alcohols',
                numeric: true,
                unit: 'g',
              ),
            ]),
            _section('Protein', [
              _field(fProtein, label: 'Protein', numeric: true, unit: 'g'),
            ]),
            _section('Cholesterol & sodium', [
              _twoCol(
                _field(
                  fCholesterol,
                  label: 'Cholesterol',
                  numeric: true,
                  unit: 'mg',
                ),
                _field(fSodium, label: 'Sodium', numeric: true, unit: 'mg'),
              ),
            ]),
            _section('Vitamins & minerals', [
              _twoCol(
                _field(
                  fPotassium,
                  label: 'Potassium',
                  numeric: true,
                  unit: 'mg',
                ),
                _field(
                  fVitaminD,
                  label: 'Vitamin D',
                  numeric: true,
                  unit: 'mcg',
                ),
              ),
              const SizedBox(height: 12),
              _twoCol(
                _field(fCalcium, label: 'Calcium', numeric: true, unit: 'mg'),
                _field(fIron, label: 'Iron', numeric: true, unit: 'mg'),
              ),
              const SizedBox(height: 12),
              _twoCol(
                _field(
                  fVitaminA,
                  label: 'Vitamin A',
                  numeric: true,
                  unit: 'mcg',
                ),
                _field(
                  fVitaminC,
                  label: 'Vitamin C',
                  numeric: true,
                  unit: 'mg',
                ),
              ),
            ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) {
    final ns = context.ns;
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              title.toUpperCase(),
              style: TextStyle(
                fontFamily: 'InterTight',
                fontSize: 11,
                letterSpacing: 2,
                fontVariations: const [FontVariation('wght', 600)],
                color: ns.fg3,
              ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }

  Widget _twoCol(Widget left, Widget right) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: left),
          const SizedBox(width: 12),
          Expanded(child: right),
        ],
      );

  Widget _field(
    String id, {
    required String label,
    String? placeholder,
    bool numeric = false,
    String? unit,
  }) {
    return KeyedSubtree(
      key: _fieldKeys[id],
      child: NSField(
        key: ValueKey<String>('field-$id'),
        label: label,
        placeholder: placeholder,
        numeric: numeric,
        unit: unit,
        controller: _controllers[id],
        error: _errors[id],
      ),
    );
  }
}
