import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../data/meals_repository.dart';
import '../../data/models/food.dart';
import '../../data/models/meal.dart';
import '../../theme/ns_tokens.dart';
import '../foods/food_serving.dart';
import '../foods/foods_controller.dart';
import '../scanner/scanner_screen.dart';
import 'food_picker_screen.dart';
import 'services/meal_totals.dart';
import 'widgets/add_component_sheet.dart';
import 'widgets/totals_bar.dart';

class MealBuilderScreen extends ConsumerStatefulWidget {
  const MealBuilderScreen.create({super.key}) : existingMealId = null;

  /// Edits the meal with the given id. The screen looks the meal up via the
  /// repo on init so the working copy stays decoupled from the live stream.
  const MealBuilderScreen.edit({super.key, required int mealId})
      : existingMealId = mealId;

  final int? existingMealId;

  @override
  ConsumerState<MealBuilderScreen> createState() => _MealBuilderScreenState();
}

class _MealBuilderScreenState extends ConsumerState<MealBuilderScreen> {
  static const _multiplierStep = 0.25;
  static const _multiplierMin = 0.25;
  static const _multiplierMax = 20.0;

  late final TextEditingController _nameController;
  final List<_DraftComponent> _components = [];
  Meal? _existing;
  bool _hydrated = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _nameController.addListener(() => setState(() {}));
    if (widget.existingMealId == null) {
      _hydrated = true;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _hydrate());
    }
  }

  Future<void> _hydrate() async {
    final repo = ref.read(mealsRepositoryProvider);
    final m = await repo.getById(widget.existingMealId!);
    if (!mounted) return;
    setState(() {
      _existing = m;
      _nameController.text = m?.name ?? '';
      _components
        ..clear()
        ..addAll(
          (m?.components ?? const <MealComponent>[]).map(
            (c) => _DraftComponent(
              foodId: c.foodId,
              multiplier: c.servingMultiplier.toDouble(),
              existingId: c.id,
            ),
          ),
        );
      _hydrated = true;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  bool get _isEdit => widget.existingMealId != null;

  bool _isDirty() {
    if (!_hydrated) return false;
    if (!_isEdit) {
      return _nameController.text.trim().isNotEmpty || _components.isNotEmpty;
    }
    final original = _existing;
    if (original == null) return false;
    if (_nameController.text != original.name) return true;
    if (_components.length != original.components.length) return true;
    for (var i = 0; i < _components.length; i++) {
      final draft = _components[i];
      final orig = original.components[i];
      if (draft.foodId != orig.foodId) return true;
      if (draft.multiplier != orig.servingMultiplier.toDouble()) return true;
    }
    return false;
  }

  void _setMultiplier(int index, double next) {
    final clamped = next.clamp(_multiplierMin, _multiplierMax).toDouble();
    setState(() {
      _components[index] = _components[index].copyWith(multiplier: clamped);
    });
  }

  void _removeAt(int index) {
    setState(() {
      _components.removeAt(index);
    });
  }

  Future<void> _addFood() async {
    final choice = await AddComponentSheet.show(context);
    if (!mounted || choice == null) return;
    switch (choice) {
      case AddComponentChoice.fromFoods:
        await _openPicker();
        break;
      case AddComponentChoice.scan:
        await _openScanner();
        break;
    }
  }

  Future<void> _openPicker() async {
    final result = await Navigator.of(context).push<FoodPickerResult>(
      MaterialPageRoute(builder: (_) => const FoodPickerScreen()),
    );
    if (!mounted || result == null) return;
    if (result.scanRequested) {
      await _openScanner();
      return;
    }
    if (result.foodId != null) {
      _appendComponent(result.foodId!);
    }
  }

  Future<void> _openScanner() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ScannerScreen(
          onFoodCreated: (created) {
            _appendComponent(created.id);
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
              SnackBar(content: Text('Added "${created.name}"')),
            );
          },
        ),
      ),
    );
  }

  void _appendComponent(int foodId) {
    setState(() {
      _components.add(_DraftComponent(foodId: foodId, multiplier: 1.0));
    });
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Enter a name for this meal')),
      );
      return;
    }
    if (_components.isEmpty) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Add at least one food before saving')),
      );
      return;
    }
    setState(() => _saving = true);
    final repo = ref.read(mealsRepositoryProvider);
    final drafts = _components
        .map(
          (d) => MealComponentDraft(
            foodId: d.foodId,
            servingMultiplier: d.multiplier,
          ),
        )
        .toList(growable: false);
    try {
      if (_isEdit && _existing != null) {
        await repo.update(
          _existing!.copyWith(name: name),
          components: drafts,
        );
      } else {
        await repo.create(name: name, components: drafts);
      }
      if (!mounted) return;
      Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _confirmDiscard() async {
    if (!_isDirty()) return true;
    final ns = context.ns;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text('Your edits to this meal will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: ns.err),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final ns = context.ns;
    final foodsAsync = ref.watch(foodsListProvider);
    final foodsById = <int, Food>{
      for (final f in foodsAsync.valueOrNull ?? const <Food>[]) f.id: f,
    };
    final pairs = _components
        .map(
          (d) => MealComponentWithFood(
            component: MealComponent(
              id: d.existingId ?? 0,
              mealId: widget.existingMealId ?? 0,
              foodId: d.foodId,
              servingMultiplier: d.multiplier,
              position: 0,
            ),
            food: foodsById[d.foodId],
          ),
        )
        .toList(growable: false);
    final totals = MealTotals.compute(pairs);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final allow = await _confirmDiscard();
        if (!mounted) return;
        if (allow) {
          Navigator.of(this.context).pop();
        }
      },
      child: Scaffold(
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
            onPressed: () async {
              final allow = await _confirmDiscard();
              if (!mounted) return;
              if (allow) Navigator.of(this.context).pop();
            },
          ),
          title: Text(
            _isEdit ? 'Edit meal' : 'New meal',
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
              onPressed: _saving ? null : _save,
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
          child: !_hydrated
              ? const Center(child: CircularProgressIndicator())
              : Stack(
                  children: [
                    Positioned.fill(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.only(bottom: 160),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(20, 14, 20, 8),
                              child: _NameField(controller: _nameController),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(20, 12, 20, 8),
                              child: Text(
                                'COMPONENTS',
                                style: TextStyle(
                                  fontFamily: 'InterTight',
                                  fontSize: 11,
                                  letterSpacing: 2,
                                  fontVariations: const [
                                    FontVariation('wght', 600),
                                  ],
                                  color: ns.fg3,
                                ),
                              ),
                            ),
                            for (var i = 0; i < _components.length; i++)
                              _ComponentRow(
                                draft: _components[i],
                                food: foodsById[_components[i].foodId],
                                isLast: i == _components.length - 1,
                                onMinus: () => _setMultiplier(
                                  i,
                                  _components[i].multiplier - _multiplierStep,
                                ),
                                onPlus: () => _setMultiplier(
                                  i,
                                  _components[i].multiplier + _multiplierStep,
                                ),
                                onRemove: () => _removeAt(i),
                                minReached:
                                    _components[i].multiplier <= _multiplierMin,
                                maxReached:
                                    _components[i].multiplier >= _multiplierMax,
                              ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                              child: _AddFoodButton(onTap: _addFood),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: TotalsBar(totals: totals),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _DraftComponent {
  _DraftComponent({
    required this.foodId,
    required this.multiplier,
    this.existingId,
  });

  final int foodId;
  final double multiplier;
  final int? existingId;

  _DraftComponent copyWith({double? multiplier}) => _DraftComponent(
        foodId: foodId,
        multiplier: multiplier ?? this.multiplier,
        existingId: existingId,
      );
}

class _NameField extends StatelessWidget {
  const _NameField({required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final ns = context.ns;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'MEAL NAME',
          style: TextStyle(
            fontFamily: 'InterTight',
            fontSize: 11,
            letterSpacing: 0.44,
            fontVariations: const [FontVariation('wght', 600)],
            color: ns.fg2,
            height: 1.3,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: ns.surface,
            border: Border.all(color: ns.borderStrong),
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: TextField(
            controller: controller,
            style: TextStyle(
              fontFamily: 'InterTight',
              fontSize: 15,
              fontVariations: const [FontVariation('wght', 400)],
              color: ns.fg1,
              height: 1.3,
            ),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              hintText: 'e.g., Post-workout shake',
              hintStyle: TextStyle(
                fontFamily: 'InterTight',
                fontSize: 15,
                color: ns.fg4,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
      ],
    );
  }
}

class _ComponentRow extends StatelessWidget {
  const _ComponentRow({
    required this.draft,
    required this.food,
    required this.isLast,
    required this.onMinus,
    required this.onPlus,
    required this.onRemove,
    required this.minReached,
    required this.maxReached,
  });

  final _DraftComponent draft;
  final Food? food;
  final bool isLast;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final VoidCallback onRemove;
  final bool minReached;
  final bool maxReached;

  @override
  Widget build(BuildContext context) {
    final ns = context.ns;
    final missing = food == null;
    final perServingKcal = food == null ? 0 : food!.calories.round();
    final subtitle = missing
        ? 'Pick a different food or remove this row'
        : '${foodServingDisplay(food!)} · $perServingKcal kcal';
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : Border(bottom: BorderSide(color: ns.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  missing ? 'Missing food' : food!.name,
                  style: TextStyle(
                    fontFamily: 'InterTight',
                    fontSize: 14.5,
                    fontVariations: const [FontVariation('wght', 600)],
                    color: missing ? ns.fg3 : ns.fg1,
                    fontStyle: missing ? FontStyle.italic : FontStyle.normal,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: 'InterTight',
                    fontSize: 12.5,
                    fontVariations: const [FontVariation('wght', 400)],
                    color: ns.fg3,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          _StepperButton(
            icon: PhosphorIconsRegular.minus,
            disabled: minReached,
            onTap: onMinus,
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 48,
            child: Text(
              '×${_formatMultiplier(draft.multiplier)}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'JetBrainsMono',
                fontSize: 14,
                fontVariations: const [FontVariation('wght', 600)],
                fontFeatures: const [FontFeature.tabularFigures()],
                color: ns.fg1,
              ),
            ),
          ),
          const SizedBox(width: 4),
          _StepperButton(
            icon: PhosphorIconsRegular.plus,
            disabled: maxReached,
            onTap: onPlus,
          ),
          const SizedBox(width: 4),
          PopupMenuButton<String>(
            icon: Icon(
              PhosphorIconsRegular.dotsThree,
              size: 18,
              color: ns.fg3,
            ),
            tooltip: 'More',
            padding: EdgeInsets.zero,
            onSelected: (v) {
              if (v == 'remove') onRemove();
            },
            itemBuilder: (ctx) => const [
              PopupMenuItem<String>(
                value: 'remove',
                child: Text('Remove'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.disabled,
    required this.onTap,
  });

  final IconData icon;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ns = context.ns;
    final btn = Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: ns.bgElevated,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 14, color: ns.fg1),
    );
    if (disabled) {
      return Opacity(opacity: 0.4, child: IgnorePointer(child: btn));
    }
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: btn,
      ),
    );
  }
}

class _AddFoodButton extends StatelessWidget {
  const _AddFoodButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ns = context.ns;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: ns.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: ns.borderStrong),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(PhosphorIconsRegular.plus, size: 16, color: ns.fg1),
              const SizedBox(width: 6),
              Text(
                'Add a food',
                style: TextStyle(
                  fontFamily: 'InterTight',
                  fontSize: 13,
                  fontVariations: const [FontVariation('wght', 600)],
                  color: ns.fg1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _formatMultiplier(double m) {
  if (m == m.roundToDouble()) return m.toInt().toString();
  // Strip trailing zeros from a fixed-2 representation: 0.25 → "0.25",
  // 1.50 → "1.5", 1.00 → "1" (handled above), 0.5 → "0.5".
  var s = m.toStringAsFixed(2);
  while (s.contains('.') && (s.endsWith('0') || s.endsWith('.'))) {
    s = s.substring(0, s.length - 1);
  }
  return s;
}
