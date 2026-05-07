# Phase 4 — Meals: Builder & Library

> **Source:** [`PLAN.md`](../PLAN.md) Phase 4
> **Predecessor:** [`plans/phase-3-scanner.md`](./phase-3-scanner.md)
> **Design references:**
> - [`design/uploads/spec.md`](../design/uploads/spec.md) — product spec v1.3
>   - §2.1 The Hierarchy — Foods → Meals → Meal Plans
>   - §2.3 Entity Schemas → `Meal` and `MealComponent`
>   - §3.2 Meals tab — list, builder, live totals, inline scan
>   - §5.1 Meal Totals — `meal_total(f) = Σ (component.serving_multiplier × component.food.f)`; nullable fields contribute 0
> - [`design/ui_kits/mobile/components/MealBuilder.jsx`](../design/ui_kits/mobile/components/MealBuilder.jsx) — `MealsList` and `MealBuilder` reference layouts
> - [`design/ui_kits/mobile/components/primitives.jsx`](../design/ui_kits/mobile/components/primitives.jsx) — `Card` (default + hero), `Chip` (`tone="protein|carbs|fats|plan"`), `Button` (variants `secondary`, `ember`), `Field`, `Header`
> - [`design/ui_kits/mobile/components/FoodsList.jsx`](../design/ui_kits/mobile/components/FoodsList.jsx) — pattern reference for the inline food picker (search field + recent rows)
> - [`design/ui_kits/mobile/components/Scanner.jsx`](../design/ui_kits/mobile/components/Scanner.jsx) — return path for the inline scan-and-add flow (Phase 3)
> - [`design/README.md`](../design/README.md) — shadows (`--shadow-3` for sticky totals bar), 4px grid, motion (220ms sheet ease)
> - Phase 3 already shipped the scanner overlay reachable as a `MaterialPageRoute(fullscreenDialog: true)`; Phase 4 reuses it from the meal builder's "Add a food → Scan a label" path.

**Goal of Phase 4:** A signed-in user opens a new **Meals** entry point from the Empty Dashboard, sees a list of saved meals (cards with name, component count, macro chips, kcal), and can create or edit a meal by adding Foods as components with per-component serving multipliers. The sticky totals bar updates live as components and multipliers change. Save persists the meal + ordered components into the in-memory store; reopening the meal restores the same state.

Phase 4 explicitly does **not** ship: the bottom tab bar (Phase 7 — Meals is reachable in Phase 4 only via a placeholder button on the Empty Dashboard, mirroring how Phase 2 wired Foods), the dashboard or plan-side consumption of meals (Phases 5/6), Meal Plan slots that target a meal (Phase 5), the FAB on the Meals tab in the design that opens the camera (Phase 7 wires the cross-tab FAB; Phase 4 only wires the inline "Add a food → Scan a label" entry from inside the builder), real persistence (future AWS phase), free-text notes on meals (the model carries the column, but there is no UI for it in Phase 4 — surfaced in §10), or any reordering of components beyond a soft drag-handle visual (the spec only says "ordered list," not "user-reorderable" — drag-to-reorder lands as a polish item in §10 outstanding questions).

---

## 0. Prerequisites

