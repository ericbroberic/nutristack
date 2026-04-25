# NutriStack Design System

A design system for **NutriStack**, a mobile-first nutrition tracking app built on a three-tier content hierarchy — **Foods → Meals → Meal Plans** — and centered on live nutrition-label scanning as the primary data-entry path.

> **Heads up for the reader.** This system was defined before any production UI existed. The only provided source was `uploads/NutriStack_Design_Spec.docx` — a written product/technical spec with no visuals, codebase, or Figma attached. Everything in the `colors_and_type.css`, assets, and UI kit is a first-principles proposal: grounded in the spec's content model and voice, but not a recreation of existing UI. Treat the visual direction as a starting point for iteration, not a faithful import.

---

## Sources

| Source | Path | Notes |
|---|---|---|
| Product + technical spec | `uploads/NutriStack_Design_Spec.docx` | v1.3, April 2026 — the authoritative source for IA, data model, and voice. |
| Extracted plaintext | `uploads/spec.md` | Markdown conversion of the DOCX for quick reading. |

No Figma, no codebase, no existing screenshots were provided. If any of those exist internally, re-import them and the visual foundations can be reconciled against the real product.

---

## The product at a glance

- **Platform:** Flutter app, iOS + Android from one Dart codebase.
- **Auth:** Google Sign-In only (v1).
- **Backend:** Supabase (Postgres + RLS + auth). No separate API server.
- **Signature interaction:** FAB → live camera → on-device OCR of a U.S. FDA nutrition facts panel → pre-filled review form → save.
- **Data hierarchy:**
  - **Food** — one scannable product/ingredient; a full nutrition panel lives here.
  - **Meal** — an ordered list of Foods with per-food serving multipliers. Totals computed, never stored.
  - **Meal Plan** — a schedule of Meals (or individual Foods) across days/slots. Supports recurring-weekly and date-ranged plans.
  - **Daily Log** — what was actually consumed today. Log entries snapshot nutrition so later edits don't rewrite history.
- **Navigation:** Bottom tab bar with four tabs — **Dashboard · Foods · Meals · Plans** — and a persistent moss-and-ember FAB that always opens the scanner.

### v1 non-goals worth remembering
No social, no recipe discovery, no wearables, no grocery lists (later), no barcodes, no external nutrition DBs, no imports/exports, no offline mode. The product is intentionally narrow.

---

## Content fundamentals

NutriStack's voice is a **calm, literate journal** — not a gamified coach, not a clinical tracker. It reflects the spec itself: the spec chose "Food" over "Nutrition Facts" because it's shorter and reads more naturally. That instinct — pick the phrase that disappears — carries through the whole UI.

**Register**
- Second-person and imperative for actions: *"Scan a label," "Add a Meal," "Log breakfast."*
- First-person-plural is avoided. The app is a tool, not a companion.
- No exclamation marks. No emoji in product copy. (Emoji-as-icons are not used — see Iconography.)

**Casing**
- **Sentence case** everywhere — buttons, menus, headers, navigation labels. ("Add entry", not "Add Entry".)
- Capitalize the three hierarchy nouns when they refer to the concept: **Food**, **Meal**, **Meal Plan**. In flowing sentences describing an instance they go lower-case: *"This meal has three foods."*
- Numeric values use thin non-breaking spaces between value and unit where possible: `420 kcal`, `18 g`, `240 mg`.

**Tone examples** (drawn or extrapolated from the spec)
- Empty state on Foods tab: *"No foods yet. Scan a label to add one."*
- OCR-failed fallback: *"Couldn't read the label. Enter the values by hand."*
- Plan conflict: *"Weekend plan is active today. It overrides your Mon–Fri plan."*
- Destructive confirm: *"Delete this meal? It will stay in logs where it's already recorded."*
- Do **not** write: *"Oops!"*, *"Great job!"*, *"You're crushing it 💪"*.

