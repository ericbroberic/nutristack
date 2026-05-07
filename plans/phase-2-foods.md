# Phase 2 — Foods: Manual Entry, Detail, & List

> **Source:** [`PLAN.md`](../PLAN.md) Phase 2
> **Predecessor:** [`plans/phase-1-mock-data.md`](./phase-1-mock-data.md)
> **Design references:**
> - [`design/uploads/spec.md`](../design/uploads/spec.md) — product spec v1.3
>   - §2.2 Tracked Nutrition Fields — full FDA label field list + nullability rules
>   - §2.3 Entity Schemas → Food — logical schema and `source` enum
>   - §3.2 Foods tab — list ordering, search, bottom-sheet behavior, "Used in N meals"
>   - §4.4 Logical Entities — the future-phase table mirror
> - [`design/ui_kits/mobile/components/FoodsList.jsx`](../design/ui_kits/mobile/components/FoodsList.jsx) — list, search, FAB, bottom sheet
> - [`design/ui_kits/mobile/components/FoodDetail.jsx`](../design/ui_kits/mobile/components/FoodDetail.jsx) — FDA-style nutrition panel
> - [`design/ui_kits/mobile/components/Scanner.jsx`](../design/ui_kits/mobile/components/Scanner.jsx) — `ReviewForm` block (Phase 3) — defines the 2-column grid pattern that the manual form reuses
> - [`design/ui_kits/mobile/components/primitives.jsx`](../design/ui_kits/mobile/components/primitives.jsx) — `Field`, `Header`, `Card`, `Chip`, `Button`, FAB shadow
> - [`design/README.md`](../design/README.md) — voice, motion, elevation, iconography

**Goal of Phase 2:** A signed-in user can add a Food manually, see it in a searchable list with the design-spec layout, tap into a printed-FDA-label detail view, and edit the Food again. This establishes the in-memory `FoodsRepository` surface that scanning (Phase 3) and meals (Phase 4) build on, without committing to either yet.

Phase 2 explicitly does **not** ship the camera/OCR pipeline (Phase 3), the "Used in N meals" join (needs Meals — Phase 4), the bottom tab bar (Phase 7), real persistence across restarts (future AWS phase), or account deletion (Phase 8). The bottom sheet's "Scan a label" row is rendered in a **disabled** visual state until Phase 3 wires it up — see [§7](#7-out-of-scope-for-phase-2).

---

## 0. Prerequisites

- Phase 0 + Phase 1 merged; working tree clean.
- `flutter analyze` and `flutter test` green on `main`.
- `scripts/dev-web.sh` produces a Sign-in → Empty Dashboard flow.

---

## 1. Files added

### `lib/data/models/food.dart`

Dart class mirroring `Food` from `spec.md` §2.3. The fixture key set comes from spec §2.2 — every FDA field present, with nullability matching the spec's rules.

```dart
enum FoodSource { manual, scanLabel }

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

    // Required macros (spec §2.2 — non-nullable in seeded data + manual entry)
    required this.calories,
    required this.totalFatG,
    required this.totalCarbsG,
    required this.proteinG,
    required this.sodiumMg,

    // Nullable macros
    this.caloriesFromFat,
    this.saturatedFatG,
    this.transFatG,
    this.polyunsaturatedFatG,
    this.monounsaturatedFatG,
    this.fiberG,
    this.totalSugarsG,
    this.addedSugarsG,
    this.sugarAlcoholsG,

    // Nullable micros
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

  factory Food.fromJson(Map<String, dynamic> j); // snake_case keys ↔ this shape
  Map<String, dynamic> toJson();

  Food copyWith({ /* every field */ });

  // Field-level (...)
}
```

- `source` is the enum with the `scan_label` JSON value mapping to `FoodSource.scanLabel`.
- `ocrConfidence` is nullable and is only ever populated for `scan_label` rows (Phase 3 writes it; Phase 2 only reads it from seeded fixtures).
- `fromJson` accepts `num` for numerics and stores them as `num` to preserve int/double fidelity from the seed file.
- `copyWith` is required because the form screen edits one field at a time and the repository's `update` works on whole instances.

### `lib/data/foods_repository.dart`