- Phase 0, 1, 2, 3 merged; working tree clean.
- `flutter analyze` and `flutter test` green on `main`.
- `scripts/dev-web.sh` produces Sign-in → Empty Dashboard → **View foods** working end-to-end. The Empty Dashboard currently has a single "View foods" button — Phase 4 adds a sibling **View meals** button beside it (still a placeholder pending Phase 7's tab bar).
- At least one Food fixture is reachable from `FoodsRepository` so the inline picker has something to show. Phase 2 left `assets/mock_data/foods.json` as `[]`. Phase 4 does **not** touch that file (the test suites are designed against an empty seed); the dev-web flow uses scanned/manual foods added in-session.

---

## 1. Architecture in one paragraph

A `MealsRepository` mirrors the Phase 2 `FoodsRepository` shape: in-memory, seeded from `assets/mock_data/meals.json` (initially `[]`), broadcasting list updates over a `StreamController`. Two top-level Dart models — `Meal` (id, userId, name, notes, createdAt, updatedAt) and `MealComponent` (id, mealId, foodId, servingMultiplier, position) — match the spec's logical schema. The repo persists components as a denormalized `components` array on each meal row (no second JSON file; the `Meal.fromJson`/`toJson` round-trips its components inline), keeping the in-memory model future-friendly when the AWS phase splits it into two SQL tables. A pure Dart `MealTotals` calculator takes a list of `(MealComponent, Food)` pairs and returns a `Totals` record (`{kcal, protein, carbs, fats, fiber, sodium, ...}`) per spec §5.1 — nullable fields contribute 0. Because totals are *computed* and never stored on the `Meal` row (spec §5 invariant), every screen that displays a total resolves the underlying Food rows on demand via Riverpod's existing `foodsListProvider`. The `MealsListScreen` shows a card per meal with computed kcal + macro chips; tapping opens `MealBuilderScreen.edit(meal)`. The builder owns local edit state (name + ordered components + per-component multiplier), renders the sticky `TotalsBar`, and on **Save** calls `repo.update(meal, components)` (or `repo.create(...)` on the **new meal** path). "Add a food" opens an `AddComponentSheet` that offers two rows — *From your foods* (pushes `FoodPickerScreen` — a fuzzy-search list reusing the Phase 2 `FoodRow` widget) and *Scan a label* (pushes the existing `ScannerScreen` from Phase 3, with a one-shot completion callback that, after the scanner saves the new Food, returns to the builder and appends a new `MealComponent` referencing it).

---

## 2. Files added

### `lib/data/models/meal.dart`

Two model classes in one file (mirrors how Phase 2 keeps `food.dart` self-contained). Components are ordered by `position`; the repo guarantees that ordering on read.

```dart
class Meal {
  const Meal({
    required this.id,
    required this.userId,
    required this.name,
    this.notes,
    required this.components,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final int userId;
  final String name;
  final String? notes;
  final List<MealComponent> components;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory Meal.fromJson(Map<String, dynamic> j) => Meal(
        id: j['id'] as int,
        userId: j['user_id'] as int,
        name: j['name'] as String,
        notes: j['notes'] as String?,
        components: (j['components'] as List<dynamic>)
            .map((e) => MealComponent.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
        createdAt: DateTime.parse(j['created_at'] as String),
        updatedAt: DateTime.parse(j['updated_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'name': name,
        'notes': notes,
        'components': components.map((c) => c.toJson()).toList(),
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  Meal copyWith({...}); // sentinel pattern matching Food.copyWith for nullable notes
}

class MealComponent {
  const MealComponent({
    required this.id,
    required this.mealId,
    required this.foodId,
    required this.servingMultiplier,
    required this.position,
  });

  final int id;
  final int mealId;
  final int foodId;
  final num servingMultiplier;
  final int position;

  factory MealComponent.fromJson(Map<String, dynamic> j) => MealComponent(
        id: j['id'] as int,
        mealId: j['meal_id'] as int,
        foodId: j['food_id'] as int,
        servingMultiplier: j['serving_multiplier'] as num,
        position: j['position'] as int,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'meal_id': mealId,
        'food_id': foodId,
        'serving_multiplier': servingMultiplier,
        'position': position,
      };

  MealComponent copyWith({int? id, int? mealId, int? foodId, num? servingMultiplier, int? position});
}
```

Notes:
- `notes` is carried in the model + JSON shape to match spec §2.3, but the Phase 4 UI does **not** render or edit it — see §10 row 1.
- `servingMultiplier` is `num` so callers can pass either an `int` (rare) or `double` like `0.25`. The UI clamps to `0.25` step; the model itself does not validate.

### `lib/data/meals_repository.dart`

Same skeleton as `FoodsRepository`. Stores `List<Meal>` in memory; broadcasts on changes; loads from `assets/mock_data/meals.json` on first access; sorted by `updatedAt` desc on read.

```dart
class MealsRepository {
  MealsRepository({AssetBundle? bundle, DateTime Function()? clock});

  Future<List<Meal>> list();
  Future<Meal?> getById(int id);
  Future<Meal> create({
    required String name,
    String? notes,
    required List<MealComponentDraft> components,
  });
  Future<Meal> update(Meal meal, {required List<MealComponentDraft> components});
  Future<void> delete(int id);
  Stream<List<Meal>> watch();
}

/// Pre-persistence shape for components — the repo assigns ids + meal_id +
/// position on create/update.
class MealComponentDraft {
  const MealComponentDraft({required this.foodId, required this.servingMultiplier});
  final int foodId;
  final num servingMultiplier;
}

final mealsRepositoryProvider = Provider<MealsRepository>((_) => MealsRepository());
```

ID assignment: `_nextMealId = max(existing) + 1`; component IDs are assigned per-meal as `_nextComponentId = max(existing components in this meal) + 1`. Position is the index in the supplied list. On `update`, the repo replaces all components of the meal — the caller passes the full ordered list every time; this avoids an "edit existing components in place vs delete-and-recreate" branch in the UI. Old component IDs are best-effort preserved by foodId match (so toggling a multiplier doesn't churn IDs that the future log-entry-snapshot phase will care about).

> **Why a single seed file with denormalized components instead of `meals.json` + `meal_components.json`:** The future AWS phase will split these into two tables, but the in-memory repo doesn't need to model the FK shape — it needs to model the screen's reads. Every meal-builder render needs the meal *and* all its components, so the natural in-memory shape is `Meal { components: [...] }`. The `MealComponentDraft` class keeps the create/update API table-shaped so the AWS phase can swap the implementation without changing the public surface.

### `assets/mock_data/meals.json`

```json
[]
```

Same as Phase 2's `foods.json`. Add the file so `MealsRepository._load` doesn't throw; `pubspec.yaml` already includes `assets/mock_data/` so no asset declaration change is needed.

### `lib/features/meals/meals_controller.dart`

Riverpod providers, mirroring `foods_controller.dart`:

```dart
final mealsListProvider = StreamProvider<List<Meal>>((ref) {
  final repo = ref.watch(mealsRepositoryProvider);
  return repo.watch();
});

/// Returns a stream that yields each meal joined with the Food rows for its
/// components (same Foods stream Phase 2 already exposes). This is the
/// dependency the totals calculation needs — kept as a provider so the
/// MealBuilderScreen and MealsListScreen don't each re-implement the join.
final mealsWithFoodsProvider = Provider<AsyncValue<List<MealWithFoods>>>((ref) {
  final mealsAsync = ref.watch(mealsListProvider);
  final foodsAsync = ref.watch(foodsListProvider);
  return mealsAsync.whenData((meals) {
    final foods = foodsAsync.valueOrNull ?? const <Food>[];
    final byId = {for (final f in foods) f.id: f};
    return meals.map((m) {
      final pairs = m.components
          .map((c) => MealComponentWithFood(component: c, food: byId[c.foodId]))
          .toList();
      return MealWithFoods(meal: m, components: pairs);
    }).toList();
  });
});

/// Stable ordering for builder rows — by component.position.
class MealWithFoods {
  const MealWithFoods({required this.meal, required this.components});
  final Meal meal;
  final List<MealComponentWithFood> components;
}

class MealComponentWithFood {
  const MealComponentWithFood({required this.component, required this.food});
  final MealComponent component;
  /// `null` only if the underlying Food was deleted out from under us. UI
  /// renders such rows as a "Missing food" placeholder with the multiplier
  /// preserved so the user can drop them or re-pick.
  final Food? food;
}
```

If `food` is null for a component (the user deleted the underlying Food after the meal was created), the UI shows a muted "Missing food" row with a "Remove" affordance — not a crash. Totals exclude `null`-food components from the sum (spec §5.1 says nullable fields contribute 0; a missing leaf is the same idea taken one level up).

### `lib/features/meals/services/meal_totals.dart`

Pure Dart, no Flutter imports. The single source of truth for spec §5.1.

```dart
class MealTotals {
  const MealTotals({
    required this.kcal,
    required this.proteinG,
    required this.totalCarbsG,
    required this.totalFatG,
    required this.fiberG,
    required this.sodiumMg,
    required this.cholesterolMg,
    required this.saturatedFatG,
    required this.transFatG,
    required this.totalSugarsG,
    required this.addedSugarsG,
    // ...all Food numeric fields, all double, never null.
  });

  static MealTotals zero();

  /// `meal_total(f) = Σ (component.serving_multiplier × component.food.f)`.
  /// Nullable Food fields contribute 0. Missing-food components contribute 0.
  static MealTotals compute(Iterable<MealComponentWithFood> components);
}
```

Returning `double` (not `num?`) for every field matters because the UI
formatters (e.g., the macro chips in the totals bar) want a single rounding rule. The kcal-only convenience getter on the totals is `int kcalRounded` (uses banker's rounding via `round()` then cast — same rule the JSX uses with `Math.round`).

### `lib/features/meals/meals_list_screen.dart`

Match `MealsList` in `MealBuilder.jsx` exactly.

- **Scaffold:** `bg = ns.bg`. Stack with a `CustomScrollView` and a positioned **plus** "new meal" button is **not** the design — the JSX puts the plus icon in the header right slot. Phase 4 follows the JSX (header right = plus icon). The cross-tab ember camera FAB is Phase 7's job.
- **Header (`SliverPersistentHeader`, pinned, 52px, same delegate pattern as `foods_list_screen.dart`):** Left: `dotsThree` icon (22, ns.fg2). Center: "Meals" (InterTight 16, weight 600, ns.fg1, centered). Right: `plus` icon (22, ns.brand) — tappable, pushes `MealBuilderScreen.create()`.
- **Body:**
  - Loading: `CircularProgressIndicator` centered.
  - Error: `Error: $e` text (matches Phase 2).
  - Empty: `MealsEmptyState` (new — see below) — title `"No meals yet."`, subtitle `"Create one to get started."` (matches `PLAN.md` Phase 8 empty-state copy).
  - Data: `SliverPadding(20, 12, 20, 12) → SliverList.builder` of `MealCard`s, 12px gap between cards (`SizedBox(height: 12)`).
- **`MealCard`:**
  - Outer `Material(color: surface)` + `InkWell(onTap: ...)`, `BorderRadius.circular(12)`.
  - Inner `Container`: 16px padding all sides; `BoxDecoration(color: ns.surface, borderRadius: 12, border: Border.all(color: ns.hairline), boxShadow: ns.shadows)` (the `shadows` token is `level2Light/Dark` — matches the JSX `Card` default's `${NS.shadow2}, ${NS.hairline}`).
  - Inside: a `Row` with two columns.
    - **Left column (`Expanded`):**
      - `Text(meal.name)` — InterTight 15, weight 600, ns.fg1.
      - `SizedBox(height: 3)`.
      - `Text("$count foods")` — InterTight 13, weight 400, ns.fg3. `count` = `meal.components.length` including missing-food entries.
      - `SizedBox(height: 10)`.
      - `Wrap(spacing: 6, runSpacing: 6, children: [protein, carbs, fats])` — three `MacroChip`s (see widget below) showing rounded grams from `MealTotals.compute(...)`.
    - **Right column:**
      - `Text(kcalRounded.toString())` — JetBrainsMono 22, weight 500, ns.fg1, tabular figures.
      - `SizedBox(height: 2)`.
      - `Text("KCAL")` — InterTight 10, ns.fg3, letterSpacing 1, weight 400.
- **Tap target:** the entire card pushes `MealBuilderScreen.edit(meal)`.

### `lib/features/meals/meal_builder_screen.dart`

The crown jewel of Phase 4. Match `MealBuilder` in `MealBuilder.jsx`.

```dart
class MealBuilderScreen extends ConsumerStatefulWidget {
  const MealBuilderScreen.create({super.key}) : existing = null;
  const MealBuilderScreen.edit(this.existing, {super.key});
  final Meal? existing;
}
```

- **AppBar:** Same shape as `food_form_screen.dart` — back arrow left (ns.fg1), centered title `"New meal"` or `"Edit meal"`, right `TextButton("Save")` in `ns.brand` weight 600. Bottom border via `shape: Border(bottom: BorderSide(color: ns.border))`.
- **Body (`SafeArea(top: false)` + `Stack`):**
  - Foreground scrollable: `SingleChildScrollView` with bottom padding equal to the totals bar's height + safe-area inset (≈ 130px) so content doesn't hide behind the sticky bar.
    - **Meal name field:** Padding 20/14/20/8. `NSField(label: 'Meal name', controller: _nameController, placeholder: 'e.g., Post-workout shake')`. Validates non-empty on Save.
    - **Components section eyebrow:** Padding 20/12/20/8. `"COMPONENTS"` (InterTight 11, weight 600, ns.fg3, letter-spacing 2, uppercase).
    - **Component rows:** Each row in 20/0/20/0 horizontal padding, `Padding(vertical: 12)` body, `Border(bottom: BorderSide(color: ns.border))` divider on all but the last. Per row:
      - `Expanded(child: Column(crossAxisAlignment: start, children: [name, subtitle]))`:
        - Name (`food.name`) — InterTight 14.5, weight 600, ns.fg1. Missing-food row uses `"Missing food"` in `ns.fg3` italic.
        - Subtitle = `${foodServingDisplay(food)} · ${perServingKcal} kcal` — InterTight 12.5, weight 400, ns.fg3. `perServingKcal` = `food.calories` rounded.
      - `_MultiplierStepper(value: c.multiplier, onChanged: ...)`:
        - 28×28 minus button (paper100 bg, full circle, 14px `minus` icon ns.fg1).
        - Centered multiplier display: 40px min-width, JetBrainsMono 14, weight 600, `×${formattedMultiplier(c.multiplier)}` (formatter strips trailing zero: 1.0 → "1", 0.25 → "0.25", 1.5 → "1.5").
        - 28×28 plus button (same).
        - Step = 0.25, min = 0.25, max = 20 (a sanity ceiling — beyond that, the user is using the wrong tool). Both buttons disable visually (40% opacity) when at the boundary.
      - `Padding(left: 4)` `IconButton(_dotsThree)` overflow with a `PopupMenuButton` whose only option in Phase 4 is `"Remove"` — confirmed inline (no dialog) by the menu item itself; tapping removes the row from the local list. Future polish (drag-to-reorder, edit serving in detail) attaches here later.
    - **"Add a food" row:** Padded 20/14/20/14. Outlined secondary `Button` (matches the JSX `<Button variant="secondary" icon="plus" size="sm">Add a food</Button>`):
      - 36px height, 14px horizontal padding, full pill (BorderRadius.circular(999)).
      - `ns.surface` bg, `ns.fg1` text, `Border.all(color: ns.borderStrong)`.
      - Left `plus` icon (16px, ns.fg1) + label `"Add a food"` (InterTight 13, weight 600).
      - `onTap`: opens `AddComponentSheet`.
  - **Sticky `TotalsBar` (Positioned bottom 0):** see widget below.
- **State management (local — `_MealBuilderScreenState`):**
  - `late TextEditingController _nameController`.
  - `late List<_DraftComponent> _components` — local ordered list. Each `_DraftComponent` carries `foodId`, `multiplier` (mutable), and an optional `existingId` for components that came from `widget.existing`. The screen does **not** subscribe to `mealsListProvider` for its own state — it owns the working copy. It does subscribe to `foodsListProvider` for the food row lookup.
  - `_validate()`: name not empty AND `_components.isNotEmpty`. Empty-meal Save shows an inline `SnackBar("Add at least one food before saving")` instead of corrupting state.
  - `_save()`: build `MealComponentDraft`s in current order; call `repo.create(...)` or `repo.update(...)`; pop on success.
  - **Unsaved-changes guard:** Implement `WillPopScope` (or `PopScope` in Flutter 3.16+ — repo is on 3.24.5, use `PopScope`). If `_isDirty()` returns true (name or components diverge from `widget.existing`), show a native `AlertDialog`: title `"Discard changes?"`, body `"Your edits to this meal will be lost."`, two actions: `"Keep editing"` (default) and `"Discard"` (destructive, ns.err). Match the spec's general motion language — no custom transition beyond the system default.
- **Live totals:** `MealTotals.compute(_components.map((d) => MealComponentWithFood(component: d.toComponent(), food: foodsByIdSnapshot[d.foodId])))`. Recomputed on every `setState` (cheap — at most a few dozen components, all-pure addition).

### `lib/features/meals/widgets/totals_bar.dart`

```dart
class TotalsBar extends StatelessWidget {
  const TotalsBar({super.key, required this.totals});
  final MealTotals totals;
}
```

- `Container` aligned bottom, full-width, `Padding(EdgeInsets.fromLTRB(20, 14, 20, 26))` (the bottom 26px includes safe-area for non-notched devices; `MediaQuery.viewPadding.bottom` is added on top for notched screens).
- Decoration: `BoxDecoration(color: ns.surface, border: Border(top: BorderSide(color: ns.fg1, width: 2)), boxShadow: [/* shadow-3 from NSShadows */])`.
  - **Important:** the JSX uses `boxShadow: NS.shadow3` — that's a slightly heavier elevation than the default card. Phase 4 needs to add `level3Light` / `level3Dark` to `NSShadows` if they aren't already there. (Phase 0 added `level2`. Inspect `lib/theme/ns_shadows.dart`; if missing, add `level3*` mirroring `--shadow-3` in `colors_and_type.css`.)
- Children:
  - **Top row:** `Row(mainAxisAlignment: spaceBetween, crossAxisAlignment: baseline, textBaseline: alphabetic)`:
    - `"TOTAL"` eyebrow — InterTight 11, weight 600, letter-spacing 2, uppercase, ns.fg3.
    - `Row(mainAxisSize: min, children: [kcal mono 28, " " 6px gap, "KCAL" InterTight 12 letter-spacing 1 ns.fg3])`. kcal uses tabular figures + `MealTotals.kcalRounded`.
  - `SizedBox(height: 10)`.
  - **Macro chip row:** `Wrap(spacing: 8, runSpacing: 8, children: [MacroChip(protein), MacroChip(carbs), MacroChip(fats)])`. Values: `"Protein ${totals.proteinG.round()} g"`, `"Carbs ${totals.totalCarbsG.round()} g"`, `"Fats ${totals.totalFatG.round()} g"`.

### `lib/features/meals/widgets/macro_chip.dart`

The JSX `Chip` with `tone="protein|carbs|fats"`. Reusable across `MealCard`, `TotalsBar`, and (later) the dashboard. Single widget so all three callers stay in lockstep.

```dart
enum MacroTone { protein, carbs, fats, fiber, plan, scan }

class MacroChip extends StatelessWidget {
  const MacroChip({super.key, required this.tone, required this.label});
  final MacroTone tone;
  final String label;
}
```

- 4×10 padding, full pill (`BorderRadius.circular(999)`), InterTight 11.5 weight 600 letter-spacing 0.02.
- Background + foreground from `NSTokens` (`chipProteinBg/Fg`, `chipCarbsBg/Fg`, `chipFatsBg/Fg`, `chipFiberBg/Fg`). For `plan` and `scan` tones — used by Phases 5–7 — use `brandSoft/brandHover` and `accentSoft/accentHover` respectively.
- The Phase 3 `_ScanChip` in `food_form_screen.dart` and `_ScanChip` / `_ManualChip` in `food_detail_screen.dart` are **not** refactored to use `MacroChip` in this PR — they have an icon affordance the generic chip doesn't model. Keeping them separate avoids over-coupling to one widget. (Polish: roll them into `MacroChip` with an optional leading icon in Phase 8.)

### `lib/features/meals/widgets/meals_empty_state.dart`

Same shape as `FoodsEmptyState` but in the `meals/` feature (Phase 4 doesn't promote `FoodsEmptyState` into a shared widget — that abstraction can wait until Plans needs the same widget in Phase 5).

### `lib/features/meals/widgets/add_component_sheet.dart`

Bottom sheet shown when "Add a food" is tapped in the builder. Same scaffolding as `add_food_sheet.dart` (handle pill, title, two `_SheetRow`s).

- Title: `"Add to this meal"` (Fraunces 22).
- Two rows:
  - `"From your foods"` (moss-100 icon bg, `magnifyingGlass` icon, ns.brand). On tap: pop sheet, push `FoodPickerScreen`.
  - `"Scan a label"` (ember-100 icon bg, `camera` icon, ns.accentHover). On tap: pop sheet, push `ScannerScreen` (Phase 3 widget) wrapped in a custom result-returning `MaterialPageRoute<int?>` — see "Inline-scan plumbing" below.

### `lib/features/meals/food_picker_screen.dart`

Full-screen route returning `int?` (the selected `food.id`). Reuses Phase 2 widgets but is **its own screen** — not a variant of `FoodsListScreen`, because the picker doesn't show the FAB, doesn't show "scanned" badges as primary affordances, and has a "Cancel" close instead of a back arrow.

- **AppBar:** `x` icon left → `Navigator.pop(context, null)`. Title `"Pick a food"`. No actions on the right.
- **Search bar:** `NSField` with `magnifyingGlass` icon, placeholder `"Search by name or brand"`, `onChanged` updates a local `String` query.
- **List:** Reuses `FoodRow` from Phase 2 — same look. Tapping a row pops with `food.id`.
- **Filter logic:** Same fuzzy filter as `filteredFoodsProvider` — case-insensitive contains on name + brand. Don't subscribe to the global `foodSearchQueryProvider` (that's the Foods-tab search; cross-talking would be confusing) — the picker keeps its own local state.
- **Empty:** Reuses `FoodsEmptyState` with `"No foods match \"$query\"."` when querying, or `"No foods yet."` + `"Add one from the Foods tab."` when the library is empty. The "Add one from the Foods tab" copy nudges the user toward the inline scan path on the sheet they just dismissed; that path is also accessible via a secondary button at the bottom of the empty state — `"Scan a label"` button (secondary `Button`) that pops with a sentinel and opens the scanner instead. (See §10 row 3.)

### Inline-scan plumbing

The scanner currently saves the new Food via `repo.create` and pops to wherever it was launched from (Phase 3 leaves the user on the Foods list). For Phase 4's "scan and add to meal" path, the meal builder needs to know the new Food's id. Two clean ways to do this:

- **Option A (chosen):** Add a `void Function(Food created)?` `onFoodCreated` parameter to `ScannerScreen`/`FoodFormScreen.scan(...)`. When non-null, after `repo.create`, call the callback *and* pop instead of just popping. The meal builder passes a callback that appends a new `_DraftComponent(foodId: created.id, multiplier: 1.0)` and shows a `SnackBar("Added \"${created.name}\"")`.
- Option B: have the scanner pop with a `Food?` result and the meal builder awaits the route's future. Equally valid; the callback is friendlier when the scanner internally does `Navigator.pushReplacement` to land on the review form before the final save.

Phase 4 ships Option A. The default path (no callback) preserves Phase 3 behavior; passing a callback opts into the meal-builder flow. This means a small touch in `food_form_screen.dart` (forwarding the callback through `FoodFormScreen.scan`) and `scanner_screen.dart` (forwarding through to the review form push). Both are additions, not behavior changes.

### `lib/features/dashboard/empty_dashboard.dart` — modified

Add a sibling `View meals` `FilledButton` next to the existing `View foods` button, styled identically. On tap → push `MealsListScreen`. This is a placeholder navigation entry until Phase 7's tab bar lands. The Sign-out button stays where it is.

---

## 3. Files modified

### `lib/main.dart`

No change. (`mealsRepositoryProvider` is constructed by Riverpod the first time it's read.)

### `lib/features/foods/food_form_screen.dart`

Add an optional `void Function(Food created)? onFoodCreated` parameter to `FoodFormScreen.scan(...)` (only — not the `.create()` or `.edit()` constructors). When the callback is non-null and `_save()` succeeds, invoke it with the created `Food` *before* the existing `Navigator.pop`. Defaults preserve Phase 3 behavior.

### `lib/features/scanner/scanner_screen.dart`

Pipe an optional `onFoodCreated` callback through to the `FoodFormScreen.scan(...)` push site (the screen already does `Navigator.pushReplacement` to the review form on `Captured`). Default behavior unchanged.

### `lib/features/foods/foods_list_screen.dart`

No change. (The Foods sheet's Scan path stays as-is — it doesn't pass `onFoodCreated`.)

### `lib/theme/ns_shadows.dart`

Audit: the JSX totals bar uses `shadow3`. If `NSShadows.level3Light/Dark` aren't yet defined, add them (translate `--shadow-3` from `design/colors_and_type.css`: `0 6px 18px rgba(28, 42, 34, 0.10), 0 2px 6px rgba(28, 42, 34, 0.06)` for light; the dark variant uses the warmed ink palette). Expose them on `NSTokens` via a new `shadows3: List<BoxShadow>` field — additive; no existing call site changes. (If they're already present, this step is a no-op.)

### `pubspec.yaml`

No new dependencies. `assets/mock_data/` is already declared so the new `meals.json` is picked up automatically.

---

## 4. Files deleted

None.

---

## 5. Tests

Same testing posture as Phase 2/3: pure-Dart for logic, widget tests under `ProviderScope.overrides` for screens.

### `test/data/meals_repository_test.dart`

Mirror `foods_repository_test.dart` (which Phase 2 established).

- `list returns empty when seed is empty`.
- `create assigns id, position, timestamps`.
- `create returns components ordered by supplied list`.
- `update replaces components and bumps updated_at`.
- `update preserves a component id when its foodId stays the same` (best-effort id stability — important for the future log-snapshot phase).
- `update reassigns positions to match supplied order`.
- `delete removes the meal`.
- `watch broadcasts after create/update/delete`.
- `getById returns null for missing id`.

Use a `MapBundle` test helper analogous to `_helpers.dart` from Phase 2 — extracted into a sibling `test/data/_helpers.dart` so the meal-repo and meal-screen tests share it.

### `test/features/meals/services/meal_totals_test.dart`

- `zero is all-zero`.
- `compute sums kcal across components` — two components, multipliers `1.0` and `2.0`, kcal `100` each → `300`.
- `compute applies multiplier to all numeric fields` — protein, carbs, fat, sodium, etc.
- `compute treats null Food fields as 0` — a Food with `fiber_g: null` doesn't add fiber.
- `compute treats missing-food components as 0` — a component whose `food` is null contributes nothing.
- `compute fractional multiplier rounds correctly downstream` — `0.25 × 100 kcal = 25`, displayed as `25` not `25.0`.
- `compute is associative` — same totals regardless of input order.

### `test/features/meals/meals_controller_test.dart`

- `mealsWithFoodsProvider joins foods by id` — meals with components for foods 1 and 2; `MealComponentWithFood.food` is non-null for both.
- `mealsWithFoodsProvider tolerates missing food` — meal references foodId 99; resulting `food` is null.

### `test/features/meals/meals_list_screen_test.dart`

ProviderScope override pattern from `foods_list_screen_test.dart`.

- `renders empty state when no meals exist`.
- `renders one meal card with kcal, count, and macro chips`.
- `tapping plus icon pushes MealBuilderScreen.create()` (verify route).
- `tapping a card pushes MealBuilderScreen.edit(meal)` (verify the meal id propagates).
- `card kcal updates when underlying food kcal changes` — change `foodsRepositoryProvider`'s value, pump, assert the rendered kcal text updates (this is the live-totals invariant — historical snapshots are Phase 6's concern, not Phase 4's).

### `test/features/meals/meal_builder_screen_test.dart`

- `create mode: title is "New meal" and Save is disabled until name+component present` — assert SnackBar is shown when Save is tapped with empty components, and `mealsRepository.create` was not called.
- `edit mode: pre-fills name and component rows in position order`.
- `multiplier stepper increments by 0.25 and respects min 0.25` — minus disabled at 0.25.
- `removing a component via overflow updates totals immediately`.
- `adding a food via the picker appends a component with multiplier 1.0`.
- `Save in create mode calls repo.create and pops`.
- `Save in edit mode calls repo.update with the same meal id and reordered components`.
- `discard guard: tapping back with dirty state shows the AlertDialog` — assert "Keep editing" cancels the pop, "Discard" pops without saving.
- `missing-food row renders the placeholder and the Remove affordance`.
- `the totals bar reflects live multiplier changes`.

### `test/features/meals/food_picker_screen_test.dart`

- `tapping a row pops with the food id`.
- `search filters by name and brand`.
- `cancel pops with null`.
- `empty state offers Scan a label which pops with a sentinel and triggers the scanner` — verify the navigation result is the agreed sentinel (e.g., `-1` or a small enum) and that the meal builder responds by opening the scanner instead of appending a component.

### `test/features/meals/widgets/totals_bar_test.dart`

- `renders TOTAL eyebrow, kcal mono number, and three macro chips`.
- `kcal display rounds via Math.round semantics` — 199.5 → 200.
- `chip values are integer grams`.

### `test/features/meals/widgets/add_component_sheet_test.dart`

- `renders two rows: From your foods, Scan a label`.
- `tapping From your foods pops sheet and pushes FoodPickerScreen`.
- `tapping Scan a label pops sheet and pushes ScannerScreen with onFoodCreated set`.

### `test/features/scanner/review_form_screen_test.dart` — modified

Add one case:
- `Save invokes onFoodCreated with the created Food when the callback is set, then pops`. Existing assertions stay green; only an additive constructor parameter is exercised.

### `test/features/dashboard/empty_dashboard_test.dart` — modified (or created if missing)

- `renders both View foods and View meals buttons`.
- `View meals pushes MealsListScreen`.

---

## 6. Verification

After all changes:

- `flutter pub get` — no new transitives.
- `flutter analyze` — zero warnings.
- `flutter test` — all green. New / changed suites:
  - `meals_repository_test.dart` (9 cases)
  - `meal_totals_test.dart` (7 cases)
  - `meals_controller_test.dart` (2 cases)
  - `meals_list_screen_test.dart` (5 cases)
  - `meal_builder_screen_test.dart` (10 cases)
  - `food_picker_screen_test.dart` (4 cases)
  - `totals_bar_test.dart` (3 cases)
  - `add_component_sheet_test.dart` (3 cases)
  - `review_form_screen_test.dart` updated (+1 case)
  - `empty_dashboard_test.dart` (2 cases)
- `scripts/dev-web.sh` — manual flow on web (camera path is mobile-only, but the meals path runs everywhere):
  1. Sign in → Empty Dashboard → tap **View foods** → enter at least two foods manually (give them realistic kcal + macros so totals look real).
  2. Back to Empty Dashboard → tap **View meals** → "No meals yet." empty state visible.
  3. Tap the `+` in the header → `New meal` builder opens. Enter a name (`"Lunch"`), tap **Add a food** → sheet up → tap **From your foods** → picker opens with the two foods → tap one → returns to builder with that food added at multiplier ×1.
  4. Stepper: minus disables at 0.25; plus increments to 0.25/0.50/0.75/1.0/...; totals bar updates live.
  5. Tap **Add a food** again → tap **Scan a label** → on web the scanner shows the "Scanning is only available on iOS or Android" stub (Phase 3 behavior); the manual-fallback button works and lands the user back on the meal builder with the new food appended (verify the `onFoodCreated` callback round-trip).
  6. Tap **Save** → returns to the meals list with the meal showing the right kcal + macro chips + component count.
  7. Tap the meal → builder reopens in edit mode → title is "Edit meal", name and components pre-filled, totals match the card.
  8. Modify the multiplier on one row → leave the screen via back arrow → discard guard appears → "Keep editing" closes it → tap back again → "Discard" returns to the list with the original totals intact.
  9. Edit again, adjust multiplier, **Save** → list card updates (sorted to top by `updated_at`).
  10. Open the food the meal references via the **View foods** path → edit its kcal value → save → return to **View meals** → the meal card's kcal reflects the new food value (live totals invariant). This is the spec §5 motivating bug-fix and is worth verifying by hand at least once.
- **iOS / Android device QA** (recommended, not required for merge — Phase 4 has no platform-specific code beyond reusing Phase 3's camera path):
  1. Repeat the flow above on a real device, including the scan-and-add path. Verify the scanner returns the new Food into the meal builder cleanly and the SnackBar appears.
  2. Check that the totals bar respects the safe-area inset on a notched device (no clipping below the home indicator).
  3. Verify the discard dialog's destructive `"Discard"` action color matches `ns.err`.
- Light/dark toggle (system) — totals bar `shadow-3` reads correctly in both modes; macro chips stay legible against `ns.bg`; the `ink900` 2px top border on the totals bar adapts via `ns.fg1`.

---

## 7. Visual regression checks

Compare against `MealBuilder.jsx` rendered in `design/ui_kits/mobile/index.html` (390×844 mock window).

- **Meals list:**
  - 12px gap between cards. Card padding 16, radius 12, hairline border + level-2 shadow.
  - Name: InterTight 15/600 ink-900. "N foods": InterTight 13/400 ink-500. 10px gap between subtitle and chips.
  - Three chips, 6px gap, wrap to a second row only if the card is unusually narrow.
  - Right column: JetBrainsMono 22/500 kcal, "KCAL" 10/letter-spacing 1 ink-500, right-aligned baseline.
- **Builder:**
  - Eyebrows ("COMPONENTS") at 11/600 letter-spacing 2 ns.fg3.
  - Component rows: 12px vertical padding, 1px ns.border divider between, last row no divider.
  - Stepper: 28×28 paper-100 circles, 4px gap between buttons, 40px-wide center display.
  - Multiplier formatter: integer multiplier shown without decimal (`×1`, not `×1.0`); fractional shown with two decimals at most (`×0.25`, `×1.5`).
- **Totals bar:**
  - 2px ns.fg1 top border. Padding 14/20/26/20. Surface bg + shadow-3.
  - "TOTAL" 11/600/ls2/uppercase ns.fg3 left.
  - Kcal mono 28/500 ns.fg1 + " KCAL" InterTight 12 ns.fg3 ls1 right (baseline-aligned).
  - 10px gap to the chip row. Chips: 4×10 padding, 11.5/600/ls0.02, tone-correct bg/fg from `chipProteinBg/Fg`, etc.
- **Add-component sheet:**
  - Same handle pill, title (Fraunces 22), and `_SheetRow` shape as `add_food_sheet.dart`.
- **Food picker:**
  - Same `FoodRow` look as the Foods list — including the "scanned" badge in ember-700. The picker doesn't add a caret on rows where the row already pops on tap (the existing `FoodRow` shows a `caretRight`; that's fine — same affordance, different result).

Side-by-side screenshots in the PR description (not the repo).

---

## 8. Out of scope for Phase 4

- **Bottom tab bar (Phase 7).** Meals reachable via the placeholder Empty-Dashboard "View meals" button, mirroring how Phase 2/3 wired Foods.
- **Cross-tab ember camera FAB on the Meals tab (Phase 7).** Phase 4's only camera entry from inside Meals is the inline "Scan a label" row on the `AddComponentSheet`.
- **Dashboard / log entries that consume meals (Phase 6).** The model field that lets a `LogEntry.target_type = meal` is spec §2.3, but it doesn't exist as data until Phase 6.
- **Meal Plan slots that target a meal (Phase 5).** The `MealPlanSlot` schema with `target_type = meal` is Phase 5.
- **Real persistence (future AWS phase).** Created/edited meals reset on app restart, same as foods.
- **Account deletion / settings (Phase 8).**
- **Drag-to-reorder components.** The spec only requires "ordered list"; the order is editable by remove + re-add. Drag-to-reorder is a polish item and can land cleanly in Phase 8 (or here as a follow-up PR if there's demand). The data model already carries `position`, so adding a drag handle is purely a UI change.
- **Meal notes UI.** The model carries `notes` to match the spec, but no input/display is added in Phase 4. Surfaced in §10 row 1.
- **Meal duplication ("Copy this meal").** Useful but not in the spec; defer.
- **"Used in N meals" counter on the Food detail screen.** Spec §3.2 mentions this for the Foods tab. Phase 4 *could* land this trivially (one provider derived from `mealsListProvider`), but it's a Foods-screen concern that the design groups with Phase 2's detail; landing it here would mean re-touching the Foods detail screen for non-Phase-4 reasons. Surfaced in §10 row 5.
- **Multi-select component picking.** The picker pops on first tap; bulk-add is not in the JSX or spec.
- **Direct numeric multiplier entry.** The spec says "stepper *and* direct numeric entry" (PLAN §4.3 quotes "stepper and direct numeric entry"). The JSX only shows the stepper. Phase 4 ships the stepper; direct entry is surfaced in §10 row 4.

---

## 9. Risks

| Risk | Mitigation |
|---|---|
| Computed totals + stale Food rows: a user opens the Meals tab while `foodsListProvider` is still loading → totals momentarily show 0. | `MealCard` shows a small subtle skeleton (or just suppresses the chips and shows `"…"` for kcal) while `foodsListProvider.isLoading`. The list screen subscribes to both and only renders cards when `foodsListProvider` has data. |
| Component row references a deleted Food. | Repo doesn't cascade-delete (Phase 4 doesn't touch food deletion logic). UI shows a "Missing food" placeholder with a Remove affordance; totals exclude it. Tests cover this case. |
| Save during scan-and-add: user scans a Food, the scanner saves it, the callback fires, but the user backgrounds the app before the SnackBar shows → does the meal builder still receive the new component? | Yes — `_DraftComponent` is appended in the callback synchronously before the route completes. SnackBar is best-effort ("did you see it" is not the contract; "did the component get added" is). |
| `update` reassigning component IDs breaks the future log-entry-snapshot phase. | `update` preserves IDs by foodId match (best-effort). Phase 6 reads from `nutrition_snapshot` JSONB, not from live component IDs, so the contract is forward-safe even if a future edit reshuffles things. |
| Double-tap on the plus stepper triggers two increments because Flutter doesn't debounce InkWell taps by default. | The stepper buttons are pure `setState`-style increments; double-tap = +0.50 = correct user intent. No mitigation needed. |
| Sticky totals bar overlaps the last component row when the keyboard is open. | The `MealBuilderScreen` body uses `SingleChildScrollView` with bottom padding equal to the totals bar height. When the keyboard shows, `MediaQuery.viewInsets.bottom` is nonzero — wrap the totals bar in `AnimatedPadding(EdgeInsets.only(bottom: viewInsets.bottom))` so it floats above the keyboard. Verify in §6 manual QA. |
| Discard guard fires on a no-op back tap (e.g., user just opened the screen and taps back). | `_isDirty()` compares against `widget.existing`; in `create` mode, `_isDirty = name.isNotEmpty || _components.isNotEmpty`. Opening fresh and immediately tapping back triggers no dialog. |
| `MealTotals` accumulates floating-point drift for very large meals. | All Food fields are `num`; we sum into `double`. Drift after 100 components is on the order of 1e-12, invisible after `.round()`. Tests cover associativity. |
| The "Add a food" picker shows the user's full Foods library every time, including stale fixtures. | Picker is sorted by `updatedAt` desc (same as Foods list). Recent first ≈ what they just scanned. Adequate for v1. |
| Reusing `FoodFormScreen.scan(onFoodCreated: ...)` introduces an action-at-a-distance bug where a future caller forgets to pass the callback and silently drops the new Food. | Callback is opt-in with a default of `null` that preserves Phase 3's pop-only behavior. Existing call sites need no change. |

---

## 10. Outstanding questions

These need answers before implementation begins. Most have a recommended answer (in *italics*) the implementer can run with if no further input arrives, but flagging them here so the choice is explicit.

| # | Question | Recommendation |
|---|---|---|
| 1 | **Notes UI in Phase 4.** Spec §2.3 lists `Meal.notes`. The JSX builder has no notes field. Do we ship UI for notes now, defer to Phase 8 polish, or carry the column dark? | *Carry the column in the model (so `meals.json` doesn't get a destructive migration later) but don't render or edit it in Phase 4. The spec mentions notes once; the design proto has no surface for them. Defer the UI to Phase 8 alongside other polish.* |
| 2 | **Empty meal handling.** Should Save be disabled when `_components.isEmpty`, or allowed (creating a 0-kcal "stub" meal)? | *Disabled. An empty meal serves no purpose in v1 — the dashboard would render a 0-kcal slot the user has to delete. SnackBar tells the user why Save didn't fire. (The disabled state of the Save button itself is hard to convey in the JSX header pattern; for Phase 4 it stays visually enabled and the SnackBar is the feedback.)* |
| 3 | **Picker empty-state "Scan a label" button.** Adding a secondary scan-from-empty button on the picker screen creates a second entry into the scanner that competes with the sheet's row. Worth it? | *Yes, ship it. The scenario is "user has zero foods, opens meal builder, taps Add a food → From your foods, gets a useless empty list." Bouncing them back to the sheet to choose Scan instead is the right UX but takes two extra taps. The empty-state button shortcuts that and otherwise stays out of sight.* |
| 4 | **Direct numeric multiplier entry.** PLAN §4.3 says "stepper *and* direct numeric entry." The JSX only ships the stepper. Do we add a long-press-to-edit affordance? | *Stepper only in Phase 4. The `0.25` step covers >95% of real serving math. Direct entry can land in Phase 8 polish as a tap-on-the-multiplier-display modal field. Document the deviation here so the PR doesn't surprise the design reviewer.* |
| 5 | **"Used in N meals" counter on Food detail.** Spec §3.2 mentions it. Should Phase 4 wire it? | *No — it's a Foods-screen change driven by Meals data. Doing it here means re-touching `food_detail_screen.dart` for non-builder reasons. Land it in Phase 8 polish or as a small follow-up PR. The provider it'd consume (`mealsListProvider.select((meals) => meals.where((m) => m.components.any((c) => c.foodId == foodId)).length)`) is trivial; the work is just re-rendering the chip area + a screenshot diff.* |
| 6 | **Component sort: position vs creation order.** When repo `update` is called with a re-shuffled list, do we honor the supplied order strictly, or reassign positions by `food.name` for predictability? | *Honor supplied order strictly. Phase 4 doesn't ship drag-reorder, so the supplied order is just `[in-the-order-the-user-added]`. Mechanical reordering on save would feel like an action-at-a-distance bug to a future user who *does* drag rows.* |
| 7 | **Picker — show meals tab too?** A user might want a meal as a component (nested meals). Spec doesn't say. | *No. Spec hierarchy is Food → Meal → Plan; meals don't compose. Adding nested meals would compound the totals computation (cycle detection!) and change the snapshot semantics in Phase 6. Out of scope for v1.* |
| 8 | **Repo `update` semantics — partial vs full replace.** Should `update` accept a partial component list (patch) or always require the full ordered list? | *Full ordered list, every time. Patch semantics trade complexity in the repo for complexity in the UI; the UI naturally produces a full list each save. Keeps the future SQL implementation a single transactional `DELETE + INSERT` — clean.* |
| 9 | **Default new-meal name.** The JSX shows an empty name field; should we pre-fill `"New meal"` or `"Untitled"`? | *Empty. Pre-filled placeholder text is confusing (users sometimes save it as-is). The placeholder hint `"e.g., Post-workout shake"` does the priming work.* |
| 10 | **Discard guard on the picker.** Picker has no editable state of its own — should it skip the guard entirely? | *Yes. Picker pops cleanly with `null` on back / X. No guard.* |
| 11 | **`onFoodCreated` callback timing — before or after the scanner's pop?** The callback could fire on the review form's `_save` (before pop) or after the scanner overlay finishes its `pushReplacement → pop` chain. | *Before pop. The meal builder cares about the new Food id; firing the callback synchronously inside `_save` (before `Navigator.pop`) keeps the contract simple — when the meal builder regains focus, the component is already appended.* |
| 12 | **Macro chip color tokens.** `NSTokens` already exposes `chipProteinBg/Fg`, `chipCarbsBg/Fg`, `chipFatsBg/Fg`. Should the JSX hex literals (`#F4DCD4`, `#7A2F1E`, etc.) be re-derived to confirm parity, or is a visual diff in §7 enough? | *Visual diff in §7 is enough. `NSColors` already pinned the chip palette in Phase 0; the JSX hexes are the source-of-truth and Phase 0 translated them. Re-checking adds churn without value.* |

---

## 11. Decisions already made

These are settled — recording for the implementer to avoid re-litigation.

| # | Question | Decision |
|---|---|---|
| 1 | Where does Phase 4 mount the Meals entry point? | **Sibling button on Empty Dashboard** ("View meals"), exactly mirroring how Phase 2 wired "View foods". Tab bar lands in Phase 7. |
| 2 | Does Phase 4 ship the cross-tab camera FAB on the Meals tab? | **No.** That's Phase 7's job. The only camera entry from inside Meals in Phase 4 is the `AddComponentSheet`'s "Scan a label" row. |
| 3 | Are meal totals stored or computed? | **Computed on every render.** Spec §5 invariant. Stored totals would silently rot when the underlying Foods change. |
| 4 | Where does `MealTotals` live? | **`lib/features/meals/services/meal_totals.dart`** — pure Dart, no Flutter / no plugin imports, mirroring `LabelParser`'s positioning under `services/`. Unit-testable in isolation. |
| 5 | Are meals seeded with sample data? | **No.** `meals.json` ships as `[]`. Phase 0/2 set the convention; the dev-web flow exercises the create path. |
| 6 | Is `notes` rendered in the UI? | **No** in Phase 4 (model carries the field; UI adds it later — see §10 row 1). |
| 7 | Does the picker show meals as well as foods? | **No** (no nested meals in v1 — see §10 row 7). |
| 8 | What happens to component IDs on `update`? | **Best-effort preserved by foodId match;** new components get fresh IDs. |
| 9 | What does the stepper step by? | **`0.25`, min `0.25`, max `20`.** |
| 10 | Direct numeric multiplier entry? | **Not in Phase 4.** Stepper-only. (See §10 row 4.) |
| 11 | Drag-to-reorder components? | **Not in Phase 4.** Position is preserved by add/remove order. (See §8.) |
| 12 | How does the inline scan path return the new Food id to the builder? | **Optional `onFoodCreated` callback** plumbed through `FoodFormScreen.scan(...)` and `ScannerScreen`. (Option A in §2 — Inline-scan plumbing.) |
