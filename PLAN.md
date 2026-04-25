# NutriStack — Technical Implementation Plan

> **Source of truth:** `design/uploads/NutriStack_Design_Spec.docx` (v1.3, April 2026)
> **Visual reference:** `design/ui_kits/mobile/` — React prototype defining exact layout, spacing, typography, colors, and component structure.
> **Design tokens:** `design/colors_and_type.css` and `design/ui_kits/mobile/components/primitives.jsx` (NS light/dark palettes)

---

## Phase 0 — Project Bootstrap & Infrastructure

**Goal:** Runnable Flutter project with CI, Supabase connection, and the design system translated into Dart.

### 0.1 Flutter project initialization
- Create Flutter project targeting iOS + Android.
- Set minimum SDK versions (iOS 15+, Android API 26+).
- Configure `pubspec.yaml` with initial dependencies:
  - `supabase_flutter` — auth + Postgres client
  - `google_sign_in` — Google OAuth
  - `camera` — live camera preview
  - `google_mlkit_text_recognition` — on-device OCR
  - `flutter_riverpod` or `provider` — state management
  - `go_router` — declarative routing

### 0.2 Design system in Dart
Translate the design tokens from `colors_and_type.css` and `primitives.jsx` into a Dart theme module:
- **Colors:** Paper (50/100/200/300), Ink (900/700/500/300), Moss (900–50), Ember (700–100), macro palette (protein terracotta, carbs wheat, fats sage, fiber plum), semantic (ok/warn/err). Exact hex values from `NS_LIGHT` / `NS_DARK` in `primitives.jsx`.
- **Typography:** Three font families — Fraunces (display/serif), Inter Tight (UI/sans), JetBrains Mono (metrics/mono). Type scale matching the CSS: display 40px, h1 30px, h2 22px, h3 18px, body 16px, body-sm 14px, caption 12px, micro 11px, metric-xl 48px, metric-l 28px, metric-m 20px. All mono numerics use tabular figures (`fontFeatures: [FontFeature.tabularFigures()]`).
- **Spacing:** 4px grid (`s1`=4 through `s10`=72).
- **Radii:** xs=4, sm=8, md=12, lg=18, xl=28, pill=999.
- **Shadows:** Four levels matching warm rgba(28,42,34,…) tints, plus the ember-tinted FAB shadow.
- **Dark mode:** Full dark palette from `NS_DARK` (charred-oak paper, lifted moss, warmed ember).
- Bundle font files (`.ttf`/`.otf`) from Google Fonts rather than CDN loading.

### 0.3 Supabase project setup
- Create Supabase project.
- Configure Google as an OAuth provider in Supabase Auth.
- Store Supabase URL and anon key in environment config (not hardcoded).

### 0.4 CI / Dev tooling
- Set up linting (`flutter_lints`), formatting, and pre-commit checks.
- Add a basic CI pipeline (build + test on push).

**Deliverable:** App launches, shows a blank screen with correct theme, connects to Supabase.

---

## Phase 1 — Database Schema & Authentication

**Goal:** User can sign in with Google, sees their profile created, and all tables exist with RLS enforced.

### 1.1 Database migration — core tables
Create Postgres tables per spec Section 2.3 and 4.4:

| Table | Key columns | Notes |
|---|---|---|
| `profiles` | `id` (bigserial PK), `auth_uid` (UUID, unique), `google_sub`, `email`, `display_name`, `avatar_url`, `created_at` | App-side user record. Created via trigger on `auth.users` insert. |
| `user_settings` | `id`, `user_id` (FK unique), `daily_target_calories`, `daily_target_protein_g`, `daily_target_carbs_g`, `daily_target_fats_g`, `daily_target_fiber_g`, `daily_target_sodium_mg`, `daily_target_cholesterol_mg`, `created_at`, `updated_at` | One-to-one with profiles. Default targets seeded on user creation. |
| `foods` | `id`, `user_id`, `name`, `brand`, `serving_size_amount`, `serving_size_unit`, `description`, `servings_per_container`, 13 macro fields, 8 micro fields, `source` (enum: scan_label/manual), `ocr_confidence`, `created_at`, `updated_at` | All nutrition fields nullable except calories, total_fat_g, total_carbs_g, protein_g, sodium_mg. |
| `meals` | `id`, `user_id`, `name`, `notes`, `created_at`, `updated_at` | |
| `meal_components` | `id`, `meal_id` (FK), `food_id` (FK), `serving_multiplier`, `position` | Ordered list within meal. |
| `meal_plans` | `id`, `user_id`, `name`, `schedule_type` (enum: recurring_weekly/date_range), `active_days` (int bitmask), `start_date`, `end_date`, `is_default`, `created_at`, `updated_at` | |
| `meal_plan_slots` | `id`, `meal_plan_id` (FK), `label`, `hour`, `minute`, `target_type` (enum: meal/food), `meal_id`, `food_id`, `serving_multiplier`, `position` | |
| `daily_logs` | `id`, `user_id`, `date`, `created_at` | One row per user per date. |
| `log_entries` | `id`, `log_id` (FK), `target_type` (enum: meal/food), `target_id`, `serving_multiplier`, `consumed_at`, `source` (enum: planned/adhoc), `nutrition_snapshot` (JSONB) | Snapshot is immutable — historical accuracy. |

### 1.2 Row-level security
- Uniform RLS policy on every user-owned table: `user_id = (SELECT id FROM profiles WHERE auth_uid = auth.uid())`.
- Child tables (`meal_components`, `meal_plan_slots`, `log_entries`) secured via parent's `user_id` join.

### 1.3 Database trigger
- `on auth.users INSERT` → create `profiles` row + default `user_settings` row.

### 1.4 Google Sign-In flow
- Implement `google_sign_in` → obtain ID token → `supabase.auth.signInWithIdToken()`.
- Handle first-sign-in (trigger creates profile) and re-login (session restored).
- Sign-out clears local session.
- Account deletion cascades across all user-scoped tables (App Store compliance).

### 1.5 Sign-In screen (UI)
Match the `SignIn.jsx` layout exactly:
- Centered vertically: moss-700 rounded-square (r=22) containing logo mark SVG (60×60).
- Below: "NutriStack" in Fraunces display (34px, weight 500, `opsz` 144, -0.02em tracking).
- Below: tagline "Scan a nutrition label. Build a meal. See your day." in Inter Tight 15px, ink-700, centered, max-width 260.
- Bottom: pill-shaped "Continue with Google" button — surface background, ink-900 text, paper-300 border, hairline shadow. Google G SVG inline (18×18). Inter Tight 15px weight 600.
- Below button: privacy notice in 11.5px ink-500.
- Full-screen paper-50 background. Theme-aware via `NS.tok()`.

**Deliverable:** User taps "Continue with Google," authenticates, arrives at an empty Dashboard. Sign-out works. Profile + settings rows exist in Supabase.

---

## Phase 2 — Foods: Manual Entry, Detail, & List

**Goal:** User can create, view, search, and edit Foods manually. This establishes the base data tier before scanning.

### 2.1 Supabase data layer for Foods
- Dart model class `Food` mapping all columns from the `foods` table.
- Repository with CRUD operations via `supabase_flutter` client.
- Queries scoped by authenticated user (RLS enforced server-side, but client filters for UX).

### 2.2 Foods list screen
Match `FoodsList.jsx` exactly:
- **Header:** "Foods" title, sticky, solid background with bottom border (not floating). Left: dots-three icon. Right: gear-six icon.
- **Search field:** `Field` component with magnifying-glass icon, placeholder "Search by name or brand". Fuzzy filter on name + brand.
- **Section label:** "RECENT" eyebrow (11px, weight 600, ink-500, letter-spacing 2px, uppercase).
- **Food rows (un-carded):** Directly on paper-50 with 1px paper-200 divider. Each row:
  - Left: name (15px, weight 600, ink-900), below: brand + serving + "scanned" badge in ember-700 (12.5px, ink-500).
  - Right: kcal number in JetBrains Mono 16px weight 500, "KCAL" label below (10px, ink-500, uppercase, letter-spacing 1). Caret-right icon (16px, ink-300).
  - Row padding: 12px vertical.