In-memory CRUD against `assets/mock_data/foods.json`. Same shape as `ProfileRepository` — async first read, then in-memory cache. Follows the same constructor-injectable `AssetBundle` pattern so widget tests can stub the seed.

```dart
class FoodsRepository {
  FoodsRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  Future<List<Food>> list();             // seed-then-cache, returns by updatedAt desc
  Future<Food?> getById(int id);
  Future<Food> create(Food draft);       // assigns id, sets created/updated, broadcasts
  Future<Food> update(Food food);        // bumps updatedAt, broadcasts
  Future<void> delete(int id);           // removes, broadcasts (used by future phases)
  Stream<List<Food>> watch();            // broadcasts on every mutation
}

final foodsRepositoryProvider = Provider<FoodsRepository>((_) => FoodsRepository());
```

- IDs auto-assign as `max(existing.id) + 1`. Seed IDs start at 1.
- `create` and `update` set `updatedAt = DateTime.now()`; `create` also sets `createdAt`.
- The internal list is broadcast via `StreamController<List<Food>>.broadcast()` so the list screen rebuilds on add/edit.
- "Recent" ordering: `updatedAt` descending. (Spec §3.2 says "most-recently-used, then alphabetical" — usage data only exists once Phase 6 ships logs. Recording this assumption explicitly so Phase 6 can revisit it.)

### `assets/mock_data/foods.json`

**Empty array (`[]`).** Phase 2 ships with no seeded foods — the user starts with a blank library and adds entries by hand. This means:

- The list screen's no-search empty state ("No foods yet. Add one to get started.") is visible on first launch and must be implemented in Phase 2 (not deferred to Phase 8 polish).
- Test fixtures live under `test/fixtures/foods/*.json` and are loaded into the repository via the constructor-injectable `AssetBundle` — they are not part of the shipped asset bundle.
- Manual QA of the `scan_label` source chip / OCR confidence rendering uses a fixture-loaded test build until Phase 3 produces real scanned foods.

### `lib/features/foods/foods_controller.dart`

Riverpod glue that exposes the repository state to widgets without leaking the stream API.

```dart
final foodsListProvider = StreamProvider<List<Food>>((ref) {
  final repo = ref.watch(foodsRepositoryProvider);
  return repo.watch();
});

final foodSearchQueryProvider = StateProvider<String>((_) => '');

final filteredFoodsProvider = Provider<AsyncValue<List<Food>>>((ref) {
  final all = ref.watch(foodsListProvider);
  final q = ref.watch(foodSearchQueryProvider).trim().toLowerCase();
  return all.whenData((foods) {
    if (q.isEmpty) return foods;
    return foods.where((f) =>
      f.name.toLowerCase().contains(q) ||
      (f.brand?.toLowerCase().contains(q) ?? false)
    ).toList();
  });
});
```

Search is case-insensitive substring on `name` + `brand` — matches `FoodsList.jsx` exactly. PLAN.md uses the word "fuzzy"; the JSX is substring; substring is the source of truth for Phase 2. Revisit if typo-tolerance becomes a real complaint.

### `lib/features/foods/foods_list_screen.dart`

Match `FoodsList.jsx`:

- **`Scaffold` background:** `ns.bg` (paper-50).
- **Sticky header (`floating: false`):** Title "Foods" centered (`InterTight 16/600 ink-900`). Left: dots-three icon (Phosphor `dotsThree`, 22, ink-700). Right: gear-six icon (`gearSix`, 20, ink-700). Bottom 1px border in `ns.border` (paper-200), `ns.bg` background. Implementation: `SliverPersistentHeader` pinned, or a fixed `Container` above the scroll view.
- **Search field:** `Field`-shaped widget with `magnifyingGlass` leading icon and placeholder "Search by name or brand". Padding `12px 20px`. Two-way bound to `foodSearchQueryProvider`.
- **Section eyebrow:** "RECENT" — `InterTight 11/600 ink-500`, letter-spacing 2px, all-caps, top margin 8px / bottom margin 8px. Padding-x 20px.
- **Food rows (un-carded, divider between):**
  - Tap target: full-width, padding 12px vertical / 0 horizontal.
  - 1px `ns.border` divider between rows; **none** after the last row.
  - Left column (flex 1): Name in `InterTight 15/600 ink-900`. Below: `<brand> · <serving>` — concatenated as `f.brand ?? ''` + `' · '` + serving display, in `InterTight 12.5/400 ink-500`. If `source == scanLabel`, append `' · '` + the literal text "scanned" in `ember-700/600`.
  - Right column: kcal value in `JetBrainsMono 16/500 ink-900`, "KCAL" label below in `InterTight 10/400 ink-500` letter-spacing 1, all-caps.
  - Trailing: `caretRight` icon, 16, `ns.fg4` (ink-300), 10px from the value column.
