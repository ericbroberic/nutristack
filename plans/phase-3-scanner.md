# Phase 3 — Nutrition Label Scanning (OCR Pipeline)

> **Source:** [`PLAN.md`](../PLAN.md) Phase 3
> **Predecessor:** [`plans/phase-2-foods.md`](./phase-2-foods.md)
> **Design references:**
> - [`design/uploads/spec.md`](../design/uploads/spec.md) — product spec v1.3
>   - §2.2 Tracked Nutrition Fields — keyword vocabulary, units, nullability
>   - §2.3 Entity Schemas → Food — `source = scan_label`, `ocr_confidence`
>   - §3.2 Foods tab — "Scan a label" sheet row triggers the scanner
> - [`design/ui_kits/mobile/components/Scanner.jsx`](../design/ui_kits/mobile/components/Scanner.jsx) — full-screen overlay (`Scanner`) and pre-filled review form (`ReviewForm`)
> - [`design/ui_kits/mobile/components/primitives.jsx`](../design/ui_kits/mobile/components/primitives.jsx) — `Field` (with `error` slot), `Chip` (`tone="scan"`), `Header`, FAB shadow tokens
> - [`design/README.md`](../design/README.md) — scan-success motion (360ms), elevation tints, ember accent rules
> - Phase 0 already added `camera: ^0.11.0` and `google_mlkit_text_recognition: ^0.13.0` to `pubspec.yaml`. Camera permission strings are wired in `ios/Runner/Info.plist` (`NSCameraUsageDescription`) and `android/app/src/main/AndroidManifest.xml` (`android.permission.CAMERA`, `android.hardware.camera` with `required="false"`).

**Goal of Phase 3:** A signed-in user opens the **Scan a label** row on the Foods bottom sheet, the full-screen camera overlay launches, on-device OCR locks onto a nutrition facts panel, the values are pre-filled into a review form (with low-confidence fields flagged), and **Save** creates a `Food` row with `source = scan_label` and an `ocr_confidence` value.

Phase 3 explicitly does **not** ship: the Dashboard / Meals FAB camera entry points (Phase 6 / Phase 4 / Phase 7 wire those — Phase 3's only entry path is the existing Foods sheet row), per-tab routing (Phase 7), real persistence (future AWS phase), barcode scanning or third-party DB lookups (out of scope per spec §1.3), %DV detection (panel doesn't track DV), or any non-U.S. label format. The scanner runs on physical iOS / Android devices only — the `camera` and `google_mlkit_text_recognition` plugins do not run under `scripts/dev-web.sh`, so Phase 3 introduces a build-time stub for web (see §2 *Files added* → `label_detector_stub.dart`).

---

## 0. Prerequisites

- Phase 0, 1, 2 merged; working tree clean.
- `flutter analyze` and `flutter test` green on `main`.
- `scripts/dev-web.sh` produces Sign-in → Empty Dashboard → **View foods** → Foods list with the **Scan a label** row visibly disabled (40% opacity) on the bottom sheet — Phase 3 removes that disabled flag.
- A real iOS device (iOS 15+) and a real Android device (API 26+) are available for manual QA. The `camera` plugin's preview cannot be exercised on the iOS Simulator (Apple does not expose a camera there) and is unreliable in Android emulators without virtual-camera setup. Web is a hard non-target for the camera path.

---

## 1. Architecture in one paragraph

A `ScannerScreen` mounts a `CameraController`, renders the live preview + detection-frame chrome, and starts an image stream. Each streamed frame is forwarded (throttled) to a `LabelDetector` service which runs `google_mlkit_text_recognition` on the frame, returns the recognized text plus a per-block confidence, and asks a pure `LabelParser` to convert that text into a partial `Food` draft + per-field confidences. A `ScannerController` (Riverpod `StateNotifier`) tracks `ScanStage` (`aim → locked → captured → review`) using a stability window: when N consecutive recent frames all yield a parse with the same nutrient values for the same set of high-signal keywords, the stage flips to `locked`; on stability for ~500ms we auto-capture and transition to `review`. Manual shutter (the central ember button) bypasses stability and forces a capture from the most recent OCR result. Manual fallback (the pencil-simple side button) abandons the scan and pushes `FoodFormScreen.create()`. The review form pre-fills `NSField` widgets, attaches the "Low OCR confidence" error string to fields below the parser's confidence threshold, and on **Save** writes a `Food` with `source = scan_label` and the overall `ocr_confidence`.

---

## 2. Files added

### `lib/features/scanner/models/parse_result.dart`

Typed output of the parser. Keys are the same `snake_case` field IDs the `Food` model uses in `toJson()` — sharing the ID set with `food_form_screen.dart` (the `fName`, `fCalories`, etc. constants) keeps the review form a thin variation of the manual form.

```dart
class ParseResult {
  const ParseResult({
    required this.fields,
    required this.confidences,
    required this.overallConfidence,
    required this.rawText,
    required this.format,
    required this.parseSucceeded,
  });

  /// Field IDs (matching Food.toJson keys) → parsed value as String (the form
  /// works in Strings; the form's own validator converts to num).
  final Map<String, String> fields;

  /// Field IDs → 0..1 confidence. Missing entries mean "not detected".
  final Map<String, double> confidences;

  /// 0..1 mean across detected fields. Stored on Food.ocr_confidence on save.
  final double overallConfidence;

  /// Full OCR transcript joined with newlines — kept for debugging /
  /// manual-fallback prefill, not persisted.
  final String rawText;

  final LabelFormat format;

  /// False when parsing did not find enough required signal (Calories +
  /// Total Fat + Total Carbohydrate + Protein) to call this a label at all.
  /// Triggers the parse-failure → manual fallback path.
  final bool parseSucceeded;
}

enum LabelFormat { modernUS, pre2016US, unknown }
```

