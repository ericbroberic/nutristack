import 'dart:math' as math;

import '../models/parse_result.dart';

/// Pure function: turns a string of OCR'd nutrition-panel text into a
/// `ParseResult` keyed by `Food.toJson()` field IDs.
///
/// **No imports of dart:io, ML Kit, Flutter, or any plugin** — this is the
/// unit-testable kernel of the scanner.
class LabelParser {
  const LabelParser();

  /// Parse `ocrText` into a `ParseResult`. `blockConfidences`, when supplied,
  /// is an optional map keyed by normalized line text (or any substring of a
  /// normalized line) → 0..1 confidence reported by the OCR engine for that
  /// line. Lines without an entry default to 0.85.
  ParseResult parse(
    String ocrText, {
    Map<String, double>? blockConfidences,
  }) {
    if (ocrText.trim().isEmpty) {
      return ParseResult.empty.copyWith(rawText: ocrText);
    }

    final lines = _normalize(ocrText);
    if (lines.isEmpty) {
      return ParseResult.empty.copyWith(rawText: ocrText);
    }
    final joined = lines.join('\n');
    final format = _detectFormat(joined);

    final fields = <String, String>{};
    final confidences = <String, double>{};

    // Serving size: composite (amount + unit) — scan the joined text so a
    // serving descriptor that wraps mid-line still resolves.
    final servingMatch = _servingSizeRegex.firstMatch(joined);
    if (servingMatch != null) {
      final amount = servingMatch.group(1)!;
      var unit = (servingMatch.group(2) ?? '').trim();
      unit = unit.replaceAll(RegExp(r'\s+'), ' ');
      const unitFolds = {
        'cups': 'cup',
        'patties': 'patty',
        'pieces': 'piece',
        'slices': 'slice',
        'fl oz': 'fl oz',
        'floz': 'fl oz',
      };
      unit = unitFolds[unit] ?? unit;
      fields['serving_size_amount'] = amount;
      fields['serving_size_unit'] = unit;

      final matchedLine = _findContainingLine(lines, servingMatch.group(0)!);
      final blockConf = _blockConf(matchedLine, blockConfidences);
      var parseConf = 1.0;
      if (_countSignificantNumbers(matchedLine) > 1) parseConf -= 0.10;
      if (parseConf < 0) parseConf = 0;
      final c = math.min(blockConf, parseConf);
      confidences['serving_size_amount'] = c;
      confidences['serving_size_unit'] = c;
    }

    for (final rule in _rules) {
      for (final line in lines) {
        final m = rule.pattern.firstMatch(line);
        if (m == null) continue;
        fields[rule.id] = m.group(1)!;
        final blockConf = _blockConf(line, blockConfidences);
        var parseConf = 1.0;
        if (rule.expectedUnit != null) {
          final captured = m.groupCount >= 2 ? m.group(2) : null;
          if (captured == null || captured.isEmpty) parseConf -= 0.15;
        }
        if (_countSignificantNumbers(line) > 1) parseConf -= 0.10;
        if (parseConf < 0) parseConf = 0;
        confidences[rule.id] = math.min(blockConf, parseConf);
        break;
      }
    }

    final overall = _overallConfidence(confidences);
    final ok = _hasMinimumSignal(fields);

    return ParseResult(
      fields: fields,
      confidences: confidences,
      overallConfidence: overall,
      rawText: joined,
      format: format,
      parseSucceeded: ok,
    );
  }
}

/// Per-line normalization. Lowercase, canonicalize "Includes Ng Added Sugars"
/// → "added sugars Ng" so the simple keyword regex can find it, strip
/// punctuation that isn't `. , % / - ( )`, collapse whitespace, drop blanks.
List<String> _normalize(String input) {
  var lower = input.toLowerCase();
  lower = lower.replaceAllMapped(
    RegExp(r'(?:incl(?:\.|udes)?\s*)?(\d+(?:\.\d+)?)\s*g\s+added\s+sugars?'),
    (m) => 'added sugars ${m.group(1)}g',
  );
  final cleaned =
      lower.replaceAll(RegExp(r'[^a-z0-9\s.,%/\-()]'), ' ');
  final lines = cleaned
      .split('\n')
      .map((l) => l.replaceAll(RegExp(r'[ \t]+'), ' ').trim())
      .where((l) => l.isNotEmpty)
      .toList();
  return lines;
}