- **Empty states (two distinct cases):**
  - **No foods at all** (search query is empty + repository is empty) — centered "No foods yet." in `Fraunces 22/500 ink-700` and below, "Add one to get started." in `InterTight 14/400 ink-500`. 60px vertical padding. This is the first-launch state since Phase 2 ships with no seed data.
  - **No search match** (query non-empty + filtered list empty) — centered `"No foods match \"$q\"."` in `InterTight 14/400 ink-500`, 60px padding.
- **FAB:** Bottom-right, 20px from edges, **above** the future tab bar safe area (use a `Padding` of 92 from bottom for now since the tab bar arrives in Phase 7). 58×58 ember-500 circle, **plus** icon (white, 26px, bold weight), `ns.fabShadow`. Tap opens `AddFoodSheet`.

**Serving display string:** Phase 2 helper: `"${amount} ${unit}"` (e.g., `"1 cup"`). If `description` is set, prefer `description` over the computed string (matches the spec's free-form override).

### `lib/features/foods/widgets/add_food_sheet.dart`

Modal bottom sheet matching the FoodsList.jsx sheet block:
- Scrim: `Color.fromRGBO(28, 42, 34, 0.4)`.
- Sheet: `ns.surface`, top corners radius 28, `ns.shadows` level 4.
- Handle pill: 40×4 in `ns.borderStrong` (paper-300), 14px below top edge, centered.
- Title: "Add a food" in `Fraunces 22/500 ink-900`, margin-bottom 14.
- Two rows (each 14px padding, 12px radius, surface bg, hairline shadow, `caretRight` trailing):
  - **Scan a label** — ember-100 icon bg, ember-700 `camera` icon. Subtitle: "Point the camera at a nutrition facts panel."
  - **Enter manually** — moss-100 icon bg, moss-700 `pencilSimple` icon. Subtitle: "Type the values yourself."
- Tap "Enter manually" → close sheet, push `FoodFormScreen.create()`.
- **"Scan a label" row is rendered in a disabled visual state** in Phase 2: 40% opacity on the entire row (icon background, text, caret), no ripple/InkWell, no `onTap` handler. The row stays in the layout for visual fidelity. Phase 3 removes the disabled flag and wires `onTap` to push the scanner overlay.

### `lib/features/foods/food_detail_screen.dart`

Match `FoodDetail.jsx`:

- **Header:** Title is **the food's name** (matches `FoodDetail.jsx`; better wayfinding than the literal "Food" the PLAN.md draft text suggests). Left: `arrowLeft` (22, ink-900) → `Navigator.pop`. Right: `pencilSimple` (20, ink-700) → push `FoodFormScreen.edit(food)`.
- **Display name:** `Fraunces 26/500 ink-900`, letter-spacing -0.015em, `opsz` 96, padding `(16, 20, 0, 20)`.
- **Subtitle row:** `<brand · >$serving<· N servings per container>` in `InterTight 13/400 ink-500`, margin-top 4. The `servings_per_container` count is appended as a third dot-separated segment when non-null (e.g., "Chobani · 1 cup · 4 per container") so the value is visible somewhere in the UI without needing a dedicated row.
- **Chips row:** 6px horizontal gap, margin-top 10. `Wrap` so it folds on narrow screens.
  - If `source == scanLabel`: scan-tone chip with leading `camera` icon (12, ember-700) and label `"Scanned · ${(ocrConfidence * 100).round()}%"`. If `ocrConfidence` is null, just `"Scanned"`.
  - Else: neutral-tone chip "Manual entry".
  - **No "Used in N meals" chip in Phase 2** — Meals don't exist until Phase 4. Phase 4 adds it back. (PLAN.md mentions the chip; documenting the deferral here so Phase 4 picks it up.)
- **FDA panel:** White card, 2px `ink-900` border, 4px corner radius, padding `(14, 16, 14, 16)`, margin-top 18. **Always white card with ink-900 border in both light and dark** — the panel is a deliberate "printed label" visual quote per spec; do not theme it.
  - Title: "Nutrition Facts" in `Fraunces 22/700 ink-900`, letter-spacing -0.01em.
  - Serving line: serving display in `InterTight 12/400 ink-700`, margin-top 2.
  - **8px ink-900** horizontal rule, margin `8 0 6`.
  - **Calories row** — `PanelRow` with `bold: true, big: true`. Label "Calories", value `kcal` rendered in `Fraunces 26/700 ink-900` on the right.
  - **2px ink-900 rule.**
  - **Row inclusion rule (split by FDA-label commonality):**
    - **"Common" rows always render**, with `"—"` (em dash) shown in the value column when the value is null. These are the rows printed on every modern U.S. FDA label: Total Fat, Saturated Fat, Trans Fat, Cholesterol, Sodium, Total Carbohydrate, Dietary Fiber, Total Sugars, Added Sugars, Protein, Vitamin D, Calcium, Iron, Potassium.
    - **"Uncommon" rows render only when the value is non-null** — they are omitted entirely otherwise. These are: Calories from Fat (older labels only), Polyunsaturated Fat, Monounsaturated Fat, Sugar Alcohols, Vitamin A, Vitamin C.
  - Macro rows in spec order — Total Fat, Saturated Fat (indent), Trans Fat (indent), Polyunsaturated Fat (indent, uncommon), Monounsaturated Fat (indent, uncommon), Cholesterol, Sodium, Total Carbohydrate, Dietary Fiber (indent), Total Sugars (indent), Added Sugars (indent — single, matching JSX), Sugar Alcohols (indent, uncommon), Protein.
  - **2px ink-900 rule.**
  - Micro rows — Vitamin D, Calcium, Iron, Potassium (common — render with `"—"` if null), Vitamin A, Vitamin C (uncommon — omit if null).
  - %DV column: spec doesn't track DV, so the JSX placeholders (`"10%"`, `"3%"`) are static stand-ins. **Phase 2 does not show a %DV column** — drop the third cell entirely. Phase 8 polish can reintroduce it if a DV table is added.

Reusable internal widget: `_PanelRow({label, value, bold, indent, big})` mirrors the JSX helper.

### `lib/features/foods/food_form_screen.dart`

Manual entry / edit form. Two construction paths:

```dart
FoodFormScreen.create();         // new food, all fields blank
FoodFormScreen.edit(Food food);  // pre-fills every field; locks `source` to existing value
```

- **Header:** Title "Add food" (create) / "Edit food" (edit). Left: `arrowLeft` → `Navigator.pop`. Right: "Save" `TextButton` in `moss-700/600` `InterTight 15`. Disabled until form passes validation.
- **Body:** `SingleChildScrollView` of section blocks. Each section is an eyebrow label (11/600 ink-500 letter-spacing 2 uppercase) followed by `Field` widgets. Sections, in order:
  1. **Basic** — Name (full width, required), Brand (full width).
  2. **Serving** — Amount (numeric) + Unit (string) in a 2-column row, Description (full width), Servings per container (numeric, full width).
  3. **Calories** — Calories (numeric, required) + Calories from fat (numeric, optional) in a 2-column row.
  4. **Fats** — Total fat (req) + Saturated fat in a 2-col row, Trans fat + Polyunsaturated in a 2-col row, Monounsaturated full width.
  5. **Carbs & sugars** — Total carbs (req) + Fiber, Total sugars + Added sugars, Sugar alcohols full width.
  6. **Protein** — Protein (req, full width).
  7. **Cholesterol & sodium** — Cholesterol + Sodium (req) in a 2-col row.
  8. **Vitamins & minerals** — Potassium + Vitamin D, Calcium + Iron, Vitamin A + Vitamin C in three 2-col rows.

Each numeric `Field` has the unit suffix from the spec (`g`, `mg`, `mcg`, `kcal`) in `JetBrainsMono 13 ink-500` per `Field`'s built-in `unit` slot.

- **Keyboard:** numeric fields use `TextInputType.numberWithOptions(decimal: true)`, with a Done action.
- **Validation (on save tap):**
  - Required strings: name, serving size unit. Required numerics: serving size amount, calories, total fat g, total carbs g, protein g, sodium mg.
  - Numerics must parse to a non-negative `num`.
  - Failing fields render `Field`'s `error` slot ("Required" or "Must be a number ≥ 0").
  - First failing field scrolls into view.
- **Save behavior:**
  - Create: build a `Food` with `source: FoodSource.manual`, `ocrConfidence: null`, then `repo.create(food)`. Pop back to the list.
  - Edit: `food.copyWith(...)` retaining the original `source` and `ocrConfidence`. Editing a `scan_label` food does **not** flip its source to `manual` — the scanner produced it; later corrections don't rewrite that provenance. The edit affordance is for fixing OCR misreads, not for changing how the entry was captured.

### `lib/features/foods/widgets/nutrition_panel.dart`

Pull `_PanelRow` and the panel layout from `food_detail_screen.dart` into a reusable widget. The Scanner's `ReviewForm` (Phase 3) and the Meal builder totals (Phase 4) won't reuse this — they each have their own layout — but factoring it out keeps `food_detail_screen.dart` readable.

### `lib/features/foods/widgets/food_row.dart`

The repeating row used in `FoodsListScreen`. Factoring it out keeps the list build method short and gives Phase 4 (meal builder food picker) a reusable list row. Public surface:

```dart
FoodRow({required Food food, VoidCallback? onTap, bool divider = true});
```

### `lib/features/foods/widgets/empty_state.dart`

Tiny widget for the "No foods match …" state. Reusable by Meals/Plans empty states later.

---

## 2. Files modified

### `lib/features/dashboard/empty_dashboard.dart`

Phase 1's empty Dashboard is throwaway scaffolding. Phase 2 keeps it as the post-sign-in landing screen but adds a "View Foods" button that pushes `FoodsListScreen`. Phase 7 **must delete this widget entirely** when the tab bar lands — the file is not part of the long-term shape.

```dart
// Two centered buttons:
//   "View foods" → Navigator.push(MaterialPageRoute(builder: (_) => FoodsListScreen()))
//   "Sign out"   → authControllerProvider.notifier.signOut()
```

> **Note for Phase 7:** `lib/features/dashboard/empty_dashboard.dart` and the `SignedIn → EmptyDashboardScreen` branch in `lib/features/auth/auth_gate.dart` are throwaway. The tab bar lands on the real Dashboard (Phase 6) by default, and `auth_gate.dart` should switch its `SignedIn` case to the tab-bar shell at that point. Update [`PLAN.md`](../PLAN.md) Phase 7 §7.1 to call this out explicitly when Phase 7 is planned.

### `pubspec.yaml`

No new dependencies. `phosphor_flutter` (already present) supplies every icon used (`dotsThree`, `gearSix`, `magnifyingGlass`, `caretRight`, `arrowLeft`, `pencilSimple`, `camera`, `plus`).

If `intl` is not yet used elsewhere, the form's numeric formatting can use `dart:core` directly — leave `intl` for Phase 6 (date pickers).

### `lib/features/auth/auth_gate.dart`

No change required (still `SignedIn → EmptyDashboardScreen`).

---

## 3. Files deleted

None.

---

## 4. Tests

### `test/data/models/food_test.dart`

- `Food.fromJson` round-trips a fully-populated fixture (every nullable field present).
- `Food.fromJson` round-trips a minimal fixture (only required fields; nullables absent).
- `Food.toJson` after `copyWith` produces stable output.
- `FoodSource` JSON round-trip: `"scan_label" ↔ FoodSource.scanLabel`, `"manual" ↔ FoodSource.manual`.

### `test/data/foods_repository_test.dart`

- `list()` after first call returns the seeded count (use a `TestAssetBundle` with a controlled `foods.json` fixture).
- `create(...)` assigns id = `max + 1`, sets timestamps, broadcasts on the watch stream.
- `update(...)` mutates by id, bumps `updatedAt`, broadcasts.
- `delete(id)` removes by id, broadcasts.
- `getById(missing)` returns `null`.
- `list()` returns rows ordered by `updatedAt` descending.

### `test/features/foods/foods_list_screen_test.dart`

- Renders the **"No foods yet"** empty state when the repository is empty (the shipped first-launch state).
- With a fixture-loaded list (override the bundle in `ProviderScope`), renders all foods with name + kcal.
- Typing into the search field filters the list (case-insensitive, both name and brand).
- Empty-search-result state shows the "No foods match" message (distinct from the empty-repo state).
- Tapping the FAB opens the bottom sheet.
- Tapping "Enter manually" in the sheet pushes `FoodFormScreen` (verify route).
- Tapping the "Scan a label" row is a no-op in Phase 2 (no navigation, no snackbar). Verify it has no `onTap` registered and renders with disabled opacity.

### `test/features/foods/food_detail_screen_test.dart`

- Renders display name, brand, serving subtitle, and `servings_per_container` segment when non-null.
- Renders the `Scanned · 94%` chip for a `scan_label` food.
- Renders the `Manual entry` chip for a `manual` food.
- Renders all common FDA rows in spec order, with `"—"` for null values on common rows.
- Omits uncommon rows entirely when null (Polyunsaturated Fat, Monounsaturated Fat, Sugar Alcohols, Vitamin A, Vitamin C, Calories from Fat).
- Renders an uncommon row when its value is non-null (e.g., setting Vitamin A produces the Vitamin A row).
- Pencil icon push pre-fills `FoodFormScreen.edit(food)` with the same values.

### `test/features/foods/food_form_screen_test.dart`

- Empty Save attempt — every required field shows "Required".
- Non-numeric in a numeric field shows "Must be a number ≥ 0".
- Negative numeric shows the same error.
- Valid Save (create) calls `repo.create` with `source: FoodSource.manual` and pops.
- Valid Save (edit) calls `repo.update` preserving the original `source` and `ocrConfidence`.

Use `ProviderScope.overrides` to inject a fake `FoodsRepository` in widget tests (mirrors the Phase 1 fake-auth-repository pattern).

---

## 5. Verification

After all changes:

- `flutter pub get` — no new transitives.
- `flutter analyze` — zero warnings.
- `flutter test` — all green. New suites:
  - `food_test.dart` (4 cases)
  - `foods_repository_test.dart` (6 cases)
  - `foods_list_screen_test.dart` (6 cases)
  - `food_detail_screen_test.dart` (6 cases)
  - `food_form_screen_test.dart` (5 cases)
- `scripts/dev-web.sh` — manual flow:
  1. Sign in → Empty Dashboard now shows two buttons.
  2. Tap **View foods** → `FoodsListScreen`. First-launch state shows the "No foods yet. Add one to get started." empty state because no foods are seeded.
  3. Tap FAB → sheet up; **Scan a label** row visibly disabled (40% opacity, no ripple, no tap response). Tap **Enter manually** → blank form; fill required fields; **Save** → new food appears in the list, "RECENT" eyebrow visible.
  4. Type a substring matching the new food → list filters; clear → list restores. Type a non-matching string → "No foods match" empty state.
  5. Tap the row → `FoodDetailScreen` with the FDA panel; back → list intact, scroll position preserved.
  6. Tap pencil on detail → `FoodFormScreen` pre-filled; edit Calories; **Save** → list reflects the new value, row order updated by `updatedAt`.
  7. Repeat add-food once with a `scan_label` test fixture (via a debug-only `repo.create` in a hidden hook, or by editing `test/fixtures/foods/*.json` and pointing the bundle override at it temporarily) to manually verify the "Scanned · 94%" chip and source-preserving edit behavior. Phase 3 will produce real `scan_label` foods through the camera flow.
- Light/dark toggle (system) — list, detail panel (white card stays white), form, and bottom sheet all render correctly in both palettes.

---

## 6. Visual regression checks

Compare against the JSX renders served from `design/ui_kits/mobile/index.html`:
- `FoodsList.jsx` — rail spacing, divider color, FAB position + shadow tint.
- `FoodDetail.jsx` — panel border weight (2px outer, 8px inner top, 2px section breaks, 1px row), Fraunces "Nutrition Facts" weight 700, calories big-number alignment.
- Sheet — corner radius 28, scrim alpha, handle pill placement.

Side-by-side screenshots checked into the PR description (not the repo).

---

## 7. Out of scope for Phase 2

- **Camera + OCR (Phase 3).** "Scan a label" sheet row is rendered in a 40%-opacity disabled state until Phase 3 wires the camera.
- **"Used in N meals" chip (Phase 4).** Cannot compute without Meals.
- **Bottom tab bar (Phase 7).** Foods reachable via a button on the throwaway Empty Dashboard.
- **Real persistence (future AWS phase).** All foods reset on app restart.
- **Account deletion / settings (Phase 8).**
- **`logEntry.nutrition_snapshot` (Phase 6).** Snapshots are written by Logs, not Foods.
- **Sort by "most-recently-used" (Phase 6).** Phase 2 sorts by `updatedAt` desc as a stand-in.
- **%DV column on the FDA panel.** Spec does not track DV; defer to Phase 8 if at all.
- **Pagination.** v1 demo foods fit in memory; the spec's pagination note is for the future AWS phase.
- **Delete food from the UI.** `repo.delete` exists for future-phase callers (e.g., Meal builder removing a referenced Food); the list screen does not expose a delete affordance in Phase 2.

---

## 8. Risks

| Risk | Mitigation |
|---|---|
| FDA panel weights/dividers don't match the printed-label vibe in Flutter the way they do in the JSX | Build the panel widget first, screenshot-compare against the JSX render before wiring it into the screen. |
| Long forms feel overwhelming on small phones | Sectioned eyebrows + 2-column grids match the `ReviewForm` pattern from Phase 3 — verifying the same density now de-risks Phase 3. |
| Riverpod `StreamProvider` rebuilds the whole list on every keystroke | `filteredFoodsProvider` derives from `foodSearchQueryProvider` separately so search updates do not re-emit the source list. |
| Adding a Food in tests races the `watch()` broadcast | Use `repo.list()` in test assertions (sync after `await create`) rather than the stream, except for the explicit broadcast test. |

---

## 9. Decisions

The pre-implementation calls have been made. Recording them here so the answers travel with the plan.

| # | Question | Decision |
|---|---|---|
| 1 | Search — substring or fuzzy? | **Substring** (case-insensitive `contains` on name + brand). Matches `FoodsList.jsx`. |
| 2 | "Scan a label" sheet row pre-Phase-3? | **Disabled visual state** — 40% opacity, no `onTap`, no ripple. Phase 3 removes the disabled flag and wires the scanner. |
| 3 | Detail header title — `"Food"` or food's name? | **Food's name** (matches `FoodDetail.jsx`). |
| 4 | FDA panel theming in dark mode? | **White card + ink-900 border in both modes** — deliberate visual quote of a printed label. |
| 5 | Null nutrient rows — `"—"` or omit? | **Split by commonality.** Common modern-FDA-label rows always render with `"—"` for null (Total Fat, Saturated Fat, Trans Fat, Cholesterol, Sodium, Total Carbohydrate, Dietary Fiber, Total Sugars, Added Sugars, Protein, Vitamin D, Calcium, Iron, Potassium). Uncommon rows omit entirely when null (Calories from Fat, Polyunsaturated Fat, Monounsaturated Fat, Sugar Alcohols, Vitamin A, Vitamin C). |
| 6 | Editing a `scan_label` food — preserve or flip to `manual`? | **Preserve** `source` and `ocrConfidence`. |
| 7 | Foods entry point pre-tab-bar? | **"View foods" button on `EmptyDashboardScreen`.** Phase 7 must delete `EmptyDashboardScreen` and rewire `auth_gate.dart` when the tab bar lands — see the call-out under §2 (Files modified). |
| 8 | Seed foods set? | **None.** `assets/mock_data/foods.json` ships as `[]`. The first-launch "No foods yet" empty state is part of Phase 2's deliverable. Manual QA of `scan_label` chips uses test-only fixtures. |
| 9 | `servings_per_container` — surfaced where? | **Detail panel subtitle row** (third dot-separated segment when non-null) and the form. Not on the list row. |