`overallConfidence` is the **arithmetic mean of per-field confidences for fields that are both detected and required** (Calories, Total Fat, Total Carbohydrate, Protein, Sodium, plus the serving size pair). Optional micros found at low confidence drag the average down too aggressively otherwise. The chip in the review form displays `"Scanned · ${(overallConfidence * 100).round()}% confidence"`.

`fields` only contains entries the parser detected — absent entries leave the corresponding form field empty. The form treats empty optional fields as `null`, which matches Phase 2's `food_form_screen.dart` semantics.

### `lib/features/scanner/services/label_parser.dart`

**Pure function. Zero dependencies on Flutter, ML Kit, or `dart:io`.** This is the unit of testability the spec rests on.

```dart
class LabelParser {
  const LabelParser();

  ParseResult parse(String ocrText, {Map<String, double>? blockConfidences});
}
```

Parser shape:

1. **Normalize** the input — lowercase, strip punctuation that isn't `. , % / -`, collapse whitespace runs, split into lines.
2. **Format detection** — presence of literal "Calories from Fat" → `LabelFormat.pre2016US`; otherwise look for "Vitamin D" or "Added Sugars" → `LabelFormat.modernUS`; else `unknown`.
3. **Keyword vocabulary.** A constant table of `(canonicalFieldId, regex, unitWhitelist)` tuples keyed off spec §2.2:

| Field ID                  | Regex (case-insensitive)                            | Unit              |
|---------------------------|------------------------------------------------------|-------------------|
| `name`                    | (not detected from the panel — left blank, user fills it) | — |
| `serving_size_amount` + `serving_size_unit` | `serving size[:\s]+(\d+(?:\.\d+)?)\s*(g|ml|oz|fl\s?oz|cup|cups|tbsp|tsp|patty|patties|bun|piece|slice|unit)` | — |
| `calories`                | `^calories[^a-z]*?(\d{1,4})\b` (line-anchored)       | kcal              |
| `calories_from_fat`       | `calories\s+from\s+fat[^a-z]*?(\d{1,4})`             | kcal (pre-2016)   |
| `total_fat_g`             | `total\s+fat[^a-z]*?(\d+(?:\.\d+)?)\s*g`             | g                 |
| `saturated_fat_g`         | `saturated\s+fat[^a-z]*?(\d+(?:\.\d+)?)\s*g`         | g                 |
| `trans_fat_g`             | `trans\s+fat[^a-z]*?(\d+(?:\.\d+)?)\s*g`             | g                 |
| `polyunsaturated_fat_g`   | `polyunsaturated\s+fat[^a-z]*?(\d+(?:\.\d+)?)\s*g`   | g                 |
| `monounsaturated_fat_g`   | `monounsaturated\s+fat[^a-z]*?(\d+(?:\.\d+)?)\s*g`   | g                 |
| `cholesterol_mg`          | `cholesterol[^a-z]*?(\d+)\s*mg`                      | mg                |
| `sodium_mg`               | `sodium[^a-z]*?(\d+)\s*mg`                           | mg                |
| `total_carbs_g`           | `total\s+carb(?:ohydrate)?[^a-z]*?(\d+(?:\.\d+)?)\s*g` | g               |
| `fiber_g`                 | `(?:dietary\s+)?fiber[^a-z]*?(\d+(?:\.\d+)?)\s*g`    | g                 |
| `total_sugars_g`          | `total\s+sugars?[^a-z]*?(\d+(?:\.\d+)?)\s*g`         | g                 |
| `added_sugars_g`          | `(?:incl\.?\s*)?(\d+(?:\.\d+)?)\s*g\s+added\s+sugars` and `added\s+sugars[^a-z]*?(\d+(?:\.\d+)?)\s*g` | g |
| `sugar_alcohols_g`        | `sugar\s+alcohol[s]?[^a-z]*?(\d+(?:\.\d+)?)\s*g`     | g                 |
| `protein_g`               | `protein[^a-z]*?(\d+(?:\.\d+)?)\s*g`                 | g                 |
| `vitamin_d_mcg`           | `vitamin\s+d[^a-z]*?(\d+(?:\.\d+)?)\s*mcg`           | mcg               |
| `calcium_mg`              | `calcium[^a-z]*?(\d+)\s*mg`                          | mg                |
| `iron_mg`                 | `iron[^a-z]*?(\d+(?:\.\d+)?)\s*mg`                   | mg                |
| `potassium_mg`            | `potassium[^a-z]*?(\d+)\s*mg`                        | mg                |
| `vitamin_a_mcg`           | `vitamin\s+a[^a-z]*?(\d+)\s*mcg`                     | mcg               |
| `vitamin_c_mg`            | `vitamin\s+c[^a-z]*?(\d+(?:\.\d+)?)\s*mg`            | mg                |

