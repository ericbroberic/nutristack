/// Threshold below which a per-field confidence is considered "low" and the
/// review form should surface the "Low OCR confidence · check the label"
/// hint. First-pass value, see plan §10.
const double kLowConfidenceThreshold = 0.65;

/// U.S. nutrition-facts label format. Pre-2016 panels list "Calories from Fat"
/// and omit "Added Sugars" / "Vitamin D"; modern panels do the inverse.
/// `unknown` covers labels that match neither shape clearly — the parser still
/// extracts whichever fields it can find, gated only by the keyword vocabulary.
enum LabelFormat { modernUS, pre2016US, unknown }

class ParseResult {
  const ParseResult({
    required this.fields,
    required this.confidences,
    required this.overallConfidence,
    required this.rawText,
    required this.format,
    required this.parseSucceeded,
  });

  /// Field IDs (matching Food.toJson keys) → parsed value as String. The form
  /// works in Strings; the form's own validator converts to num.
  final Map<String, String> fields;

  /// Field IDs → 0..1 confidence. Missing entries mean "not detected".
  final Map<String, double> confidences;

  /// 0..1 mean across the detected required-field subset. Stored on
  /// Food.ocr_confidence on save.
  final double overallConfidence;

  /// Full OCR transcript joined with newlines — debug / fallback prefill,
  /// not persisted.
  final String rawText;

  final LabelFormat format;

  /// False when parsing did not find enough required signal (Calories +
  /// two of {Total Fat, Total Carbohydrate, Protein}) to call this a label.
  final bool parseSucceeded;

  ParseResult copyWith({
    Map<String, String>? fields,
    Map<String, double>? confidences,
    double? overallConfidence,
    String? rawText,
    LabelFormat? format,
    bool? parseSucceeded,
  }) =>
      ParseResult(
        fields: fields ?? this.fields,
        confidences: confidences ?? this.confidences,
        overallConfidence: overallConfidence ?? this.overallConfidence,
        rawText: rawText ?? this.rawText,
        format: format ?? this.format,
        parseSucceeded: parseSucceeded ?? this.parseSucceeded,
      );

  static const empty = ParseResult(
    fields: <String, String>{},
    confidences: <String, double>{},
    overallConfidence: 0,
    rawText: '',
    format: LabelFormat.unknown,
    parseSucceeded: false,
  );
}
