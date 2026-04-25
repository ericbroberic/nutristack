NutriStack
Mobile Nutrition Tracking App
Design & Technical Specification
Version 1.3
April 2026

# 1. Overview
NutriStack is a mobile-first nutrition tracking application built around a three-tier content hierarchy — Foods, Meals, and Meal Plans — that lets users build reusable nutrition building blocks, compose them into recurring meals, and schedule those meals into weekly or date-ranged plans.
The primary entry path for new Foods is live nutrition-label scanning: the user opens the camera, the app automatically detects a nutrition facts panel, extracts the values via on-device OCR, and pre-fills a review form. Manual entry is always available as a fallback. All data is scoped to the authenticated user via Google Sign-In.
## 1.1 Problem Statement
Users currently rely on multi-sheet spreadsheets to track nutrition. This approach has significant friction: every food item must be manually entered, serving size math is error-prone, and there is no lightweight way to see daily totals on a phone. The spreadsheet model works — but only because the user is willing to tolerate the manual overhead. A mobile app can preserve the mental model while removing the friction.
## 1.2 Goals
- Reduce time-to-log a new Food from minutes of manual entry to seconds via live label scanning.
- Preserve the hierarchical data model the user already thinks in: Foods build into Meals, Meals build into Meal Plans.
- Provide an at-a-glance dashboard showing the current day's consumed and remaining nutrition.
- Support multiple concurrent meal plans per user (e.g., a weekday plan and a weekend plan).
- Keep the data model simple: every Food, Meal, and Plan is owned by exactly one user, with no cross-user sharing.
## 1.3 Non-Goals (v1)
- Social features (sharing, following, feeds).
- Recipe discovery or recommendation engine.
- Integration with fitness trackers or wearables.
- Grocery list generation (called out as a future-scope item; see Section 6).
- Multi-user household / family accounts.
- Barcode scanning and third-party nutrition-database lookups — the app scans nutrition labels directly and does not rely on external food databases.
- Import from or export to spreadsheets. All data originates in the app.
- Offline support — the app assumes connectivity. Offline tolerance is a candidate for a later version.
## 1.4 Terminology
Base items are labeled Food throughout this spec — it is shorter than "Nutrition Facts," maps to the conventional label in comparable apps, and reads more naturally in UI copy ("Add a Food," "Scan a Food"). The underlying concept is unchanged: a Food is one entry with a serving size and a complete nutrition profile.
# 2. Core Data Model
The app is built around a three-tier hierarchy. Each level composes from the level below it, with computed nutrition totals flowing upward automatically.
## 2.1 The Hierarchy
Foods are the atomic unit — a single scannable product or ingredient with one canonical serving size and a complete nutrition profile. Foods are the only tier where nutrition data is entered directly.
Meals are ordered collections of Foods, each scaled by a serving multiplier. A meal's totals are the sum of its components — never stored, always computed. A Meal is reusable: defining "Ground Turkey Bowl" once makes it available to every meal plan and every dashboard log.
Meal Plans schedule Meals (and optionally individual Foods) into time slots across a recurring schedule or a specific date range. Multiple plans can coexist — for example, a Monday–Friday plan and a weekend plan — and the app resolves which plan is active for any given day based on its rules.
### Hierarchy at a glance
Tier
What it is
Nutrition source
Typical creation path
Food
A single ingredient or product with one serving size
Stored directly
Live label scan or manual form
Meal
A composition of Foods with per-food serving multipliers
Computed from Foods
Builder: add Foods, set multipliers
Meal Plan
A schedule of Meals (or Foods) across days and time slots
Computed from Meals
Schedule editor: pick Meals, assign slots
## 2.2 Tracked Nutrition Fields
Every Food captures the full set of values found on a U.S. FDA nutrition facts label. Capturing the complete label up front — rather than a small subset — is necessary so that users who care about any particular nutrient (potassium, added sugars, saturated fat, etc.) do not hit dead ends, and so the OCR pipeline can populate every field it reliably detects without dropping data.
### Serving information
Field
Type
Notes
Serving Size (amount)
Numeric
E.g., 1, 0.5, 28
Serving Size (unit)
String
cups, tbsp, tsp, oz, fl oz, g, ml, unit, patty, bun, etc.
Description
String, optional
Free-form label text, e.g., "1 patty (113g)"
Servings Per Container
Numeric, optional
Captured for reference; not used in totals
### Macronutrients (per serving)
Field
Unit
Notes
Calories
kcal
Primary display metric
Calories from Fat
kcal, optional
Present on older labels only
Total Fat
g

  Saturated Fat
