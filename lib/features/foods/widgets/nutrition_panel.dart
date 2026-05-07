import 'package:flutter/material.dart';

import '../../../data/models/food.dart';
import '../../../theme/ns_colors.dart';
import '../food_serving.dart';

class NutritionPanel extends StatelessWidget {
  const NutritionPanel({super.key, required this.food});

  final Food food;

  @override
  Widget build(BuildContext context) {
    // The panel deliberately quotes the printed FDA label and stays
    // white/black in both light and dark mode.
    const ink900 = Color(0xFF1C2A22);
    const surfaceWhite = Colors.white;
    final paper300 = NSColors.light.paper300;

    final macroRows = <Widget>[
      _PanelRow(
        label: 'Total Fat',
        value: _gValue(food.totalFatG),
        bold: true,
      ),
      _PanelRow(
        label: 'Saturated Fat',
        value: _maybeG(food.saturatedFatG),
        indent: true,
        ruleColor: paper300,
      ),
      _PanelRow(
        label: 'Trans Fat',
        value: _maybeG(food.transFatG),
        indent: true,
        ruleColor: paper300,
      ),
      if (food.polyunsaturatedFatG != null)
        _PanelRow(
          label: 'Polyunsaturated Fat',
          value: _gValue(food.polyunsaturatedFatG!),
          indent: true,
          ruleColor: paper300,
        ),
      if (food.monounsaturatedFatG != null)
        _PanelRow(
          label: 'Monounsaturated Fat',
          value: _gValue(food.monounsaturatedFatG!),
          indent: true,
          ruleColor: paper300,
        ),
      _PanelRow(
        label: 'Cholesterol',
        value: _maybeMg(food.cholesterolMg),
        bold: true,
        ruleColor: paper300,
      ),
      _PanelRow(
        label: 'Sodium',
        value: _mgValue(food.sodiumMg),
        bold: true,
        ruleColor: paper300,
      ),
      _PanelRow(
        label: 'Total Carbohydrate',
        value: _gValue(food.totalCarbsG),
        bold: true,
        ruleColor: paper300,
      ),
      _PanelRow(
        label: 'Dietary Fiber',
        value: _maybeG(food.fiberG),
        indent: true,
        ruleColor: paper300,
      ),
      _PanelRow(
        label: 'Total Sugars',
        value: _maybeG(food.totalSugarsG),
        indent: true,
        ruleColor: paper300,
      ),
      _PanelRow(
        label: 'Added Sugars',
        value: _maybeG(food.addedSugarsG),
        indent: true,
        ruleColor: paper300,
      ),
      if (food.sugarAlcoholsG != null)
        _PanelRow(
          label: 'Sugar Alcohols',
          value: _gValue(food.sugarAlcoholsG!),
          indent: true,
          ruleColor: paper300,
        ),
      _PanelRow(
        label: 'Protein',
        value: _gValue(food.proteinG),
        bold: true,
        ruleColor: paper300,
      ),
    ];

    final microRows = <Widget>[
      _PanelRow(
        label: 'Vitamin D',
        value: _maybeMcg(food.vitaminDMcg),
      ),
      _PanelRow(
        label: 'Calcium',
        value: _maybeMg(food.calciumMg),
        ruleColor: paper300,
      ),
      _PanelRow(
        label: 'Iron',
        value: _maybeMg(food.ironMg),
        ruleColor: paper300,
      ),
      _PanelRow(
        label: 'Potassium',
        value: _maybeMg(food.potassiumMg),
        ruleColor: paper300,
      ),
      if (food.vitaminAMcg != null)
        _PanelRow(
          label: 'Vitamin A',
          value: _mcgValue(food.vitaminAMcg!),
          ruleColor: paper300,
        ),
      if (food.vitaminCMg != null)
        _PanelRow(
          label: 'Vitamin C',
          value: _mgValue(food.vitaminCMg!),
          ruleColor: paper300,
        ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: surfaceWhite,
        border: Border.all(color: ink900, width: 2),
        borderRadius: BorderRadius.circular(4),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Nutrition Facts',
            style: TextStyle(
              fontFamily: 'Fraunces',
              fontSize: 22,
              fontVariations: [
                FontVariation('opsz', 96),
                FontVariation('wght', 700),
              ],
              letterSpacing: -0.22,
              color: ink900,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            foodServingDisplay(food),
            style: const TextStyle(
              fontFamily: 'InterTight',
              fontSize: 12,
              fontVariations: [FontVariation('wght', 400)],
              color: Color(0xFF3B4A40),
              height: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          Container(height: 8, color: ink900),
          const SizedBox(height: 6),
          _PanelRow(
            label: 'Calories',
            value: _kcalValue(food.calories),
            bold: true,
            big: true,
          ),
          const SizedBox(height: 4),
          Container(height: 2, color: ink900),
          const SizedBox(height: 4),
          ...macroRows,
          const SizedBox(height: 8),
          Container(height: 2, color: ink900),
          ...microRows,
        ],
      ),
    );
  }

  static String _gValue(num n) => '${_formatNum(n)}g';
  static String _mgValue(num n) => '${_formatNum(n)}mg';
  static String _mcgValue(num n) => '${_formatNum(n)}mcg';
  static String _kcalValue(num n) => _formatNum(n);
  static String _maybeG(num? n) => n == null ? '—' : _gValue(n);
  static String _maybeMg(num? n) => n == null ? '—' : _mgValue(n);
  static String _maybeMcg(num? n) => n == null ? '—' : _mcgValue(n);

  static String _formatNum(num n) {
    if (n is int) return n.toString();
    if (n == n.roundToDouble()) return n.toInt().toString();
    return n.toString();
  }
}

class _PanelRow extends StatelessWidget {
  const _PanelRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.indent = false,
    this.big = false,
    this.ruleColor,
  });

  final String label;
  final String value;
  final bool bold;
  final bool indent;
  final bool big;
  final Color? ruleColor;

  @override
  Widget build(BuildContext context) {
    const ink900 = Color(0xFF1C2A22);
    const ink700 = Color(0xFF3B4A40);

    final showRule = !indent && !big && ruleColor != null;

    final labelStyle = TextStyle(
      fontFamily: 'InterTight',
      fontSize: 13,
      fontVariations: [FontVariation('wght', bold ? 700 : 400)],
      color: bold ? ink900 : ink700,
      height: 1.3,
    );

    final valueStyle = TextStyle(
      fontFamily: big ? 'Fraunces' : 'InterTight',
      fontSize: big ? 26 : 13,
      fontVariations: [FontVariation('wght', big ? 700 : (bold ? 700 : 400))],
      color: ink900,
      height: 1.1,
    );

    final row = Padding(
      padding: EdgeInsets.fromLTRB(indent ? 14 : 0, 4, 0, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(child: Text(label, style: labelStyle)),
          Text(value, style: valueStyle),
        ],
      ),
    );

    if (showRule) {
      return Padding(
        padding: const EdgeInsets.only(top: 2),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: ruleColor!)),
          ),
          child: row,
        ),
      );
    }
    return row;
  }
}