**What we name things**
- **Scan** (not "capture," not "snap"). One syllable, unambiguous.
- **Log** as a verb means "record something eaten." As a noun, "log" is the per-day record.
- **Plan** is singular; "meal plan" is the long form when ambiguity matters.
- **Slot** is a named time cell inside a plan ("Breakfast", "Post-workout"). It's a real UI-facing word.

**Numbers and units**
- Calories render as `kcal` in dense contexts (nutrition panel, logs) and as *calories* in prose.
- Macros use `g`. Micros use `mg` / `mcg`.
- Missing values render as `—` (em-dash), never `N/A` or `0`.
- Percentages of daily target are always suffixed: `62%`, never `.62`.

---

## Visual foundations

### Feel in one sentence
**A warm-paper journal with one deep-green ink and one amber lamp.** Editorial. Unhurried. Data-forward but never clinical.

### Color
- **Paper** (cream/off-whites) is the background system. No pure `#FFFFFF` app background — the canvas is `--paper-50` (`#FBF8F3`), a warm cream that makes the forest-green read correctly and the label-style data feel printed rather than rendered.
- **Moss** is the single primary. `--moss-700` (`#2F5B41`) is the workhorse — used for primary buttons, active tab, focused inputs, rings at 100%. Deep enough to stay legible at small sizes.
- **Ember** (`--ember-500`, `#E07A2D`) is the only accent. Reserve for **scan / capture / camera / FAB** moments and nothing else. It is the "do the signature thing" color; diluting it breaks the system.
- **Macro colors** (terracotta protein, wheat carbs, sage fats, plum fiber) are tuned to sit on cream. They're muted on purpose — they sit in the ring, not shout from it.
- **No gradients** anywhere except a single `--shadow-fab` glow under the capture FAB. No bluish-purples. No dark-mode variant in v1 (noted as a follow-up).

### Type
- **Fraunces** (variable serif) for display-size headers, the `kcal` hero number on the dashboard, and any moment that should feel printed-on-paper. Uses `opsz` optical sizing.
- **Inter Tight** for all UI — buttons, labels, body, navigation. Geometric but warm.
- **JetBrains Mono** for numerics on nutrition panels and dashboard metrics. Tabular figures (`font-feature-settings: "tnum"`) are mandatory anywhere numbers stack vertically.
- **No mixing of display serif inside body copy.** Serif is for moments, sans is for the machine.

### Spacing, grid, radius
- **4pt grid** (tokens `--s-1` … `--s-10`). Components align to multiples of 4; type to multiples of 2.
- **Radii** climb in clear steps: `4 / 8 / 12 / 18 / 28 / pill`. Cards are 12, hero surfaces 18, bottom sheets 28, chips/FABs pill.
- **Layouts are generous.** Mobile screens use 20px horizontal gutters (`--s-5`), 16px between list rows. Density is earned by long sessions, not forced on arrival.

### Elevation + shadows
- Four soft shadow steps (`--shadow-1` through `--shadow-4`), warm-tinted (rgba of ink-900, not pure black). Plus one dedicated `--shadow-fab` with a faint ember tint under the capture button.
- Cards ride on a **soft shadow + a 1px inner hairline** (`--inner-hairline`) — the hairline gives a paper-embossed feel on cream without needing a full border. Real borders (`--border` / `--border-strong`) are reserved for inputs, dividers, and the nutrition-label frame.
- No "neumorphism," no hard drop shadows, no glow.

### Backgrounds + imagery
- No photographic hero images in v1 (no stock photos of salmon bowls). The product's imagery *is* the nutrition data.
- No illustrations beyond placeholder empty-states (a hand-drawn label silhouette is acceptable — minimal, 1.5px stroke, ink-700).
- No repeating patterns or textures except a subtle **paper grain** at ~4% opacity, optional, applied only to the scanner's flash-of-cream moment when a scan succeeds.
- Full-bleed imagery only in the camera view itself (the live feed).