- **Empty state:** Centered "No foods match '…'" (14px, ink-500, 60px padding).
- **FAB:** Bottom-right, 20px from edges, above tab bar. On this tab it shows **plus** icon (not camera) and opens the add-food bottom sheet.
- **Bottom sheet ("Add a food"):**
  - Scrim: rgba(28,42,34,0.4).
  - Sheet: paper-50, top border-radius 28px, shadow-4.
  - Handle pill: 40×4px, paper-300, centered.
  - Title: "Add a food" in Fraunces 22px.
  - Two rows: "Scan a label" (ember-100 icon bg, camera icon, ember-700) and "Enter manually" (moss-100 icon bg, pencil-simple icon, moss-700). Each row: surface bg, 12px radius, hairline shadow, 14px padding, caret-right.

### 2.3 Manual food entry form
- Full-screen form with sticky header ("Add food" / "Edit food", back arrow left, "Save" right in moss-700).
- Fields matching the spec's complete FDA nutrition label (Section 2.2):
  - Name (required), brand (optional), serving size amount + unit, description, servings per container.
  - Calories (required), then all macro/micro fields organized in 2-column grids matching the `ReviewForm` layout pattern.
  - Each `Field` with label (11px uppercase eyebrow), optional unit suffix in mono, error state.
- Source set to `manual`.
- Validate required fields before save.

### 2.4 Food detail screen
Match `FoodDetail.jsx` exactly:
- **Header:** "Food" title, back arrow left, pencil-simple edit icon right.
- **Display name** in Fraunces 22px, weight 500.
- **Brand + serving** subtitle in Inter Tight 14px, ink-500.
- **Chips row:** Source chip ("Scanned · 94% confidence" with camera icon in scan tone, or "Manual entry" in neutral tone) + "Used in N meals" chip in plan tone.
- **FDA-style Nutrition Facts panel:**
  - 2px ink-900 outer border, 8px bold inner top rule.
  - "Nutrition Facts" title in Fraunces bold.
  - Serving size line.
  - Heavy divider, then rows: Calories (bold, large), then macro/micro rows using `PanelRow` (label left, value + unit right, indent for sub-items like Saturated Fat, Trans Fat, etc.).
  - Thin 1px dividers between rows, strong 2px dividers at section breaks — deliberately quoting the printed FDA label format.

**Deliverable:** User can add a food manually, see it in the list, search for it, tap into its detail view with the full nutrition panel.

---

## Phase 3 — Nutrition Label Scanning (OCR Pipeline)

**Goal:** User scans a nutrition facts label with the camera, values are extracted and pre-filled into a review form.

