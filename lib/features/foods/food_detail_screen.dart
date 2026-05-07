import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../data/models/food.dart';
import '../../theme/ns_tokens.dart';
import 'food_form_screen.dart';
import 'food_serving.dart';
import 'foods_controller.dart';
import 'widgets/nutrition_panel.dart';

class FoodDetailScreen extends ConsumerWidget {
  const FoodDetailScreen({super.key, required this.foodId});

  final int foodId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ns = context.ns;
    final asyncFoods = ref.watch(foodsListProvider);

    return asyncFoods.when(
      loading: () => Scaffold(
        backgroundColor: ns.bg,
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        backgroundColor: ns.bg,
        body: Center(child: Text('Error: $e')),
      ),
      data: (foods) {
        final food = foods.where((f) => f.id == foodId).firstOrNull;
        if (food == null) {
          return Scaffold(
            backgroundColor: ns.bg,
            appBar: AppBar(
              backgroundColor: ns.bg,
              elevation: 0,
            ),
            body: const Center(child: Text('Food not found')),
          );
        }
        return _DetailBody(food: food);
      },
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.food});
  final Food food;

  @override
  Widget build(BuildContext context) {
    final ns = context.ns;
    final subtitle = _subtitle(food);

    final chips = <Widget>[];
    if (food.source == FoodSource.scanLabel) {
      chips.add(_ScanChip(confidence: food.ocrConfidence));
    } else {
      chips.add(const _ManualChip());
    }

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
          food.name,
          style: TextStyle(
            fontFamily: 'InterTight',
            fontSize: 16,
            fontVariations: const [FontVariation('wght', 600)],
            color: ns.fg1,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: Icon(
              PhosphorIconsRegular.pencilSimple,
              size: 20,
              color: ns.fg2,
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => FoodFormScreen.edit(food),
                ),
              );
            },
          ),
        ],
        shape: Border(bottom: BorderSide(color: ns.border)),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                food.name,
                style: TextStyle(
                  fontFamily: 'Fraunces',
                  fontSize: 26,
                  fontVariations: const [
                    FontVariation('opsz', 96),
                    FontVariation('wght', 500),
                  ],
                  letterSpacing: -0.39,
                  color: ns.fg1,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  fontFamily: 'InterTight',
                  fontSize: 13,
                  fontVariations: const [FontVariation('wght', 400)],
                  color: ns.fg3,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(spacing: 6, runSpacing: 6, children: chips),
              const SizedBox(height: 18),
              NutritionPanel(food: food),
            ],
          ),
        ),
      ),
    );
  }

  static String _subtitle(Food food) {
    final parts = <String>[];
    if (food.brand != null && food.brand!.isNotEmpty) {
      parts.add(food.brand!);
    }
    parts.add(foodServingDisplay(food));
    if (food.servingsPerContainer != null) {
      parts.add('${_fmt(food.servingsPerContainer!)} per container');
    }
    return parts.join(' · ');
  }

  static String _fmt(num n) {
    if (n is int) return n.toString();
    if (n == n.roundToDouble()) return n.toInt().toString();
    return n.toString();
  }
}

class _ScanChip extends StatelessWidget {
  const _ScanChip({required this.confidence});
  final num? confidence;

  @override
  Widget build(BuildContext context) {
    final ns = context.ns;
    final pct = confidence == null
        ? null
        : (confidence! * 100).round();
    final label = pct == null ? 'Scanned' : 'Scanned · $pct%';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: ns.accentSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            PhosphorIconsRegular.camera,
            size: 12,
            color: ns.accentHover,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'InterTight',
              fontSize: 11.5,
              fontVariations: const [FontVariation('wght', 600)],
              color: ns.accentHover,
            ),
          ),
        ],
      ),
    );
  }
}

class _ManualChip extends StatelessWidget {
  const _ManualChip();

  @override
  Widget build(BuildContext context) {
    final ns = context.ns;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ns.borderStrong),
      ),
      child: Text(
        'Manual entry',
        style: TextStyle(
          fontFamily: 'InterTight',
          fontSize: 11.5,
          fontVariations: const [FontVariation('wght', 600)],
          color: ns.fg2,
        ),
      ),
    );
  }
}