4. **Per-field confidence** = `min(blockConfidence, parseConfidence)` where:
   - `blockConfidence` is the ML Kit text block confidence for the line the match was extracted from (default 0.85 if the caller didn't supply one — useful for unit tests that pass plain text).
   - `parseConfidence` starts at 1.0 and gets penalties: `-0.15` if the unit is missing where one was expected, `-0.10` for ambiguous numbers (multiple numeric tokens on the same line — e.g., "Saturated Fat 2g 10%"), `-0.20` when the field appears on an indented sub-line and we had to reach back to the parent header to disambiguate.
5. **Fail-fast threshold:** if Calories or two of {Total Fat, Total Carbohydrate, Protein} are missing, return `ParseResult(parseSucceeded: false, ...)`. The UI uses that signal to fall back to manual entry.

`name` and `brand` are **never** parsed from the panel. Both fields stay blank; the user types them in the review form. (Brand text typically lives outside the panel rectangle anyway and produces noise.)

### `lib/features/scanner/services/label_detector.dart`

Wraps `google_mlkit_text_recognition`. Translates a stream of camera frames into a stream of `ParseResult`s with debouncing.

```dart
class LabelDetector {
  LabelDetector({
    LabelParser parser = const LabelParser(),
    Duration stabilityWindow = const Duration(milliseconds: 500),
    int frameStrideMs = 200, // process at most ~5 fps
  });

  /// Feed one camera frame. Internally throttles to `frameStrideMs`.
  Future<void> onFrame(CameraImage frame, int sensorOrientationDegrees);

  /// Latest parse, regardless of stability.
  ValueListenable<ParseResult?> get latest;

  /// Emits when the parser has produced ≥2 consecutive results within
  /// stabilityWindow whose required-field values are all equal. Used for
  /// auto-capture and the "locked" frame border.
  Stream<ParseResult> get locked;

  Future<void> dispose();
}
```

Implementation notes:
- Convert `CameraImage` → `InputImage` via `InputImage.fromBytes(...)` with the platform-correct `InputImageFormat` (`yuv_420_888` on Android, `bgra8888` on iOS) and the rotated `InputImageRotation` derived from the camera sensor + device orientation.
- Throttle: drop frames if `lastProcessedAt + frameStrideMs > now`. Don't queue — back-pressure is fine, the camera is producing frames at 30 fps.
- "Same parse" comparison for stability: compare the value strings of the required-field set (calories, total_fat, total_carbs, protein, sodium, serving_size_amount, serving_size_unit). Two parses match when all those entries are present in both and have equal values. This is more forgiving than a raw text equality check (OCR re-orders boxes between frames) and stricter than just keyword presence.
- `locked` is a broadcast stream; the controller listens.

### `lib/features/scanner/services/label_detector_stub.dart`

Web build can't link `google_mlkit_text_recognition` (the plugin throws `MissingPluginException` on web). Conditional import:

```dart
// label_detector.dart
export 'label_detector_stub.dart' if (dart.library.io) 'label_detector_io.dart';
```

The stub raises a `UnsupportedError` from `onFrame` and `locked` returns an empty stream. `ScannerScreen` surfaces this as a "Scanning is only available on iOS or Android" empty state when `Platform` is web. Phase 3 doesn't ship a faked detector for web — the manual-entry button on the scanner overlay always works, even on web, so a user who somehow lands on the scanner there has an exit path.

> **Convention:** Phase 3 names files `label_detector.dart` (the conditional facade), `label_detector_io.dart` (the real implementation, mobile-only), and `label_detector_stub.dart`. This is the same structure Flutter's first-party packages (`path_provider`, `firebase_core`) use for web stubs.

### `lib/features/scanner/scanner_controller.dart`

Riverpod `StateNotifier<ScanState>`. Owns the `CameraController` lifecycle and bridges the detector stream into UI state.

```dart
sealed class ScanStage {}
class Aiming extends ScanStage {}
class Locked extends ScanStage { Locked(this.preview); final ParseResult preview; }
class Captured extends ScanStage { Captured(this.result); final ParseResult result; }
class CameraDenied extends ScanStage {}
class CameraUnavailable extends ScanStage { CameraUnavailable(this.reason); final String reason; }

class ScanState {
  const ScanState({required this.stage, required this.cameraReady});
  final ScanStage stage;
  final bool cameraReady;
}

class ScannerController extends StateNotifier<ScanState> {
  ScannerController({LabelDetector? detector, CameraController? camera});

  Future<void> initialize();   // request permission, init camera, start stream
  void shutterPressed();       // force-capture from latest detector result
  void dismiss();              // pop overlay, dispose
  Future<void> dispose();
}

final scannerControllerProvider =
    StateNotifierProvider.autoDispose<ScannerController, ScanState>(
  (ref) => ScannerController(),
);
```

State transitions:
- `initialize()` → on permission denied: `stage = CameraDenied`. On no available cameras: `stage = CameraUnavailable("No camera on this device")`. On success: starts the image stream, transitions to `Aiming`.
- Detector emits a fresh `ParseResult`: if `parseSucceeded` and stability is met → `Locked(preview)`; otherwise stay in `Aiming`.
- After 500ms continuously in `Locked` → auto-capture: `Captured(result)`. The screen pushes the review form on this transition (consumed via a `ref.listen`).
- `shutterPressed()` → pull `detector.latest.value`. If it's a successful parse, transition to `Captured`. If it's `null` or `parseSucceeded: false`, surface a snackbar "Couldn't read a label — try again, or enter values manually" and stay in `Aiming`.
- `dispose()` releases the camera and the detector. `autoDispose` ensures this fires when the user pops the overlay.

### `lib/features/scanner/scanner_screen.dart`

Full-screen overlay matching `Scanner.jsx`.

- **Routing:** Pushed as a fullscreen `MaterialPageRoute<void>(fullscreenDialog: true)`. **Not** a stacked overlay-on-top-of-Foods — the JSX uses `position: absolute, zIndex: 30`; in Flutter that's a standalone route. Phase 7 may revisit if it has reasons to keep Foods rendered behind.
- **Background:** `Color(0xFF0B0F0D)` (matches `Scanner.jsx` literal). Not theme-aware — the scanner is always dark.
- **Camera preview:** Filling the screen via `CameraPreview(controller)`. Aspect ratio handled by wrapping in `FittedBox(fit: BoxFit.cover)` so the frame fills regardless of sensor aspect.
- **Detection frame:** Positioned via `Positioned.fromRect` with rect `(left: width*0.18, top: height*0.22, right: width*0.18, bottom: height*0.28)`. Rendered by `DetectionFrame` widget (below).
- **Top instruction text:** `Positioned(top: 68, left: 24, right: 24)`, centered. `InterTight 13/400` in `Color.fromRGBO(255, 255, 255, 0.8)`. Text is `"Hold steady…"` when stage is `Locked`, else `"Point at a nutrition facts label"`. On `CameraDenied`, becomes `"Camera access is off. Open Settings to enable it."`. On `CameraUnavailable`, becomes the `reason` string.
- **Close button:** Top-right, 58 from top, 20 from right, 40×40 circle, `Color.fromRGBO(0, 0, 0, 0.4)`, white `x` icon size 20. `onTap` → `Navigator.pop`.
- **Bottom controls row:** `Positioned(bottom: 40, left: 0, right: 0)`, centered, 24px gap.
  - Left spacer: `SizedBox(width: 44, height: 44)` (per JSX — keeps the shutter centered).
  - Shutter: 72×72 circle, ember-500 fill, 4px white border, white `camera` icon size 28, `ns.fabShadow`. `onTap` → `controller.shutterPressed()`. **`InkWell` ripple suppressed** (the ember background + border is the press affordance), but a `scale(0.98)` press animation via `AnimatedScale` matches the design system's micro-tap.
  - Manual fallback: 44×44 circle, `Color.fromRGBO(255, 255, 255, 0.15)`, white `pencilSimple` icon size 20. `onTap` → pop the scanner, push `FoodFormScreen.create()`.
- **State branching:**
  - `CameraDenied`: render the chrome with the message and a single "Open settings" button (uses `app_settings` — but we don't want a new dependency; Phase 3 uses a plain "Got it" button that pops back to Foods, and a follow-up phase can wire deep settings). The shutter button is hidden in this state.
  - `CameraUnavailable`: same chrome, no shutter, manual-entry button still works.
- **Side effect on `Captured`:** A `ref.listen<ScanState>` in `_ScannerScreenState.didChangeDependencies` watches for the `Captured` transition and replaces the route with `ReviewFormScreen(parseResult: state.stage.result)` via `Navigator.pushReplacement`.

### `lib/features/scanner/widgets/detection_frame.dart`

```dart
class DetectionFrame extends StatelessWidget {
  const DetectionFrame({super.key, required this.locked});
  final bool locked;
}
```

- 3px border, 14px radius. Border color: white when `!locked`, ember-500 when `locked`.
- Lock animation: `AnimatedContainer(duration: 220ms, curve: Cubic(0.2, 0, 0, 1.2))` for both border color and the `Matrix4.identity()..scale(locked ? 1.02 : 1.0)` transform.
- Locked glow: `boxShadow: [BoxShadow(color: ember500.withOpacity(0.30), blurRadius: 40), BoxShadow(color: ember500.withOpacity(0.15), blurRadius: 0, spreadRadius: 3)]`. Empty list when `!locked`. Animated via the same `AnimatedContainer`.
- **Corner ticks:** Four 22×22 widgets pinned to the frame's inside corners (`-2` from edge, mirroring the JSX). Each is two thick borders forming an L (4px stroke), with the appropriate `borderRadius` rounded corner so they hug the frame's 14px radius. Rendered as a subclassed `CustomPaint` because flutter `Border` doesn't natively support "two-sided rounded" corners — paint a path and stroke it.

### `lib/features/scanner/widgets/scanner_chrome.dart`

The non-camera, non-frame UI bits — top instruction text, close button, bottom controls. Pulled out so `ScannerScreen` reads cleanly. Internal use only; not exported.

### `lib/features/scanner/review_form_screen.dart`

Pre-filled review form. **Reuses the same field IDs and validator from `food_form_screen.dart`** — same layout primitive, different prefill source and a top chip + per-field confidence error.

```dart
class ReviewFormScreen extends ConsumerStatefulWidget {
  const ReviewFormScreen({super.key, required this.parseResult});
  final ParseResult parseResult;
}
```

- **Header:** Title `"Review scan"`. Left: `x` icon (22, ink-900), pops twice (the form route + the scanner route) so dismissing returns to the Foods list. Right: "Save" `TextButton` in `moss-700/600` `InterTight 15`. Disabled until validation passes (same validator as `food_form_screen.dart`).
- **Confidence chip row:** `Wrap` with one `Chip(tone: scan)` containing a 12px ember-700 `camera` icon and the text `"Scanned · ${(parseResult.overallConfidence * 100).round()}% confidence"`. 14px below the header.
- **Field grid:** Identical section ordering to `food_form_screen.dart` — Basic / Serving / Calories / Fats / Carbs & sugars / Protein / Cholesterol & sodium / Vitamins & minerals. **No** structural divergence from the manual form — the JSX `ReviewForm` showcases a subset only because the design proto is illustrative; the spec's review-form requirement is "pre-fill the same complete FDA field set the manual form supports." Reusing the exact form layout means a user can correct any field, including the rarely-detected micros, without an "Edit details" detour.
- **Prefill rule:** for each field ID present in `parseResult.fields`, set the controller's initial text to `parseResult.fields[id]`. Absent fields stay empty.
- **Per-field error rule:** for each field ID where `parseResult.confidences[id]` is below the low-confidence threshold (**0.65**, recorded as `kLowConfidenceThreshold` in `parse_result.dart`), set the field's `error` slot to the literal string `"Low OCR confidence · check the label"` (matches `Scanner.jsx` line 100 verbatim). The error shows immediately on screen entry — not only after a save attempt — so users see the prompt before they even tap Save. Once the user types into a low-confidence field, the error clears (per-field state `dismissedLowConfidenceErrors: Set<String>`); a subsequent validation failure of another kind still surfaces normally.
- **Save behavior:** Build a `Food` exactly like the manual form, but with `source: FoodSource.scanLabel` and `ocrConfidence: parseResult.overallConfidence`. Then `repo.create(food)`. After create, pop **twice** so the user lands on the Foods list with the new row at the top.

The validator and error display logic are factored out of `food_form_screen.dart` into a shared mixin (see §3 Files modified) rather than copy-pasted, since divergence here is exactly the kind of thing that becomes a bug six months later.

### `test/fixtures/scanner/`

Plain-text fixtures of representative OCR transcripts — these are what `LabelParser` chews on. Stored as `.txt` in the test tree so `LabelParser` is exercised without ML Kit, the camera, or any platform dependency.

- `modern_chobani.txt` — modern Chobani Greek yogurt panel transcript (Calories 80, Total Fat 0g, Saturated 0g, Sodium 50mg, Total Carb 6g, Fiber 0g, Total Sugars 4g (incl. 0g Added Sugars), Protein 14g, Vitamin D 0mcg, Calcium 150mg, Iron 0mg, Potassium 190mg).
- `modern_progresso.txt` — modern soup label with Trans Fat 0g, Cholesterol 25mg, all the indented sub-rows.
- `pre2016_skippy.txt` — pre-2016 Skippy peanut butter panel with Calories from Fat present, no Added Sugars, no Vitamin D.
- `noise_garbled.txt` — text with the right keywords but garbled values (e.g., "Calo ies 1 7O" with an OCR'd zero-as-O). Expected: parser succeeds for fields it can extract, returns low confidence (≤0.5) on the broken ones.
- `noise_unrelated.txt` — a receipt or random page text. Expected: `parseSucceeded: false`.

Loaded in tests via `File('test/fixtures/scanner/$name').readAsString()`. **Not** added to `pubspec.yaml`'s asset list — they're test inputs, not app assets.

---

## 3. Files modified

### `lib/features/foods/foods_list_screen.dart`

The `_openSheet` call currently passes `scanEnabled: false` (default) and no `onScan`. Phase 3 wires both:

```dart
Future<void> _openSheet(BuildContext context) {
  return AddFoodSheet.show(
    context,
    scanEnabled: true,
    onScan: () {
      Navigator.of(context).pop();
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => const ScannerScreen(),
        ),
      );
    },
    onManual: () {
      Navigator.of(context).pop();
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const FoodFormScreen.create(),
        ),
      );
    },
  );
}
```

Add the `import '../scanner/scanner_screen.dart';`.

### `lib/features/foods/widgets/add_food_sheet.dart`

No code change needed — Phase 2 already accepts `scanEnabled`/`onScan`. Phase 3 just stops passing `scanEnabled: false`. Once Phase 3 lands, **leave** the `scanEnabled` flag in the API: future phases (e.g., showing the scanner sheet on a device whose camera isn't available) will benefit from being able to disable the row again.

### `lib/features/foods/food_form_screen.dart`

Refactor: extract the validator + the field-key/initial-value plumbing into a `FoodFormControllerMixin` so `ReviewFormScreen` can reuse it instead of forking. Specifically:

- Move `_allIds`, `_requiredString`, `_requiredNumeric`, `_optionalNumeric`, `_validate`, `_readNum`, `_readStr`, `_initial(id, food)`, `_scrollToFirstError`, and the `_section` / `_twoCol` / `_field` builders into the mixin.
- The mixin exposes `Map<String, TextEditingController> get controllers` and `Map<String, String?> get errors`.
- `FoodFormScreen` keeps its create/edit Food assembly inside `_save`. The mixin handles validation only.
- `ReviewFormScreen` mixes in the same trait, plus its own constructor takes `parseResult`, prefills controllers from `parseResult.fields`, and adds a `dismissedLowConfidenceErrors` set + an override that injects "Low OCR confidence" into `errors` for low-confidence fields not yet dismissed.

This refactor is small (≈80 lines moved) and lands in the same PR as Phase 3 — splitting it into a separate "extract mixin" PR adds noise without de-risking anything.

### `lib/features/dashboard/empty_dashboard.dart`

No change. The Dashboard FAB → camera entry point is **Phase 6 / 7**, not Phase 3. Phase 3's only entry into the scanner is the Foods sheet row.

### `pubspec.yaml`

No new dependencies — `camera`, `google_mlkit_text_recognition`, `flutter_riverpod`, `phosphor_flutter` are all already present. Confirmed `intl` and `flutter_svg` are not needed.

If the verification step uncovers ML Kit linker / build issues on iOS (a known issue requires `ios/Podfile` to set `platform :ios, '15.1'` to satisfy ML Kit's minimum), update `ios/Podfile` then. Don't pre-emptively touch it.

### `ios/Runner/Info.plist`

Already has `NSCameraUsageDescription` from Phase 0. No change.

### `android/app/src/main/AndroidManifest.xml`

Already declares `android.permission.CAMERA` and the `<uses-feature>` with `required="false"`. No change.

---

## 4. Files deleted

None.

---

## 5. Tests

Prefer pure-Dart tests over widget tests for the scanner — the parser is the load-bearing piece, and it doesn't need Flutter to verify. The detector and screen tests use injectable fakes.

### `test/features/scanner/label_parser_test.dart`

- `parses modern Chobani fixture` — every required field present, `parseSucceeded: true`, `overallConfidence > 0.85`.
- `parses pre-2016 Skippy fixture` — `format == LabelFormat.pre2016US`, `calories_from_fat` present, `added_sugars_g` absent.
- `parses Progresso fixture with all indented sub-rows` — Saturated Fat, Trans Fat, Cholesterol all extracted with their headers.
- `garbled fixture flags low confidence` — broken numeric token's confidence ≤ 0.5; surrounding fields stay at full confidence.
- `unrelated text returns parseSucceeded: false` — receipt text doesn't trigger a false-positive parse.
- `requires kcal/g/mg unit where expected` — `"Total Fat 8"` (no unit) → field detected, confidence penalized by 0.15.
- `ignores percent-DV column when present` — line `"Total Fat 8g 10%"` → fat=8g, no spurious extraction of "10".
- `serving size pair extracts amount + unit` — `"Serving Size 1 cup (240ml)"` → amount=1, unit=cup.
- `name and brand are never set` — even when the OCR string contains an obvious product line.
- `overall confidence is mean of required-field confidences only` — micros at 0.4 don't tank the overall score when all required fields are 1.0.

### `test/features/scanner/label_detector_test.dart`

Use a fake `LabelParser` (deterministic outputs for given inputs) and a manually-driven frame source.

- `throttles to frameStride` — feeding 10 frames in 100ms produces ≤1 parse call.
- `emits locked after stability` — two equal parses within 500ms → `locked` stream fires once.
- `does not emit locked on parse drift` — if frame 2's `calories` differs from frame 1's, no lock.
- `latest is updated even without lock` — feeds a single frame, `latest.value` is the parse result.
- `dispose releases the recognizer` — calling `dispose()` cancels the inner `TextRecognizer.close()`.

### `test/features/scanner/scanner_controller_test.dart`

- `initialize transitions Aiming on success` — fake camera reports ready.
- `initialize transitions CameraDenied on permission denial`.
- `Captured fires after 500ms in Locked` — fake clock, fake locked stream.
- `shutterPressed forces Captured from latest successful parse`.
- `shutterPressed shows snackbar when latest is null or unsuccessful` — verify a SnackBar message broadcast (via a state-emitted `transientMessage` field rather than a real ScaffoldMessenger).
- `dispose stops the camera and detector`.

### `test/features/scanner/review_form_screen_test.dart`

Uses `ProviderScope.overrides` to inject a fake `FoodsRepository` (Phase 2 pattern).

- `prefills fields from parseResult.fields` — verify Calories controller has `"170"`.
- `omitted parser fields render empty controllers`.
- `low-confidence fields show "Low OCR confidence" error on entry` — confidence 0.4 → error visible without any user action.
- `typing into a low-confidence field clears its inline error`.
- `Save calls repo.create with source = scanLabel and ocr_confidence = overallConfidence`.
- `Save pops twice` — verify navigation depth.
- `Validation still applies` — clearing a required prefilled field then tapping Save shows "Required" and does not call `repo.create`.

### `test/features/scanner/scanner_screen_test.dart`

Use a `ProviderScope` override that injects a fake `ScannerController` exposing canned states.

- `renders Aiming chrome with white frame and aim instruction text`.
- `renders Locked frame in ember`.
- `Captured pushReplacement → ReviewFormScreen`.
- `CameraDenied state hides the shutter and shows the permission message`.
- `manual entry button always pushes FoodFormScreen.create()` — verify even in `CameraDenied`.

### `test/features/foods/foods_list_screen_test.dart` (modified)

Update the existing test:
- `tapping "Scan a label" pushes ScannerScreen` (replaces the Phase 2 "no-op when disabled" test).
- The `scanEnabled = false → 40% opacity, no tap` assertion moves into a new dedicated `add_food_sheet_test.dart` that exercises both flag values directly, so it isn't lost.

### `test/features/foods/widgets/add_food_sheet_test.dart` (new)

Hoist the disabled-state assertions out of the list-screen test.
- `scanEnabled false → "Scan a label" row is at 40% opacity and has no onTap`.
- `scanEnabled true → "Scan a label" row is fully opaque and onTap fires`.
- `Enter manually row is always enabled`.

---

## 6. Verification

After all changes:

- `flutter pub get` — no new transitives.
- `flutter analyze` — zero warnings.
- `flutter test` — all green. New / changed suites:
  - `label_parser_test.dart` (10 cases)
  - `label_detector_test.dart` (5 cases)
  - `scanner_controller_test.dart` (6 cases)
  - `review_form_screen_test.dart` (7 cases)
  - `scanner_screen_test.dart` (5 cases)
  - `add_food_sheet_test.dart` (3 cases)
  - `foods_list_screen_test.dart` updated (1 modified case)
- `scripts/dev-web.sh` — manual flow on web (the camera path isn't exercisable here):
  1. Sign in → Empty Dashboard → **View foods**.
  2. Tap FAB → sheet up; **Scan a label** row is now fully opaque (no longer disabled).
  3. Tap **Scan a label** → scanner pushes; the `LabelDetector` stub renders the chrome with the "Scanning is only available on iOS or Android" message and a working manual-fallback button.
  4. Tap the manual-fallback button → `FoodFormScreen.create()` pushes from underneath the scanner. Save → new Food row appears in the Foods list with `source: manual`.
- **iOS device QA** (required before merge):
  1. Build to a real iPhone (`flutter run --release -d <device>`).
  2. First scanner launch shows the system camera permission prompt with the `NSCameraUsageDescription` text.
  3. Granting permission → live camera preview fills the screen, detection frame visible.
  4. Point at a real nutrition label (any pantry item works) → frame border transitions to ember within ~1s of stable framing → review form pushes with values pre-filled.
  5. Confidence chip displays a percentage that's plausible (>70% on a clear, well-lit label).
  6. Save → Foods list, new row at the top with the "scanned" badge.
  7. Tap the new row → detail screen shows the `Scanned · NN%` chip in scan tone.
  8. Re-launch the scanner; deny permission this time (uninstall + reinstall the app first to reset). The `CameraDenied` state renders correctly and the manual-fallback button still works.
- **Android device QA** (required before merge): same flow on an Android device (API 26+ — a Pixel 4a or similar). Confirms YUV→InputImage rotation handling on landscape sensors.
- Light/dark toggle (system) — the scanner overlay is intentionally dark in both modes; the review form theme-switches normally; the FDA panel on the resulting food's detail screen stays printed-label white.

---

## 7. Visual regression checks

Compare against `Scanner.jsx` in `design/ui_kits/mobile/index.html`:
- Detection frame inset (top 22% / left+right 18% / bottom 28%) — verify with a 390×844 mock window.
- Frame radius 14, border 3px, corner-tick stroke 4px / length 22.
- Locked color = ember-500; locked shadow visible against the dark feed.
- Top instruction baseline 68 from top.
- Close button 58 from top, 20 from right.
- Bottom shutter 72×72 ember-500 with 4px white border, 40 from bottom.
- Review form chip = `tone="scan"` (ember-100 bg, ember-700 text) with the camera icon.
- Low-confidence field's red border + 12px error string under the field.

Side-by-side screenshots in the PR description (not the repo).

---

## 8. Out of scope for Phase 3

- **Dashboard / Meals FAB camera entry (Phase 4 / 6 / 7).** The shutter is reachable only via the Foods sheet's "Scan a label" row in Phase 3.
- **Bottom tab bar (Phase 7).** Foods → Scan reachable via the existing throwaway Empty Dashboard entry point.
- **Real persistence (future AWS phase).** Scanned foods reset on app restart, same as manual ones.
- **Account deletion / settings (Phase 8).**
- **`logEntry.nutrition_snapshot` (Phase 6).** Scanning produces Foods, not LogEntries.
- **Barcode scanning / external nutrition DB lookup.** Out of scope per spec §1.3 — the app reads the printed label, period.
- **Label localization.** U.S. FDA labels only. Non-U.S. label formats (UK "per 100g", EU energy in kJ, JP labels) are out of scope.
- **%DV extraction.** Spec doesn't track DV; the parser actively ignores percent tokens (so they don't pollute the value column).
- **Image capture / cropping for storage.** No "saved scan" image is persisted alongside the Food. The OCR text is consumed on-the-fly and discarded.
- **Multi-panel detection.** If a label has two side-by-side panels (e.g., bilingual or "as packaged / as prepared"), the parser will pick whichever one's keywords dominate. We don't try to disambiguate.
- **Auto-name from package text.** The `name` field is left blank for the user to fill — see §2 (parser doesn't touch name/brand).
- **Confidence calibration.** The 0.65 low-confidence threshold and the per-penalty deltas (`-0.15` no-unit, `-0.10` ambiguous, `-0.20` indent-reach) are first-pass values. Phase 9 testing can re-tune them once we have device-side telemetry from a few dozen real scans.

---

## 9. Risks

| Risk | Mitigation |
|---|---|
| ML Kit produces inconsistent text-block ordering between frames, breaking stability detection | Stability comparison uses parsed required-field values, not raw block order or text. |
| Camera image format/rotation handling differs between iOS and Android, leading to OCR'ing rotated text | Test on both devices in §6 before merge; rotation is derived from sensor + device orientation, not assumed. |
| Auto-capture fires prematurely on a partial label (Calories visible, rest still being framed) | Stability requires the **full required set** (Calories + fat + carb + protein + sodium + serving) — a partial label fails `parseSucceeded` and never enters `Locked`. |
| Real-world labels have OCR-hostile glare/shadow → user gets a low-confidence form they don't want to correct | The parse-failure path drops to manual entry with a clear notice ("Couldn't read the label. Enter the values by hand."). The shutter snackbar makes failure visible during aim. |
| Reusing `food_form_screen` controllers via mixin causes a state leak between manual and review forms | Each screen owns its own state; the mixin only shares the **shape** (field IDs, validator). Tests in `review_form_screen_test.dart` confirm no leakage by checking that `ProviderScope` overrides are scoped per-screen. |
| `google_mlkit_text_recognition` adds significant binary size / iOS build time | Already declared in Phase 0; the cost is a Phase 0 sunk-cost. If iOS build breaks on `min ios deployment 15.0`, set `platform :ios, '15.1'` in `ios/Podfile`. |
| The dev-web flow can no longer fully exercise Phase 3 features | Web stub in `label_detector_stub.dart` keeps the Foods → sheet → manual-fallback path runnable on web; the camera+OCR loop is mobile-device-only. Documented in §6 verification. |
| Pre-2016 vs modern format detection is fragile (a product printed before 2016 with both phrases is possible) | Format is informational only — the parser doesn't gate field extraction on it. Fields present in either format are extracted regardless. |
| Stability window of 500ms is too eager on low-end Android devices that take >500ms per frame | `frameStrideMs = 200` already targets ≤5 fps; if a frame takes 600ms a single fresh parse won't fire stability. Manual shutter is always available. |

---

## 10. Outstanding questions

These need answers before implementation begins. Most have a recommended answer (in *italics*) the implementer can run with if no further input arrives, but flagging them here so the choice is explicit.

| # | Question | Recommendation |
|---|---|---|
| 1 | **Auto-capture vs. manual-only.** Should Phase 3 ship auto-capture at all, or require the shutter every time? Auto-capture is friendlier but feels jumpy when it fires on a partially-framed label. | *Ship auto-capture. Stability requires the full required-field set, so partial labels can't trigger it. Manual shutter remains as the override.* |
| 2 | **Low-confidence threshold.** The plan uses 0.65. Should it be tighter (0.75 — fewer false-confidence claims) or looser (0.55 — fewer noisy "check the label" prompts)? | *0.65 first-pass; revisit once real-device scans land.* |
| 3 | **Fallback on parse failure — preserve any partial reads?** When `parseSucceeded: false` we drop to `FoodFormScreen.create()`. Should the partial reads from `ParseResult.fields` prefill the manual form? | *Yes — extend `FoodFormScreen` to accept an optional `Map<String, String> prefill` and pass whatever the parser did extract. The user can clear what they don't want. Lower bar than the review form (which requires `parseSucceeded`).* |
| 4 | **Confidence chip rounding.** Is `94%` always `(0.94 * 100).round()`, or do we floor to avoid ever showing `100%` on a still-imperfect read? | *Round normally, but cap at 99% so we never claim 100% certainty.* |
| 5 | **Brand auto-fill from off-panel text.** ML Kit returns text outside the detection frame too. Should we attempt to extract brand from the largest non-panel text block? | *No in Phase 3. Brand auto-fill is a polish item — gated on real-device noise levels, which we don't have data on yet. Phase 8 polish.* |
| 6 | **Scan failure analytics.** Do we instrument parse-failure rate / confidence distribution? | *Not in Phase 3. The future AWS phase will own analytics; recording them client-only now is dead code. Calibration in Phase 9 can use a debug-only `flutter test` harness against on-device captures rather than a production pipe.* |
| 7 | **`ocr_confidence` storage type.** Spec §2.3 lists it as nullable numeric. Is `double` (0..1) correct, or should it be percent (`int 0..100`)? | *`double` 0..1. Matches the React proto's data shape and avoids representation error from `*100`/`/100` round-trips.* |
| 8 | **Detection frame as crop region.** Currently the parser sees ML Kit's output for the full frame. Should we crop the camera image to the detection-frame rect before recognition? | *Crop in a follow-up. Phase 3 keeps the full-frame OCR — the parser's keyword anchoring (`Total Fat`, etc.) is robust to surrounding noise. Cropping requires platform-specific image manipulation that isn't worth the complexity until we see false-positive parses from off-panel text.* |
| 9 | **Stability comparison — exact equality or near-equality?** Should `calories: 170` and `calories: 171` (one-frame OCR drift) count as "same" for lock detection? | *Exact equality. OCR drift on a stable label is rare for integer kcal; allowing fuzz invites lock-on-wrong-value. If real-device QA shows excessive lock failures on otherwise-stable framing, loosen to ±1 kcal in a follow-up.* |
| 10 | **Editing a scanned food preserves `source` + `ocr_confidence` (Phase 2 decision).** Confirming: when the user taps Save in the review form and it succeeds, then later edits that food via the pencil icon, the source stays `scan_label` and the confidence stays the original capture's value? | *Yes. Phase 2 §9 row 6 already locks this in; restating to anchor it. The edit affordance corrects readings, it doesn't change provenance.* |

---

## 11. Decisions already made

These are settled — recording for the implementer to avoid re-litigation.

| # | Question | Decision |
|---|---|---|
| 1 | Where does the scanner mount in the route stack? | **Pushed `MaterialPageRoute(fullscreenDialog: true)` from the Foods sheet.** Not an overlay layered above the Foods list. The JSX uses absolute positioning because the React proto has no router; Flutter's full-screen dialog is the right idiom. |
| 2 | How is the camera image stream consumed? | **`CameraController.startImageStream` → throttled to ~5 fps via `frameStrideMs = 200` → ML Kit `TextRecognizer`.** No background isolate in Phase 3 — ML Kit dispatches off the UI thread internally. |
| 3 | Does the scanner remember where the user came from to "Save back" appropriately? | **No.** Save always pops twice and lands on Foods. The scanner is reachable from one place in Phase 3. |
| 4 | Are scanned-food images stored? | **No.** Only the parsed values + `ocr_confidence`. Storing the raw image is out of scope per spec §1.3 and a privacy-surface decision for the AWS phase. |
| 5 | Does the review form expose every Food field, or only the "common" fields the JSX shows? | **Every field**, matching `food_form_screen.dart`. The JSX subset is illustrative. |
| 6 | What's the entry point on the Foods sheet pre-tab-bar? | **Existing "Scan a label" row** — Phase 2 left it disabled at 40% opacity. Phase 3 enables it. |
| 7 | Where does the parser live in the layer stack? | **Pure Dart, no Flutter / no plugin imports.** Sits under `lib/features/scanner/services/` for proximity to its caller; the only thing keeping it from `lib/data/` is that nothing else needs it. |
| 8 | Does the scanner show on web? | **No.** `label_detector_stub.dart` raises `UnsupportedError`; the screen renders a fallback message and the manual-entry button. |
| 9 | Is `source = scan_label` flippable to `manual` on edit? | **No** — preserved (Phase 2 §9 row 6). |