### 3.1 Camera view
Match `Scanner.jsx` exactly:
- **Full-screen overlay** (z-index 30), dark background (#0B0F0D).
- **Live camera feed** from the `camera` plugin, filling the screen.
- **Detection frame:** Positioned at top 22%, left/right 18%, bottom 28%. Border 3px, white when aiming, ember-500 when locked. Border-radius 14px. Corner tick marks (4px stroke, 22px length) at each corner with matching border-radius.
- **Lock animation:** When label detected — border transitions to ember-500, box scales to 1.02 with overshoot ease (`cubic-bezier(0.2,0,0,1.2)`, 220ms), ember glow shadow appears.
- **Instruction text:** Top of screen (top 68px), center-aligned, Inter Tight 13px, white 80% opacity. "Point at a nutrition facts label" → "Hold steady…" on lock.
- **Close button:** Top-right (58px from top, 20px from right), 40×40px circle, rgba(0,0,0,0.4), white X icon.
- **Bottom controls:** Center-bottom (40px from bottom). Shutter button: 72×72px circle, ember-500 fill, 4px white border, camera icon 28px, FAB shadow. Manual entry button to the right: 44×44px, rgba(255,255,255,0.15), pencil-simple icon.

### 3.2 On-device detection & OCR
- Use `google_mlkit_text_recognition` to detect text blocks in camera frames.
- Implement a lightweight detector that identifies the nutrition facts panel region by looking for the characteristic rectangular layout and keyword presence ("Nutrition Facts", "Calories", "Total Fat").
- Debounce: label must be stable in frame for ~500ms before auto-capture.
- Manual shutter button available as fallback.

### 3.3 Deterministic parser
- Pure function: OCR text output → `Food` schema fields.
- Recognizes standard FDA label keywords: "Total Fat", "Saturated Fat", "Trans Fat", "Cholesterol", "Sodium", "Total Carbohydrate", "Dietary Fiber", "Total Sugars", "Added Sugars", "Protein", "Vitamin D", "Calcium", "Iron", "Potassium", etc.
- Handles both current U.S. label format and pre-2016 format.
- Extracts units (g, mg, mcg) and numeric values.
- Returns parsed fields with per-field confidence scores.
- Unit-testable against fixture images.

### 3.4 Review form
Match `ReviewForm` in `Scanner.jsx`:
- **Header:** "Review scan" title, X close left, "Save" right in moss-700.
- **Confidence chip:** "Scanned · 94% confidence" in scan tone (ember-100 bg, ember-700 text, camera icon).
- **Fields in 2-column grid:** Name (full width), Serving + Calories (2-col), Total fat + Sat. fat (2-col), Carbs + Protein (2-col), Sodium + Added sugars (2-col), etc.
- **Low-confidence flagging:** Fields where OCR confidence is low get `error` state — red border, error message "Low OCR confidence · check the label" below the field (12px, err color).
- All fields editable. User confirms and saves.
- On save: creates a `Food` with `source: scan_label` and `ocr_confidence` set.
- On parse failure: drop to manual entry form with notice "Couldn't read the label. Enter the values by hand."

**Deliverable:** User taps FAB → camera opens → points at label → auto-detects and locks → extracts values → reviews pre-filled form → saves Food.

---

## Phase 4 — Meals: Builder & Library

**Goal:** User can compose Foods into reusable Meals with serving multipliers and live-updating totals.

### 4.1 Supabase data layer for Meals
- Dart model classes `Meal` and `MealComponent`.
- Fetch meal with components joined (ordered by `position`).
- CRUD operations. Components managed as an ordered list.

### 4.2 Meals list screen
Match `MealsList` in `MealBuilder.jsx`:
- **Header:** "Meals" title, dots-three left, plus icon right (moss-700, triggers new meal creation).
- **Meal cards:** Each meal in a `Card` (surface bg, 12px radius, shadow-2 + hairline, 16px padding). Layout:
  - Left column: Name (15px, weight 600, ink-900). Below: "N foods" (13px, ink-500). Below: macro chips row — P/C/F in respective tones (protein/carbs/fats chip bg/fg from primitives).
  - Right column: kcal in JetBrains Mono 22px weight 500, "KCAL" label below (10px, ink-500).
  - Cards spaced 12px apart.
- **FAB:** Standard ember camera FAB on this tab (bottom-right, 20px from edges).

### 4.3 Meal builder / editor screen
Match `MealBuilder` in `MealBuilder.jsx`:
- **Header:** "Edit meal" title, back arrow left, "Save" right in moss-700.
- **Meal name field:** Full-width `Field` with "Meal name" label.
- **Components section:**
  - "COMPONENTS" eyebrow label.
  - Each component row: Name (14.5px, weight 600), serving + kcal subtitle (12.5px, ink-500). Right side: stepper control — minus button (28×28 circle, paper-100 bg), multiplier display (×N in mono 14px, weight 600, 40px min-width centered), plus button. Step size 0.25, minimum 0.25.
  - Rows separated by 1px paper-200 dividers.
  - "Add a food" button below (secondary variant, plus icon, sm size) — opens a food picker (search the food library or scan inline).
- **Totals bar (sticky bottom):**
  - Surface bg, shadow-3, 2px ink-900 top border.
  - "TOTAL" eyebrow left, kcal value right in JetBrains Mono 28px.
  - Macro chips row below (Protein/Carbs/Fats with computed values).
  - Live-updating as components and multipliers change.
- **Computed totals logic (spec Section 5.1):** `meal_total(f) = Σ (component.serving_multiplier × component.food.f)` for each nutrition field. Nullable fields contribute 0.

**Deliverable:** User can create and edit meals, adjust serving multipliers, see live totals, save to Supabase.

---

## Phase 5 — Meal Plans: Scheduler & Editor

**Goal:** User can create recurring-weekly or date-ranged plans, assign meals/foods to time slots.

### 5.1 Supabase data layer for Plans
- Dart model classes `MealPlan` and `MealPlanSlot`.
- Query active plan(s) for a given date (resolve conflicts per spec: date-range wins over recurring, most-recently-edited wins within type).

### 5.2 Plans list screen
Match `PlansList.jsx`:
- **Header:** "Plans" title.
- **Plan cards:** Each plan in a `Card`. Layout:
  - Name (15px, weight 600, ink-900).
  - Schedule summary below (13px, ink-500) — e.g., "Mon, Tue, Wed, Thu, Fri" or "Apr 1 – Apr 30".
  - "Active today" chip (plan tone) when this plan is the resolved active plan.
  - Active icon indicator (check-circle in ok color).
  - Slot count (e.g., "5 slots").
- **Footer note:** Plan precedence explanation (13px, ink-500, centered, padding 20px).
- **No FAB on this tab** (per spec: "plans don't create foods").

### 5.3 Plan editor screen
Match `PlanEditor.jsx`:
- **Header:** "Edit plan" title, back arrow left, "Save" right in moss-700.
- **Plan name field:** Full-width.
- **Schedule section:**
  - "SCHEDULE" eyebrow.
  - Toggle pill: two options "Recurring" / "Date range" in a segmented control (paper-100 bg, 4px padding, 10px radius container; active segment: surface bg, hairline shadow, 8px radius).
  - **Recurring:** 7 day pills (Mon–Sun). Active days: moss-700 bg, fgOnBrand text, shadow-2. Inactive: surface bg, ink-700 text, hairline shadow. Each pill: flex 1, 10px vertical padding, 10px radius, Inter Tight 12px weight 600. Tappable to toggle.
  - **Date range:** Two fields "Start date" / "End date" in 2-column grid.
- **Slots section:**
  - "SLOTS" eyebrow left, "+ Add slot" link right (13px, moss-700, weight 600).
  - Each slot in a card-like row: surface bg, 12px radius, shadow-1 + hairline, 12px padding, 8px bottom margin.
    - Left: time in mono (15px, weight 600) with AM/PM below (10px, ink-500).
    - Vertical 1px paper-200 divider.
    - Center: slot label (14px, weight 600), below: bowl-food icon + target meal/food name (12.5px, ink-500).
    - Right: kcal in mono 14px ink-700, "KCAL" below. Dots-three overflow icon.
- **Daily total bar (sticky bottom):** Same pattern as meal builder — surface bg, shadow-3, 2px ink-900 top border. "DAILY TOTAL" eyebrow, summed kcal in mono 26px. Schedule summary below (12px, ink-500).

### 5.4 Plan resolution logic
Per spec Section 3.2:
- Date-ranged plans override recurring plans for any given day.
- Within the same type, the most-recently-edited plan wins.
- A clear visual badge tells the user which plan drives today's dashboard.

**Deliverable:** User can create plans with recurring or date-range schedules, assign meals/foods to slots, see daily totals. Active plan resolves correctly.

---

## Phase 6 — Dashboard & Daily Logging

**Goal:** The "Today" view shows progress, planned slots, check-off, and ad-hoc entry.

### 6.1 Supabase data layer for Logs
- Dart model classes `DailyLog` and `LogEntry`.
- Get-or-create daily log for a given date.
- When creating a log for a date with an active plan, pre-populate entries from plan slots with `source: planned`.

### 6.2 Dashboard screen
Match `Dashboard.jsx` exactly:
- **Header area (floating, no border):**
  - "TODAY · FRI 24 APR" eyebrow (11px, weight 600, ink-500, letter-spacing 2px, uppercase).
  - "Good morning" / "Good evening" (time-based) in Fraunces 28px, weight 500, -0.015em tracking, `opsz` 96.
  - Active plan chip below (plan tone, calendar-blank icon 12px, moss-900 text).
  - Right side: dark mode toggle button (40×40 circle, surface bg, hairline shadow, moon/sun icon 18px ink-700).
  - Date picker in header for reviewing past days (per spec).

- **Hero card (calorie ring + macros):**
  - `Card` with `hero` variant: surface bg, 18px radius, shadow-3 + hairline, 20px padding, 2px ink-900 top border.
  - Left: `Ring` component (168px diameter). SVG-based:
    - Track: paper-200 stroke.
    - Three macro arcs drawn in order: protein (terracotta) → carbs (wheat) → fats (sage), each arc's length proportional to its share of consumed kcal (P*4, C*4, F*9) relative to the daily target.
    - Stroke width: 8% of size. Rounded endcaps. 12-o'clock start, clockwise fill.
    - Center text: total kcal in JetBrains Mono (19% of size), ink-900. Below: "KCAL · N% OF 2,200" in Inter Tight (5.8% of size), ink-500, letter-spacing 1.4.
  - Right: Three `MacroRow`s stacked with 10px gap:
    - Label (13px, weight 600, in macro color) + "value / target unit" in mono 13px ink-700 with tabular figures.
    - Progress bar below: 4px height, paper-200 track, macro-color fill, 2px radius. Width = clamped percentage.

- **Planned today section:**
  - "PLANNED TODAY" eyebrow left, "+ Add entry" link right (13px, moss-700, weight 600).
  - Slot rows (un-carded, directly on paper-50, 1px paper-200 dividers):
    - Left: 44×44px rounded-square (8px radius). Checked: moss-100 bg. Unchecked: paper-100 bg. Icon: bowl-food (meal) or carrot (food), 22px, checked=moss-700, unchecked=ink-500.
    - Center: Name (15px, weight 600, checked=ink-900, unchecked=ink-700). Below: "Slot · Time" + " · planned" if unchecked (12.5px, ink-500).
    - Right: kcal in mono 17px weight 500 (opacity 1 if checked, 0.55 if unchecked). "KCAL" below (10px).
    - Far right: check-circle icon (24px, ok green) if checked, empty circle (24px, ink-300) if unchecked.
    - Row padding: 14px vertical, 2px horizontal.
    - Tapping a slot toggles its checked state.

### 6.3 Nutrition snapshot on log
Per spec Section 5.4:
- When a `LogEntry` is created, write a `nutrition_snapshot` JSONB with the full nutrition values as they exist at that moment.
- Dashboard computations for historical dates read from snapshots, not live Food rows.
- Editing a Food does not rewrite history.

### 6.4 Dashboard computation (spec Section 5.3)
- Consumed = checked entries (accent color in ring).
- Planned = unchecked entries (muted color).
- Ad-hoc entries always count as consumed.
- Ring and macro bars reflect consumed totals vs. daily targets from `user_settings`.

### 6.5 Ad-hoc entry
- "+ Add entry" opens a picker to log a Food or Meal outside the plan.
- Creates a `LogEntry` with `source: adhoc`.

**Deliverable:** Dashboard shows today's ring, macro progress, and planned slots. User can check off slots and add ad-hoc entries. Historical days readable via date picker.

---

## Phase 7 — Bottom Tab Bar & Navigation Shell

**Goal:** Full app navigation matching the mobile UI kit.

### 7.1 Tab bar
Match `BottomTabs.jsx`:
- Four tabs: Dashboard (house), Foods (carrot), Meals (bowl-food), Plans (calendar-blank).
- Active tab: bold icon weight + moss-700 color + label. Inactive: regular weight + ink-500.
- Tab bar background: translucent paper-50 with 20px backdrop blur. Content scrolls beneath.
- Labels in Inter Tight 10px, weight 600, letter-spacing 0.5px.
- Safe area padding at bottom (home indicator).

### 7.2 FAB (Floating Action Button)
- Pinned bottom-right, 24px from edges, above tab bar safe area.
- 58×58px circle, ember-500 bg, white camera icon (26px), FAB shadow (ember-tinted).
- Visible on Dashboard, Foods (shows plus icon instead), and Meals tabs. **Not on Plans tab.**
- On Dashboard/Meals: opens scanner. On Foods: opens add-food bottom sheet.

### 7.3 Routing
- Tab-based root navigation with indexed stack (preserve tab state).
- Push routes for: Food detail, Meal builder, Plan editor, Scanner overlay.
- Scanner is a full-screen overlay (not a pushed route) matching the z-index 30 layering.

**Deliverable:** All screens reachable via tab bar and drill-in navigation. FAB behavior matches per-tab spec.

---

## Phase 8 — Settings, Account Management & Polish

**Goal:** User settings, account lifecycle, and UI refinements.

### 8.1 User settings screen
- Daily nutrition targets: calories, protein (g), carbs (g), fats (g), fiber (g), sodium (mg), cholesterol (mg).
- Theme toggle (light/dark).
- All changes persisted to `user_settings` in Supabase.

### 8.2 Account deletion
- Settings action that cascades delete across all user-scoped tables.
- Confirmation dialog: "Delete your account? All your foods, meals, plans, and logs will be permanently removed."
- Hard requirement for App Store / Play Store compliance.

### 8.3 Connectivity handling
Per spec Section 4.5:
- Supabase calls that fail due to connectivity surface a clear inline message and a retry affordance.
- No offline mode in v1.

### 8.4 Motion & interaction polish
- **Standard ease:** `cubic-bezier(0.2, 0, 0, 1)` for transitions.
- **Durations:** 120ms micro-taps, 220ms sheet/modal entry, 360ms scan-success.
- **Press states:** `scale(0.98)` + darken fill by one step on primary buttons.
- **Focus states:** 2px moss-500 outline with 2px offset (accessibility).
- **Disabled:** 40% opacity, no shadow, no pointer.
- **Skeleton loaders:** Soft shimmer on paper-100 for loading states.

### 8.5 Empty states
Match the spec's tone:
- Foods tab: "No foods yet. Scan a label to add one."
- Meals tab: "No meals yet. Create one to get started."
- Plans tab: "No plans yet."
- Dashboard with no plan: Graceful fallback, no planned slots section.

**Deliverable:** Fully polished app with settings, account management, error handling, and motion design matching the design system.

---

## Phase 9 — Testing & Launch Prep

### 9.1 Unit tests
- Nutrition total computation (meal totals, plan daily totals, dashboard aggregation).
- OCR parser against fixture label images.
- Plan resolution logic (date-range vs recurring, recency tie-breaking).
- Snapshot immutability (editing a food doesn't change historical log entries).

### 9.2 Widget / integration tests
- Sign-in → dashboard flow.
- Scan → review → save food flow.
- Create meal → assign to plan → check off on dashboard flow.
- Search and filter on Foods list.

### 9.3 Platform-specific
- iOS: camera permissions, App Tracking Transparency (not needed — no tracking), account deletion flow.
- Android: camera permissions, edge-to-edge rendering.

### 9.4 Launch prep
- App icons and splash screen using the logo mark (moss-700 on surface).
- Store listings, screenshots.
- Privacy policy (no data sharing, no tracking, user data deletable).

**Deliverable:** App ready for TestFlight / internal Play Store track.

---

## Cross-Cutting Concerns (All Phases)

| Concern | Approach |
|---|---|
| **State management** | Riverpod (or Provider) — one provider per data domain (foods, meals, plans, logs, settings). |
| **Error handling** | Inline error messages with retry. No silent failures. Toast for transient errors. |
| **Accessibility** | Semantic labels on all interactive elements. Focus ring on keyboard nav. Sufficient color contrast (moss-700 on paper-50 passes WCAG AA). |
| **Dark mode** | Full dark palette from `NS_DARK`. Toggle in settings + dashboard header. Persisted in user settings. |
| **Performance** | Lazy-load lists. Pagination on foods (if library grows large). Camera frames processed at reduced resolution for OCR. |
