# NutriStack — Mobile UI Kit

A click-through prototype of the four primary tabs (Dashboard, Foods, Meals, Plans), a food-detail view, the meal builder, and a three-stage scan flow (aim → locked → review).

## Components
- `primitives.jsx` — `NS` tokens, `Icon`, `Button`, `Card`, `Chip`, `Field`, `Header`
- `BottomTabs.jsx` / `FAB`
- `Ring.jsx` — concentric calories + macro rings
- `Dashboard.jsx` — today's ring card + planned-slot list
- `FoodsList.jsx` — search + add-food bottom sheet
- `FoodDetail.jsx` — FDA-style nutrition panel
- `MealBuilder.jsx` — components with serving multipliers + live totals bar
- `PlansList.jsx`
- `Scanner.jsx` — camera view + review form
- `App.jsx` — state machine wiring it all together

Open `index.html` to run the prototype. Tap the ember FAB to trigger a scan; tap planned slots to check them off.

## Caveats
- This is a **pixel-proposal**, not a recreation — no Figma or Flutter codebase was provided. See the top-level README.
- The scan detection UI is mocked (a 900 ms → 700 ms timer). A real Flutter implementation would drive this from the ML Kit detector.
- No auth / sign-in screen yet — the spec specifies Google Sign-In only; add when the token flow matters for the design.