LabelFormat _detectFormat(String joined) {
  if (RegExp(r'calories\s+from\s+fat').hasMatch(joined)) {
    return LabelFormat.pre2016US;
  }
  if (RegExp(r'vitamin\s+d').hasMatch(joined) ||
      RegExp(r'added\s+sugars?').hasMatch(joined)) {
    return LabelFormat.modernUS;
  }
  return LabelFormat.unknown;
}

// Default block confidence applied to lines for which the caller didn't
// supply an explicit value. Picked so that the unit-present vs unit-absent
// penalty difference (0.15) is observable in conf — a 0.85 default would
// clamp the unit-present path to the same 0.85 as the unit-absent path.
const double _defaultBlockConfidence = 0.9;

double _blockConf(String line, Map<String, double>? bc) {
  if (bc == null || bc.isEmpty) return _defaultBlockConfidence;
  final norm = line.trim().toLowerCase();
  final exact = bc[norm];
  if (exact != null) return exact;
  for (final entry in bc.entries) {
    if (norm.contains(entry.key.toLowerCase())) return entry.value;
  }
  return _defaultBlockConfidence;
}

/// Numeric tokens on the line that AREN'T followed by `%` — i.e., everything
/// that could plausibly be a nutrient value (DV columns are excluded).
int _countSignificantNumbers(String line) {
  return RegExp(r'\d+(?:\.\d+)?(?!\s*%)').allMatches(line).length;
}

String _findContainingLine(List<String> lines, String matchText) {
  final needle = matchText.trim();
  for (final l in lines) {
    if (l.contains(needle)) return l;
  }
  return needle;
}

double _overallConfidence(Map<String, double> conf) {
  const required = [
    'calories',
    'total_fat_g',
    'total_carbs_g',
    'protein_g',
    'sodium_mg',
    'serving_size_amount',
    'serving_size_unit',
  ];
  final present = <double>[];
  for (final f in required) {
    final v = conf[f];
    if (v != null) present.add(v);
  }
  if (present.isEmpty) return 0;
  return present.reduce((a, b) => a + b) / present.length;
}

bool _hasMinimumSignal(Map<String, String> fields) {
  if (!fields.containsKey('calories')) return false;
  var count = 0;
  for (final f in ['total_fat_g', 'total_carbs_g', 'protein_g']) {
    if (fields.containsKey(f)) count++;
  }
  return count >= 2;
}

class _Rule {
  const _Rule({
    required this.id,
    required this.pattern,
    this.expectedUnit,
  });
  final String id;
  final RegExp pattern;
  final String? expectedUnit;
}

// Common building blocks. `(?!\s*%)` rejects a number that's the head of a
// "% DV" token; the optional unit group captures whichever literal unit the
// rule expects. Each pattern runs against a single normalized line.
final RegExp _servingSizeRegex = RegExp(
  r'serving\s+size[^a-z]*?'
  r'(\d+(?:\.\d+)?)'
  r'\s*(g|ml|oz|fl\s?oz|cups?|tbsp|tsp|patty|patties|bun|pieces?|slices?'
  r'|unit|container|package|bottle|can|bar|cookies?|scoop|square|pouch'
  r'|packet|stick)\b',
);