### Motion
- **Standard ease:** `cubic-bezier(0.2, 0, 0, 1)` — a fast-out, slow-in curve that matches iOS's feel.
- Durations: `120ms` for micro-taps, `220ms` for sheet/modal entry, `360ms` for the scan-success card. Nothing slower.
- **Fade + slight translate** is the default. No bounces, no springs, except on the scan detection box (a 1.2-overshoot scale when a label locks on).
- Skeleton loaders use a soft shimmer on `--paper-100`. No spinners except in inline button states.

### Hover / press / focus
- **Mobile-first**, so press is the primary state.
  - **Press:** `scale(0.98)` + darken fill by one moss step (700 → 900) on primary; `bg: rgba(moss-700, 0.08)` overlay on ghost.
  - **Hover (desktop mirror):** darken 1 step, no scale.
  - **Focus:** 2px `--focus-ring` (moss-500) outline with 2px offset. Always visible on keyboard nav.
  - **Disabled:** 40% opacity, no shadow, no pointer.

### Borders + dividers
- Hairlines are `1px solid var(--border)`. Strong rules are `1px solid var(--border-strong)` — used around the nutrition-facts panel specifically to echo the printed label's black double-rule.
- The nutrition panel in the Food detail screen gets a 2px ink-900 border + 8px bold inner rule, deliberately quoting the FDA label format.

### Transparency + blur
- Used sparingly. The bottom tab bar uses a translucent paper-50 with a 20px backdrop-blur so scrolling content hints beneath it. Bottom sheets are fully opaque — content must never peek through them.
- Modals use a 40% ink-900 scrim; no blur on the scrim (keeps the eye on the sheet, not the backdrop).

### Cards
- Default card = `surface` white, `--r-md` (12px), `--shadow-2`, `--inner-hairline`. 16px inner padding.
- Hero card (the dashboard's Today panel) = `surface` white, `--r-lg`, `--shadow-3`, 24px padding, a 2px ink-900 top border quoting the nutrition label.
- List rows on Foods/Meals tabs are **un-carded** — they sit directly on paper-50 with a 1px divider between. Cards are for composed units, not list items.

### Data visualization
- **Rings** (not bars) for the main dashboard. The calories ring is moss-700 on moss-100 track. The three macro sub-rings use the macro palette.
- Ring endcaps are rounded. Animation fills from 12-o-clock clockwise. Over-target gets a second thinner ring drawn in ember-500 as the "overflow arc."
- Numeric callouts always include units, always use mono.

### Layout rules
- The FAB is **pinned bottom-right, 24px from each edge**, above the tab bar's safe area. It travels with the user on Dashboard / Foods / Meals (not on Plans — plans don't create foods).
- The scan capture button inside the camera is **center-bottom**, larger (72px) and ember-500.
- Top nav uses a "floating" header on Dashboard (no border, just paper-50), and a solid bordered header on all other tabs (clearer modal hierarchy).

---

## Iconography

**Chosen set: Phosphor Icons (regular weight, 1.5px stroke).**

Phosphor was selected because its geometry — rounded terminals, consistent stroke width, slightly friendly optical size — matches Inter Tight + Fraunces better than Material Symbols (too systems-y) or Lucide (too technical). Regular weight is the default; bold weight is used only for the active bottom-tab icon.

> **Flag — icon set is a substitution.** The spec does not designate an icon library. Phosphor is our best-fit proposal. If the Flutter team has already committed to Material Symbols or a Flutter-native set (e.g. `feather_icons`, `iconoir_flutter`), swap it and these kits will adapt — the usage rules carry over.

Icons are loaded from CDN in the UI kit for portability:

```html
<script src="https://unpkg.com/@phosphor-icons/web@2.1.1"></script>
<!-- usage -->
<i class="ph ph-camera"></i>
<i class="ph-bold ph-house"></i>
```

