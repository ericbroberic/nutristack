import 'package:flutter/material.dart';

import '../../data/models/food.dart';
import '../foods/food_form_screen.dart';
import 'models/parse_result.dart';

/// Pre-filled review form pushed by the scanner once a label is captured.
/// Reuses `FoodFormScreen.scan(...)` so the same field grid + validator
/// drives both manual entry and post-scan review.
class ReviewFormScreen extends StatelessWidget {
  const ReviewFormScreen({
    super.key,
    required this.parseResult,
    this.onFoodCreated,
  });

  final ParseResult parseResult;
  final void Function(Food created)? onFoodCreated;

  @override
  Widget build(BuildContext context) {
    final lowConfidence = <String>{};
    for (final entry in parseResult.confidences.entries) {
      if (entry.value < kLowConfidenceThreshold) {
        lowConfidence.add(entry.key);
      }
    }
    return FoodFormScreen.scan(
      prefill: Map<String, String>.from(parseResult.fields),
      lowConfidenceFields: lowConfidence,
      ocrConfidence: parseResult.overallConfidence,
      onFoodCreated: onFoodCreated,
    );
  }
}