g

  Trans Fat
g

  Polyunsaturated Fat
g, optional
Not always shown
  Monounsaturated Fat
g, optional
Not always shown
Total Carbohydrate
g

  Dietary Fiber
g

  Total Sugars
g

  Added Sugars
g
Required on modern U.S. labels
  Sugar Alcohols
g, optional

Protein
g

### Cholesterol, sodium, and micronutrients
Field
Unit
Notes
Cholesterol
mg

Sodium
mg

Potassium
mg

Vitamin D
mcg
Required on modern U.S. labels
Calcium
mg

Iron
mg

Vitamin A
mcg, optional
Percent DV on most labels
Vitamin C
mg, optional

All fields except Calories, Total Fat, Total Carbohydrate, Protein, Sodium, and the serving information are treated as nullable. The dashboard and meal totals gracefully skip missing fields — a Food with no potassium value simply does not contribute to the day's potassium total, rather than breaking the computation. If additional nutrients become relevant later (niacin, magnesium, omega-3, etc.), they will be added as real typed columns via a schema migration, not shoehorned into a catch-all JSON blob.
## 2.3 Entity Schemas
The following schemas describe the logical shape of each entity. All user-owned tables carry a user_id column that is enforced at the database level via Supabase row-level security policies.
### User
Field
Type / Description
id
bigserial, primary key — the app's own stable integer ID
auth_uid
UUID, unique — Supabase auth.users.id, used to link to the auth system and drive row-level security
google_sub
Google's stable subject identifier from the Sign-In token
email
String, from the Google profile
display_name
String
avatar_url
String, optional
created_at
Timestamp
### UserSettings
User preferences and daily nutrition targets live in a separate table, keyed one-to-one against the user. Keeping settings out of the User row leaves room to add further preferences (units, reminder times, dashboard customizations) without bloating the core user record.
Field
Type / Description
id
bigserial, primary key
user_id
Foreign key, unique — one settings row per user
daily_target_calories
Numeric
daily_target_protein_g
Numeric
daily_target_carbs_g
Numeric
daily_target_fats_g
Numeric
daily_target_fiber_g
Numeric
daily_target_sodium_mg
Numeric
daily_target_cholesterol_mg
Numeric
created_at / updated_at
Timestamps
### Food
Field
Type / Description
id
bigserial, primary key
user_id
Foreign key — every food is owned by the user who created it
name
String, required
brand
String, optional
serving_size_amount
Numeric
serving_size_unit
String
description
String, optional — free-form label text, e.g., "1 patty (113g)"
servings_per_container
Numeric, optional
Macronutrient fields
calories, calories_from_fat, total_fat_g, saturated_fat_g, trans_fat_g, polyunsaturated_fat_g, monounsaturated_fat_g, total_carbs_g, fiber_g, total_sugars_g, added_sugars_g, sugar_alcohols_g, protein_g
Micronutrient fields
cholesterol_mg, sodium_mg, potassium_mg, vitamin_d_mcg, calcium_mg, iron_mg, vitamin_a_mcg, vitamin_c_mg
source
Enum: scan_label | manual
ocr_confidence
Numeric, optional — overall confidence from the OCR pipeline
created_at / updated_at
Timestamps
### Meal
Field
Type / Description
id
bigserial, primary key
user_id
Foreign key
name
String, required
notes
String, optional
components
Ordered list of MealComponent (see below)
created_at / updated_at
Timestamps
### MealComponent
Field
Type / Description
id
bigserial, primary key
meal_id
Foreign key
food_id
Foreign key — the base food this component references
serving_multiplier
Numeric — scales the food's base serving (1.0 = one serving, 0.5 = half, 2.0 = double)
position
Integer — display order within the meal
### MealPlan
Field
Type / Description
id
bigserial, primary key
user_id
Foreign key
name
String — e.g., "Primary Mon–Sat"
schedule_type
Enum: recurring_weekly | date_range
active_days
Bitmask or set of weekdays (used when schedule_type = recurring_weekly)
start_date / end_date
Dates (used when schedule_type = date_range)
is_default
Boolean — the plan used when no other plan matches
slots
Ordered list of MealPlanSlot
created_at / updated_at
Timestamps
### MealPlanSlot
Field
Type / Description
id
bigserial, primary key
meal_plan_id
Foreign key
label
String — e.g., "Breakfast," "Post-Workout"
hour
Integer 0–23, optional — hour component of the slot time, for display and reminders
minute
Integer 0–59, optional — minute component of the slot time
target_type
Enum: meal | food
meal_id
Foreign key — set when target_type = meal
food_id
Foreign key — set when target_type = food
serving_multiplier
Numeric — applies when target_type = food
position
Integer
### DailyLog & LogEntry
The dashboard's "today" view is driven by a DailyLog — a per-user, per-date record that holds the actual consumed items. LogEntry rows are what was eaten; the Meal Plan is only a template that pre-fills the log.
Field
Type / Description
id
bigserial, primary key
user_id
Foreign key
date
Date (local to user's timezone)
entries
List of LogEntry rows (see below)
Field
Type / Description
id
bigserial, primary key
log_id
Foreign key
target_type
Enum: meal | food
target_id
Foreign key to Meal or Food
serving_multiplier
Numeric
consumed_at
Timestamp
source
Enum: planned | adhoc
nutrition_snapshot
JSON — the frozen nutrition values at log time (see Section 5.4)
# 3. User Experience
## 3.1 Primary Navigation
The app uses a bottom tab bar with four destinations, ordered by expected frequency of use:
- Dashboard — the default landing tab; shows today's progress and the current plan.
- Foods — the searchable library of foods the user has added or scanned.
- Meals — the meal builder and meal library.
- Plans — the list of meal plans with edit and activation controls.
A persistent floating action button (FAB), visible on Dashboard, Foods, and Meals, opens the label scanner immediately. Scanning is the single most-used action, so it gets the most prominent affordance on every screen where it could apply.
## 3.2 Key Screens
### Dashboard
- A prominent "Today" header with the current date and the name of the active meal plan.
- A calories ring (consumed / target) with three macro sub-rings for protein, carbs, and fats.
- A collapsible secondary card showing fiber, sodium, cholesterol, and any other micronutrients the user pins.
- A vertical list of the day's planned slots (Breakfast, Lunch, …). Each slot shows the planned Meal name, its calorie total, and a check-off affordance. Tapping a slot opens its detail; long-pressing lets the user swap the meal for the day without editing the plan.
- An "Add Entry" button that logs a Food or Meal outside the plan — essential for snacks, eating out, or deviations.
- A date picker in the header lets the user review past days (read-only by default, editable with a long-press to prevent accidental changes).
### Foods tab
- Search bar at the top with fuzzy matching on name and brand.
- List of foods grouped by most-recently-used, then alphabetical. Each row shows name, serving size, and calories.
- FAB opens a bottom sheet with two options: Scan a nutrition label or Enter manually.
- Food detail screen shows the full nutrition panel and a list of meals this food appears in ("Used in 3 meals").
### Meals tab
- List view of saved meals. Each meal card shows name, component count, and computed calorie total.
- Meal builder: add components one at a time by searching the Food library or scanning a new food inline. Each component row has a serving multiplier control (stepper and direct numeric entry).
- As components are added, the totals panel at the bottom of the builder updates live, mirroring the familiar spreadsheet "Total" row.
### Plans tab
- List of all meal plans, with the active one marked. Each plan row shows its schedule summary ("Mon–Sat" or "Apr 1–Apr 30").
- Plan editor: a day-grouped view with slots (Breakfast, Mid-morning, Lunch, …). Each slot is a tap target that opens a Meal or Food picker.
- When two plans could both apply to a day, the more specific one wins: date-ranged plans override recurring plans, and within each type the most-recently-edited plan is preferred. A clear visual badge tells the user which plan is driving today's dashboard.
## 3.3 Nutrition-Label Scanning Flow
Scanning is the differentiator versus manual tracking. The target experience is a single-action capture: the user opens the camera, points it at a nutrition facts panel, and the app does the rest.
### Interaction model
- The FAB opens a live camera view. No mode toggle is needed — the scanner only handles nutrition labels.
- An on-device ML detector looks for a rectangular region that matches the visual signature of a nutrition facts panel. When found, the region is highlighted with a bounding box.
- As soon as the label is stable in frame (a short debounce, typically around half a second), the app captures a still and runs OCR on the region. A manual shutter button remains available for difficult lighting or unusual label formats.
- The extracted fields are parsed into the Food schema and used to pre-fill a review form. The user reviews, edits any values, names the Food, confirms the serving size, and saves.
- Fields where OCR confidence is low are visually flagged in the review form (for example, a colored underline and an icon) to draw the user's attention to likely misreads.
### OCR pipeline
The scanning pipeline runs entirely on-device to keep the interaction fast and private:
- Detection — a lightweight on-device model identifies the nutrition panel region. Google ML Kit's document / text detection is a strong default on both platforms.
- OCR — raw text is extracted from the detected region. Google ML Kit Text Recognition (Android + iOS) or Apple's Vision framework (iOS) are the reference implementations; both are free and work offline.
- Parsing — a deterministic parser maps OCR output to the Food schema. It recognizes standard label keywords ("Total Fat," "Sodium," "Added Sugars"), handles both the current U.S. label and the older pre-2016 format, and extracts units (g, mg, mcg) and values. The parser is a pure function over OCR output, so it is easy to unit-test against fixture images.
- Review — the parsed result is always presented for user confirmation. OCR is never treated as authoritative; the review step is mandatory.
If the parser cannot extract any recognizable values, the user drops straight into the manual entry form with a brief notice.
# 4. Technical Architecture
## 4.1 Platforms
The app is built with Flutter, targeting iOS and Android from a single Dart codebase. Flutter gives a consistent visual result across platforms and strong support for native integrations through platform channels, which matters for the camera + OCR pipeline.
Notable package choices:
- camera — official Flutter plugin for the live camera preview.
- google_mlkit_text_recognition — on-device OCR on both platforms, no API key required.
- supabase_flutter — official Supabase client with built-in auth, Postgres, and realtime bindings.
- google_sign_in — returns an ID token that is handed off to Supabase auth.
## 4.2 Authentication
Google Sign-In is the sole authentication method in v1. The Flutter google_sign_in package obtains a Google ID token, which is exchanged with Supabase's signInWithIdToken flow. Supabase validates the token against Google's public keys, creates or resolves the user, and returns a session.
- First sign-in creates a User row via a database trigger on auth.users.
- Sign-out clears the local session. The server retains the user's data for re-login.
- Account deletion is a settings action that cascades a delete across all user-scoped tables. This is a hard requirement for app store compliance.
## 4.3 Backend: Supabase
The backend is Supabase: Postgres for storage, built-in auth (with Google as an OAuth provider), row-level security for per-user isolation, and PostgREST-style client access from the Flutter app. No separate API server is required in v1 — the Flutter client talks directly to Supabase through its SDK, and row-level security enforces the access rules.
### Row-level security model
Every user-owned table carries a user_id column referencing the profiles table. The RLS policy on every such table is uniform: all CRUD operations are constrained to user_id = (the profile row whose auth_uid = auth.uid()). Because every tier — Foods, Meals, Meal Plans, Logs — is private to its owner, one policy pattern covers the entire schema.
Because RLS is enforced at the database layer, a bug in the client cannot leak data across users — the database simply refuses the query.
## 4.4 Key Tables
A summary of the Postgres tables the Flutter client reads and writes directly:
Table
Scoping column
Notes
profiles
auth_uid = auth.uid()
App-side user record; bigserial id as primary key
user_settings
user_id
One-to-one with profiles; holds daily nutrition targets
foods
user_id
Private to the owner
meals
user_id
Private
meal_components
via meals.user_id
Child of meals; same RLS by parent
meal_plans
user_id
Private
meal_plan_slots
via meal_plans.user_id
Child of meal_plans
daily_logs
user_id
One row per user per date
log_entries
via daily_logs.user_id
Stores a nutrition_snapshot JSON at log time
## 4.5 Connectivity Assumption
The app requires network connectivity to read and write data. Supabase calls that fail due to connectivity surface a clear inline message and a retry affordance. Offline tolerance (local cache, write queue, conflict resolution) is out of scope for v1 and is listed in Section 6 as future work.
# 5. Computed Nutrition Totals
A central design principle: Meal and Meal Plan totals are never stored — they are computed from the leaves. This prevents the "I updated a food but the old meal total is stale" bug that plagues spreadsheet workflows. The one deliberate exception is historical log entries, which snapshot nutrition values at log time (Section 5.4).
## 5.1 Meal Totals
For each nutrition field f, a meal's total is:
    meal_total(f) = Σ (component.serving_multiplier × component.food.f)
Each component contributes its food's per-serving value for f, scaled by the component's serving multiplier. Nullable fields contribute 0 (or equivalently, are skipped).
## 5.2 Meal Plan Totals
For a given day:
    day_total(f) = Σ (slot.meal_total(f) if slot.target_type = meal, else slot.food.f × slot.multiplier)
## 5.3 Dashboard Computation
The dashboard shows the actual logged day, not the planned day. When a plan is active, unchecked slots count as planned (shown in a muted color), and checked slots count as consumed (shown in the accent color). Ad-hoc entries always count as consumed. This two-state display preserves the motivating question the user actually cares about: "how much have I already eaten, and how much is still on the schedule?"
## 5.4 Snapshotting Log Entries
When a LogEntry is created, the app writes a nutrition_snapshot JSON object onto the entry — the full set of nutrition values as they existed at that moment. All historical dashboard computations read from the snapshot, not the live Food row.
This rule has one important consequence:
- Editing a Food after the fact does not rewrite history. A chicken breast logged last Tuesday still counts the calories it was logged with, even if the user corrects the Food today.
The snapshot is an immutable record of what was tracked, which is the right default for a nutrition journal. If the user specifically wants to recompute historical data, that is a deliberate separate action that v1 does not offer.
# 6. Future Work
Items explicitly deferred from v1 but valuable enough to call out as likely next-version candidates:
- Grocery list generation — derive a shopping list from the active meal plan over a selected date range. Aggregates ingredient Foods across scheduled Meals and presents them grouped by a user-assigned aisle/category.
- Offline support — read-through cache of the user's Foods, Meals, and Plans in local storage, with a write queue for logging actions and last-write-wins conflict resolution on reconnect.
- Per-day dynamic targets — replace the single static daily goal with training-day / rest-day profiles, or a weekly cycling schedule.
- Nutrition insights — weekly and monthly trend views drawn from the log history; micronutrient adequacy reports against DV benchmarks.
# 7. Summary
NutriStack translates a working but high-friction spreadsheet workflow into a Flutter mobile app. The three-tier hierarchy — Foods, Meals, Meal Plans — preserves the user's mental model while a live nutrition-label scanner eliminates the core data-entry bottleneck. Supabase provides auth, Postgres storage, and row-level security that enforces per-user data isolation at the database layer. Every Food, Meal, and Plan is private to its owner. Historical log entries snapshot their nutrition values so that later edits never rewrite the user's tracking history.
The v1 scope is intentionally focused: scan, build, schedule, and see today. No barcodes, no external nutrition databases, no imports or exports, no offline support — each of those was deliberately excluded so the core loop can be built, shipped, and validated first.