**Usage rules**
- UI icons at **20px** inside buttons and rows; **24px** for tab bar and headers; **16px** for inline meta; **28px+** for empty-state illustrations.
- Never tint icons with a color that isn't in the color system. Active icons → `--brand`. Inactive → `--fg-3`. Destructive → `--err`.
- **No emoji** in the UI. This includes empty-states and achievement moments. The spec is deliberate about tone; the icon system reflects that.
- **No unicode glyphs as icons** (✓, ★, etc). Use Phosphor's real icon.
- The capture FAB uses `ph-camera` (regular) on ember-500, not bold — the weight comes from the fill, not the stroke.

**Common mappings**
| Action | Icon |
|---|---|
| Scan label | `ph-camera` |
| Add manually | `ph-plus` / `ph-pencil-simple` |
| Dashboard tab | `ph-house` |
| Foods tab | `ph-carrot` |
| Meals tab | `ph-bowl-food` |
| Plans tab | `ph-calendar-blank` |
| Search | `ph-magnifying-glass` |
| Delete | `ph-trash` |
| Check-off slot | `ph-check-circle` (filled on complete) |
| Low OCR confidence | `ph-warning-circle` (ember-500) |

Copied/linked assets live in `assets/`:
- `assets/logo-wordmark.svg` — NutriStack wordmark (Fraunces display + leaf mark, original for this system).
- `assets/logo-mark.svg` — square app mark.
- `assets/nutrition-label-placeholder.svg` — hand-drawn nutrition-panel silhouette for empty states.

---

## Index — what's in this folder

```
./
├─ README.md                    ← you are here
├─ SKILL.md                     ← entry point when used as an Agent Skill
├─ colors_and_type.css          ← all CSS vars: colors, type, spacing, radii, shadow, motion
├─ uploads/
│  ├─ NutriStack_Design_Spec.docx
│  └─ spec.md                   ← plaintext extraction, easy to grep
├─ assets/
│  ├─ logo-wordmark.svg
│  ├─ logo-mark.svg
│  └─ nutrition-label-placeholder.svg
├─ fonts/                       ← placeholder; production should download woff2 from Google Fonts
├─ preview/                     ← HTML cards that populate the Design System tab
│  ├─ colors-primary.html
│  ├─ colors-macro.html
│  ├─ colors-semantic.html
│  ├─ type-display.html
│  ├─ type-ui.html
│  ├─ type-metric.html
│  ├─ spacing-scale.html
│  ├─ radii.html
│  ├─ shadows.html
│  ├─ buttons.html
│  ├─ fields.html
│  ├─ cards.html
│  ├─ tab-bar.html
│  ├─ ring.html
│  └─ logo.html
└─ ui_kits/
   └─ mobile/                   ← the only product surface: the Flutter mobile app
      ├─ README.md
      ├─ index.html             ← interactive click-through prototype (iOS frame)
      └─ components/
         ├─ Dashboard.jsx
         ├─ FoodsList.jsx
         ├─ MealBuilder.jsx
         ├─ PlansList.jsx
         ├─ Scanner.jsx
         ├─ FoodDetail.jsx
         ├─ BottomTabs.jsx
         ├─ FAB.jsx
         ├─ Ring.jsx
         └─ primitives.jsx      (Button, Field, Card, Chip, Row, etc.)
```

---

## Caveats

- **Visual direction is proposed, not imported.** No Figma/codebase was provided. The moss + ember + cream direction is my interpretation of the spec's tone.
- **Icon set is Phosphor as a substitution.** The spec doesn't specify; confirm or replace.
- **Fonts are loaded from Google Fonts CDN.** Fraunces + Inter Tight + JetBrains Mono are all SIL OFL — safe to self-host. `fonts/` is present but empty; download `.woff2` files for production.
- **Dark mode is not defined.** Spec doesn't mention it; punt to v2.
- **No marketing surface.** The spec describes the app only. If a marketing site is needed, a second UI kit will need its own pass.