final List<_Rule> _rules = <_Rule>[
  _Rule(
    id: 'calories',
    pattern: RegExp(r'^calories[^a-z]*?(\d{1,4})(?!\s*%)\b'),
  ),
  _Rule(
    id: 'calories_from_fat',
    pattern:
        RegExp(r'calories\s+from\s+fat[^a-z]*?(\d{1,4})(?!\s*%)\b'),
  ),
  _Rule(
    id: 'total_fat_g',
    pattern: RegExp(
      r'total\s+fat[^a-z]*?(\d+(?:\.\d+)?)(?!\s*%)\s*(g)?\b',
    ),
    expectedUnit: 'g',
  ),
  _Rule(
    id: 'saturated_fat_g',
    pattern: RegExp(
      r'saturated\s+fat[^a-z]*?(\d+(?:\.\d+)?)(?!\s*%)\s*(g)?\b',
    ),
    expectedUnit: 'g',
  ),
  _Rule(
    id: 'trans_fat_g',
    pattern: RegExp(
      r'trans\s+fat[^a-z]*?(\d+(?:\.\d+)?)(?!\s*%)\s*(g)?\b',
    ),
    expectedUnit: 'g',
  ),
  _Rule(
    id: 'polyunsaturated_fat_g',
    pattern: RegExp(
      r'polyunsaturated\s+fat[^a-z]*?(\d+(?:\.\d+)?)(?!\s*%)\s*(g)?\b',
    ),
    expectedUnit: 'g',
  ),
  _Rule(
    id: 'monounsaturated_fat_g',
    pattern: RegExp(
      r'monounsaturated\s+fat[^a-z]*?(\d+(?:\.\d+)?)(?!\s*%)\s*(g)?\b',
    ),
    expectedUnit: 'g',
  ),
  _Rule(
    id: 'cholesterol_mg',
    pattern: RegExp(r'cholesterol[^a-z]*?(\d+)(?!\s*%)\s*(mg)?\b'),
    expectedUnit: 'mg',
  ),
  _Rule(
    id: 'sodium_mg',
    pattern: RegExp(r'sodium[^a-z]*?(\d+)(?!\s*%)\s*(mg)?\b'),
    expectedUnit: 'mg',
  ),
  _Rule(
    id: 'total_carbs_g',
    pattern: RegExp(
      r'total\s+carb(?:ohydrate)?s?[^a-z]*?(\d+(?:\.\d+)?)(?!\s*%)\s*(g)?\b',
    ),
    expectedUnit: 'g',
  ),
  _Rule(
    id: 'fiber_g',
    pattern: RegExp(
      r'(?:dietary\s+)?fiber[^a-z]*?(\d+(?:\.\d+)?)(?!\s*%)\s*(g)?\b',
    ),
    expectedUnit: 'g',
  ),
  // Order matters: `total sugars` line often also contains "(incl. 4g added
  // sugars)" — we want total_sugars to bind to the first number, so place its
  // rule BEFORE added_sugars in iteration order isn't required (each rule
  // runs independently on each line) but added_sugars regex needs the
  // "added " prefix, which is satisfied by the parenthetical.
  _Rule(
    id: 'total_sugars_g',
    pattern: RegExp(
      r'total\s+sugars?[^a-z]*?(\d+(?:\.\d+)?)(?!\s*%)\s*(g)?\b',
    ),
    expectedUnit: 'g',
  ),
  _Rule(
    id: 'added_sugars_g',
    pattern: RegExp(
      r'added\s+sugars?[^a-z]*?(\d+(?:\.\d+)?)(?!\s*%)\s*(g)?\b',
    ),
    expectedUnit: 'g',
  ),
  _Rule(
    id: 'sugar_alcohols_g',
    pattern: RegExp(
      r'sugar\s+alcohols?[^a-z]*?(\d+(?:\.\d+)?)(?!\s*%)\s*(g)?\b',
    ),
    expectedUnit: 'g',
  ),
  _Rule(
    id: 'protein_g',
    pattern: RegExp(
      r'protein[^a-z]*?(\d+(?:\.\d+)?)(?!\s*%)\s*(g)?\b',
    ),
    expectedUnit: 'g',
  ),
  _Rule(
    id: 'vitamin_d_mcg',
    pattern: RegExp(
      r'vitamin\s+d[^a-z]*?(\d+(?:\.\d+)?)(?!\s*%)\s*(mcg)?\b',
    ),
    expectedUnit: 'mcg',
  ),
  _Rule(
    id: 'calcium_mg',
    pattern: RegExp(r'calcium[^a-z]*?(\d+)(?!\s*%)\s*(mg)?\b'),
    expectedUnit: 'mg',
  ),
  _Rule(
    id: 'iron_mg',
    pattern: RegExp(r'iron[^a-z]*?(\d+(?:\.\d+)?)(?!\s*%)\s*(mg)?\b'),
    expectedUnit: 'mg',
  ),
  _Rule(
    id: 'potassium_mg',
    pattern: RegExp(r'potassium[^a-z]*?(\d+)(?!\s*%)\s*(mg)?\b'),
    expectedUnit: 'mg',
  ),
  _Rule(
    id: 'vitamin_a_mcg',
    pattern: RegExp(
      r'vitamin\s+a[^a-z]*?(\d+)(?!\s*%)\s*(mcg)?\b',
    ),
    expectedUnit: 'mcg',
  ),
  _Rule(
    id: 'vitamin_c_mg',
    pattern: RegExp(
      r'vitamin\s+c[^a-z]*?(\d+(?:\.\d+)?)(?!\s*%)\s*(mg)?\b',
    ),
    expectedUnit: 'mg',
  ),
];
