# Phase 0 — Project Bootstrap & Infrastructure

> **Source:** [`PLAN.md`](../PLAN.md) Phase 0
> **Design references:**
> - [`design/colors_and_type.css`](../design/colors_and_type.css) — CSS tokens (light + dark)
> - [`design/ui_kits/mobile/components/primitives.jsx`](../design/ui_kits/mobile/components/primitives.jsx) — `NS_LIGHT` / `NS_DARK` palettes, primitives
> - [`design/README.md`](../design/README.md) — voice, motion, elevation, iconography rules
> - [`design/uploads/spec.md`](../design/uploads/spec.md) — product spec v1.3
> - [`design/assets/logo-mark.svg`](../design/assets/logo-mark.svg) — square app mark used by sign-in + splash
> - [`design/preview/*.html`](../design/preview/) — visual reference for tokens

**Goal of Phase 0:** A runnable Flutter project that launches on iOS, Android, **and a dev-only web build**, shows a blank screen rendered with the NS design tokens, can read its Supabase URL/anon key from an environment config, is gated by `flutter analyze` + `flutter test` in CI, and ships signed iOS / Android release artifacts to TestFlight / Play Console **internal track** on every merge to `main`.

This phase ships **no product features** — every later phase depends on the foundation laid here being clean.

### Why a web target?

Primary development happens on **WSL2 (Ubuntu) on Windows**. The iOS Simulator is macOS-only, and the Android emulator on WSL2 is fragile (nested-virt + GPU passthrough). The Flutter web target gives the developer a one-command local run loop in a Windows-side Chrome browser — same Dart code, same theme, same Supabase client. Web is **never published** and is **not** a v1 product surface; treat it as a dev tool only.

Plugins that don't support web (`camera`, `google_mlkit_text_recognition`) are listed as dependencies but unused in Phase 0, so the web build will compile. Phase 3+ must guard any direct imports with `kIsWeb` and provide a stub or "unavailable on web" UI — that constraint is documented here so it's not a surprise later.

---

## 0. Prerequisites (verify before starting)

Run these checks first; do not proceed until each one passes.

| Check | Command | Expected |
|---|---|---|
| Flutter on PATH | `flutter --version` | Flutter ≥ 3.24, Dart ≥ 3.5 |
| iOS toolchain | `flutter doctor` | "iOS toolchain" all-green on macOS host (skip on Linux dev box; CI handles iOS build) |
| Android toolchain | `flutter doctor` | Android SDK 34, build-tools, cmdline-tools all green |
| Supabase CLI | `supabase --version` | ≥ 1.150. Install via `brew install supabase/tap/supabase` or the equivalent on the dev host. |
| Git remote | `git remote -v` | Origin set (CI needs a remote to push status to) |
| Working tree clean | `git status` | No uncommitted changes other than `PLAN.md` and the `plans/` dir |

If `flutter` is not installed: install via [`fvm`](https://fvm.app) so the version is pinned in-repo (`.fvmrc`).

---

## 1. Target directory layout (end of Phase 0)

```
nutristack/
├─ .github/
│  └─ workflows/
│     ├─ ci.yml                 # PR + main: analyze, test, web/android/ios debug builds
│     ├─ release-android.yml    # main only: signed AAB → Play Console internal track
│     └─ release-ios.yml        # main only: signed IPA → TestFlight
├─ .gitignore                   # extended for Flutter + secrets
├─ .fvmrc                       # pins Flutter version
├─ analysis_options.yaml        # flutter_lints + project rules
├─ pubspec.yaml                 # deps locked
├─ pubspec.lock
├─ lib/
│  ├─ main.dart                 # entry: load env, init Supabase, runApp
│  ├─ app.dart                  # MaterialApp.router shell
│  ├─ env.dart                  # const-from-dart-define wrapper
│  ├─ theme/
│  │  ├─ ns_colors.dart         # raw palette: NS_LIGHT, NS_DARK
│  │  ├─ ns_typography.dart     # TextTheme using Fraunces/Inter Tight/JetBrains Mono
│  │  ├─ ns_spacing.dart        # s1..s10 + radii constants
│  │  ├─ ns_shadows.dart        # BoxShadow lists for shadow-1..4 + FAB
│  │  ├─ ns_theme.dart          # ThemeData light + dark, exposes NSTheme.of(context)
│  │  └─ ns_tokens.dart         # ThemeExtension<NSTokens> — semantic color access
│  └─ data/
│     └─ supabase_client.dart   # initSupabase() + global accessor
├─ assets/
│  ├─ logo/
│  │  └─ logo-mark.svg          # copied from design/assets
│  └─ fonts/
│     ├─ Fraunces-VariableFont_SOFT,WONK,opsz,wght.ttf
│     ├─ InterTight-VariableFont_wght.ttf
│     ├─ InterTight-Italic-VariableFont_wght.ttf
│     └─ JetBrainsMono-VariableFont_wght.ttf
├─ test/
│  ├─ theme/
│  │  └─ ns_theme_test.dart     # smoke-tests token wiring
│  └─ widget_test.dart          # default flutter test, adapted
├─ ios/                          # generated, then patched (Info.plist, Podfile)
├─ android/                      # generated, then patched (build.gradle, manifest)
├─ web/                          # generated; index.html + manifest.json patched for paper-50 background
├─ design/                       # untouched
└─ supabase/
   ├─ config.toml                # `supabase init` output
   └─ .gitignore                 # ignore local DB volumes
```

Anything not listed must not be created in Phase 0. No screens, no models, no repository code.

---

## 2. Step-by-step plan

### Step 1 — Initialize the Flutter project in-place

The repo currently contains only `design/`, `PLAN.md`, and `plans/`. Create the Flutter scaffolding **without** clobbering them.

```bash
flutter create \
  --org com.nutristack \
  --project-name nutristack \
  --platforms ios,android,web \
  --description "NutriStack — nutrition tracking" \
  .
```

`web` is included so WSL development can run via `flutter run -d chrome` (or `-d web-server` — see Step 7.5). It is a dev-only target; release pipelines build only iOS and Android.

Then:
- Inspect the new tree. If any of `design/`, `PLAN.md`, `plans/` were touched, restore from `git`. They must remain unchanged.
- **Append** Flutter's standard ignores to `.gitignore` (do not overwrite if one exists). Add explicit lines for `.env`, `.env.*`, `.fvm/flutter_sdk`, and `coverage/`.
- Commit: `chore(bootstrap): flutter create scaffold`.

### Step 2 — Pin the Flutter version

Create `.fvmrc`:

```json
{ "flutter": "3.24.5" }
```

Reason: CI must use the same SDK as the developer. If 3.24.5 is unavailable, use the latest 3.24.x stable and document the version in the commit.

### Step 3 — `pubspec.yaml`

Replace the generated `dependencies` and `dev_dependencies` blocks with the set below. Exact versions are chosen to be the latest stable as of April 2026 — if any one fails to resolve, bump to the nearest published stable and note the change in the PR description.

```yaml
name: nutristack
description: NutriStack — nutrition tracking
publish_to: none
version: 0.1.0+1

environment:
  sdk: ">=3.5.0 <4.0.0"
  flutter: ">=3.24.0"

dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.8

  # Backend
  supabase_flutter: ^2.5.0

  # Auth
  google_sign_in: ^6.2.1

  # State + routing
  flutter_riverpod: ^2.5.1
  go_router: ^14.2.0

  # Camera + OCR (declared in Phase 0 so Pods/Gradle resolve once;
  # actual use lands in Phase 3)
  camera: ^0.11.0
  google_mlkit_text_recognition: ^0.13.0

  # Icons — Phosphor (matches design system; see design/README.md §Iconography)
  phosphor_flutter: ^2.1.0

  # Misc
  flutter_svg: ^2.0.10
  intl: ^0.19.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^4.0.0
  build_runner: ^2.4.11
  flutter_native_splash: ^2.4.0

flutter:
  uses-material-design: true

  assets:
    - assets/logo/

  fonts:
    - family: Fraunces
      fonts:
        - asset: assets/fonts/Fraunces-VariableFont_SOFT,WONK,opsz,wght.ttf
    - family: InterTight
      fonts:
        - asset: assets/fonts/InterTight-VariableFont_wght.ttf
        - asset: assets/fonts/InterTight-Italic-VariableFont_wght.ttf
          style: italic
    - family: JetBrainsMono
      fonts:
        - asset: assets/fonts/JetBrainsMono-VariableFont_wght.ttf
```

After writing, run `flutter pub get` and commit `pubspec.lock`.

### Step 4 — Bundle fonts and the logo mark

The spec is explicit (PLAN.md §0.2 last bullet): bundle font files locally, do not load from CDN.

1. Create `assets/fonts/` and `assets/logo/`.
2. Download the variable-font `.ttf` files from the official Google Fonts repos. Filenames given in the `pubspec.yaml` block above are the canonical ones from the Google Fonts releases — match them exactly so `pubspec.yaml` resolves.
   - Fraunces: https://github.com/googlefonts/fraunces (releases tab → latest → `fonts/variable/`)
   - Inter Tight: https://github.com/itfoundry/Inter (`Inter+Tight` family; files in `fonts/var/`)
   - JetBrains Mono: https://github.com/JetBrains/JetBrainsMono (releases → `fonts/variable/`)
3. Confirm the `OFL.txt` license file is committed alongside each font family (App Store + Play Store expect attribution).
4. Copy `design/assets/logo-mark.svg` → `assets/logo/logo-mark.svg`. Do not move; the design folder is the source of truth.

### Step 5 — Translate design tokens into Dart

Implement five files under `lib/theme/`. Token names map 1:1 to `NS_LIGHT` / `NS_DARK` keys from `primitives.jsx`.

#### 5a. `lib/theme/ns_colors.dart`

A plain `class NSColors` (or top-level `const`s) that holds the raw palette in two `NSPalette` records — light and dark. Source values from `primitives.jsx` lines 6–46 (already verified to match `colors_and_type.css`). Include:

- Paper 50/100/200/300
- Ink 900/700/500/300
- Moss 900/700/500/300/100/50
- Ember 700/500/300/100
- Macro: protein, carbs, fats, fiber
- Surface, surfaceMuted, fgOnBrand
- Semantic: ok, warn, err
- Chip foreground/background pairs for protein/carbs/fats/fiber (the JSX has hand-tuned pairs that don't derive cleanly from the macro hex — copy them verbatim).

Implementation note: use `Color(0xFFXXXXXX)` literals. No string parsing. Group into `class NSPalette` so light and dark share the same shape.

#### 5b. `lib/theme/ns_tokens.dart`

A `class NSTokens extends ThemeExtension<NSTokens>`. This is the **idiomatic Flutter way** to expose the semantic palette through `Theme.of(context).extension<NSTokens>()` so widgets stay theme-aware without a global mutable singleton.

Fields (one per semantic token in `colors_and_type.css` §"semantic role tokens"):

```
bg, bgElevated, bgSunken, bgInverse,
surface, surfaceMuted,
fg1, fg2, fg3, fg4, fgOnBrand, fgOnEmber,
border, borderStrong, borderBrand,
brand, brandHover, brandSoft,
accent, accentHover, accentSoft,
focusRing,
ok, warn, err, info,
macroProtein, macroCarbs, macroFats, macroFiber,
chipProteinBg, chipProteinFg,
chipCarbsBg,   chipCarbsFg,
chipFatsBg,    chipFatsFg,
chipFiberBg,   chipFiberFg,
```

Implement `copyWith` and `lerp` (return `this` for `lerp` is acceptable in v1 — token interpolation is not a v1 requirement).

Provide two factories: `NSTokens.light()` and `NSTokens.dark()` that build from `NSPalette`.

Add a tiny extension for ergonomic access:

```dart
extension NSTokensX on BuildContext {
  NSTokens get ns => Theme.of(this).extension<NSTokens>()!;
}
```

So a widget reads `context.ns.brand` rather than `Theme.of(context).extension<NSTokens>()!.brand`.

#### 5c. `lib/theme/ns_typography.dart`

Build a `TextTheme` for both modes. Mappings to Material text styles:

| NS scale (CSS var) | Size / line-height | Family | Maps to Material |
|---|---|---|---|
| display | 40 / 1.05 | Fraunces 500, `opsz` 144, ls -0.02em | `displayLarge` |
| h1 | 30 / 1.15 | Fraunces 500, `opsz` 72, ls -0.015em | `displayMedium` |
| h2 | 22 / 1.25 | InterTight 600, ls -0.01em | `headlineMedium` |
| h3 | 18 / 1.30 | InterTight 600 | `titleLarge` |
| body | 16 / 1.45 | InterTight 400 | `bodyLarge` |
| body-sm | 14 / 1.4 | InterTight 400 | `bodyMedium` |
| caption | 12 / 1.35 | InterTight 400, ls 0.01em | `bodySmall` |
| micro | 11 / 1.3 | InterTight 600 (eyebrow uses 0.14em ls + uppercase) | `labelSmall` |
| metric-xl | 48 / 1.0 | JetBrainsMono 500, ls -0.02em, **tabular figures** | (custom — see below) |
| metric-l | 28 / 1.1 | JetBrainsMono 500, **tabular figures** | (custom) |
| metric-m | 20 / 1.2 | JetBrainsMono 500, **tabular figures** | (custom) |

Material's text theme has 13 named slots; the three metric styles don't map cleanly. Expose them as `NSTokens.metricXl / metricL / metricM` (TextStyle fields on the ThemeExtension), so they sit alongside the colors and pick up theme switching for free.

**Tabular figures rule:** `fontFeatures: const [FontFeature.tabularFigures()]` on every metric style. Required by PLAN.md §0.2 and design/README.md §"Type".

**Variable-font axis values:** Fraunces and Inter Tight are variable. Pass `fontVariations` for `opsz` (Fraunces) and `wght` (both) so the renderer hits the right master. Example for the display style:

```dart
const TextStyle(
  fontFamily: 'Fraunces',
  fontSize: 40,
  height: 1.05,
  letterSpacing: -0.80, // -0.02em * 40
  fontVariations: [FontVariation('opsz', 144), FontVariation('wght', 500)],
)
```

Eyebrow is a *text style*, not a separate font — encode it as a `TextStyle` exposed on `NSTokens.eyebrow` (uppercase is applied by the widget via `.toUpperCase()`; `TextStyle` has no built-in transform).

#### 5d. `lib/theme/ns_spacing.dart`

Plain `abstract final class NSSpace { static const s1 = 4.0; ... s10 = 72.0; }` and similar `NSRadius { xs = 4.0; sm = 8.0; md = 12.0; lg = 18.0; xl = 28.0; pill = 999.0; }`. No `ThemeExtension` needed — these don't change between modes.

#### 5e. `lib/theme/ns_shadows.dart`

Each CSS shadow is a list of `BoxShadow`s (one per CSS layer). Translate the `rgba(28,42,34,…)` warm-ink tints faithfully — these are NOT pure black. Translate `0 1px 0 rgba(28,42,34,.04), 0 1px 2px rgba(28,42,34,.05)` as two `BoxShadow` entries with `offset`, `blurRadius`, `spreadRadius`, and `color`.

Provide:

```dart
abstract final class NSShadows {
  static const List<BoxShadow> level1Light = [...];
  static const List<BoxShadow> level2Light = [...];
  static const List<BoxShadow> level3Light = [...];
  static const List<BoxShadow> level4Light = [...];
  static const List<BoxShadow> fabLight = [...];
  // and dark-mode equivalents
}
```

The "inner hairline" (`inset 0 0 0 1px rgba(28,42,34,.06)`) does not have a direct Flutter analogue — Flutter `BoxShadow` does not support `inset`. Implement the hairline with a `Border.all(width: 1, color: ...)` on the relevant container instead; expose the color as `NSTokens.hairline`. Document this in a single-line comment in the file.

#### 5f. `lib/theme/ns_theme.dart`

```dart
class NSTheme {
  static ThemeData light() => _build(NSTokens.light());
  static ThemeData dark()  => _build(NSTokens.dark());

  static ThemeData _build(NSTokens t) {
    return ThemeData(
      useMaterial3: true,
      brightness: t == NSTokens.dark() ? Brightness.dark : Brightness.light, // pass explicitly
      scaffoldBackgroundColor: t.bg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: t.brand,
        brightness: …,
      ).copyWith(
        primary: t.brand,
        secondary: t.accent,
        surface: t.surface,
        error: t.err,
      ),
      textTheme: NSTypography.textTheme(t),
      extensions: [t],
      // Disable Material's ripple in favor of NS press states (Phase 8 will polish)
    );
  }
}
```

### Step 6 — Wire `main.dart` and `app.dart`

`lib/env.dart`:

```dart
abstract final class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static void assertConfigured() {
    assert(supabaseUrl.isNotEmpty, 'SUPABASE_URL not provided');
    assert(supabaseAnonKey.isNotEmpty, 'SUPABASE_ANON_KEY not provided');
  }
}
```

Reason for `--dart-define` over `flutter_dotenv`: secrets stay out of the git tree and out of the bundled assets; CI passes them as build args; local dev uses `--dart-define-from-file=.env.json` (which is `.gitignore`d). No third-party package required.

`lib/data/supabase_client.dart`:

```dart
Future<void> initSupabase() async {
  await Supabase.initialize(
    url: Env.supabaseUrl,
    anonKey: Env.supabaseAnonKey,
    debug: kDebugMode,
  );
}

SupabaseClient get supabase => Supabase.instance.client;
```

`lib/main.dart`:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Env.assertConfigured();
  await initSupabase();
  runApp(const ProviderScope(child: NutriStackApp()));
}
```

`lib/app.dart` — minimal `MaterialApp` (no `MaterialApp.router` yet; routing arrives in Phase 7). Phase 0's UI is one screen:

```dart
class NutriStackApp extends StatelessWidget {
  const NutriStackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NutriStack',
      theme: NSTheme.light(),
      darkTheme: NSTheme.dark(),
      themeMode: ThemeMode.system,
      home: const _BootstrapHome(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class _BootstrapHome extends StatelessWidget {
  const _BootstrapHome();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Background is theme-driven (paper-50 light, paper-50 dark token).
      backgroundColor: context.ns.bg,
      body: const SizedBox.expand(),
    );
  }
}
```

This satisfies the deliverable: "App launches, shows a blank screen with correct theme, connects to Supabase."

### Step 7 — Supabase project setup

This step has both a **cloud** action (manual, performed by the developer in the Supabase dashboard) and a **local** action (committed to the repo).

#### 7a. Create the cloud project

Performed manually by the human:

1. Create a Supabase project named `nutristack` in the desired region.
2. **Authentication → Providers → Google:** enable. Configure OAuth client ID + secret from a Google Cloud project. Note the Supabase callback URL (`https://<project-ref>.supabase.co/auth/v1/callback`) — Google's OAuth client must list it as an authorized redirect URI.
3. Copy `URL` and `anon` key from `Project Settings → API`. Service-role key stays out of the mobile app forever.

Document the project ref in the PR description but **do not commit it**.

#### 7b. Local Supabase config

Run `supabase init` at the repo root. This creates `supabase/config.toml`. Commit it. Add `supabase/.gitignore` to ignore local DB volumes (`*.db`, `volumes/`).

The local Supabase stack is not started in Phase 0 — Phase 1 will run migrations against it. Phase 0 only ensures the directory and config exist so future migrations have a home.

#### 7c. Environment file template

Create `.env.json.example` (committed):

```json
{
  "SUPABASE_URL": "https://your-project-ref.supabase.co",
  "SUPABASE_ANON_KEY": "eyJ..."
}
```

Add `.env.json` to `.gitignore`. Document in the PR / CONTRIBUTING note that local dev runs `flutter run --dart-define-from-file=.env.json`.

### Step 7.5 — WSL local dev loop (web target)

The primary inner loop for the WSL developer is **`flutter run -d web-server` → Windows-side Chrome**. This avoids the WSL2 Android emulator's GPU-passthrough quirks and works without a Mac.

#### 7.5a. One-time WSL setup

Verify Chrome is reachable from Flutter. Two options — pick whichever the developer prefers:

| Option | Setup | Trade-off |
|---|---|---|
| **WSLg + Linux Chrome** | `sudo apt install google-chrome-stable`. `flutter run -d chrome` launches it through WSLg (Windows 11 default). | Closest to a normal `flutter run`. Hot reload, DevTools attached automatically. |
| **`web-server` + Windows Chrome** | `flutter run -d web-server --web-port=8080 --web-hostname=0.0.0.0`. Open `http://localhost:8080` in Windows Chrome. | No Linux GUI dep. Hot reload still works via the dev server. **Recommended default.** |

Run `flutter devices` to confirm `Chrome` and/or `Web Server` appear.

#### 7.5b. Patch `web/index.html`

Default Flutter web shows a white background until the first paint, mirroring the native splash issue from Step 9.5. Edit `web/index.html`:

```html
<style>
  html, body { background: #FBF8F3; margin: 0; }
  @media (prefers-color-scheme: dark) {
    html, body { background: #141916; }
  }
</style>
```

Set `<title>NutriStack</title>` and update `web/manifest.json`'s `background_color` / `theme_color` to `#FBF8F3`.

#### 7.5c. Add a Make-like dev shortcut

Create `scripts/dev-web.sh` (committed, executable):

```bash
#!/usr/bin/env bash
set -euo pipefail
exec flutter run \
  -d web-server \
  --web-port=8080 \
  --web-hostname=0.0.0.0 \
  --dart-define-from-file=.env.json
```

This is the canonical WSL inner-loop command. The CI pipeline never invokes it — the script is purely for human ergonomics.

#### 7.5d. Platform-parity rule for future phases

Document this constraint in the Phase 0 PR description so Phase 3+ inherits it:

> **Web is a dev convenience target.** Code that touches `camera`, `google_mlkit_text_recognition`, or any plugin without web support must be guarded with `kIsWeb` and provide either a stub or an "unavailable on web" UI. The web build must never be broken on `main`.

No code-level guards are required in Phase 0 because no plugin-restricted code is written yet.

### Step 8 — Platform configuration

#### 8a. iOS (`ios/Runner/Info.plist`)

Add **only** what Phase 0 needs to build successfully. Camera/photo permission strings land in Phase 3 — adding them here is fine and avoids a later xcconfig touch:

```xml
<key>NSCameraUsageDescription</key>
<string>NutriStack uses the camera to scan nutrition labels.</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>NutriStack does not access your photos.</string>
```

Set deployment target to **iOS 15.5** in `ios/Podfile` (`platform :ios, '15.5'`) and in the Xcode project's `IPHONEOS_DEPLOYMENT_TARGET` build setting. (15.5 is required by `google_mlkit_text_recognition` 0.13's transitive dependencies; confirmed during planning.)

#### 8b. Android (`android/app/build.gradle`)

```groovy
defaultConfig {
    applicationId "com.nutristack.app"
    minSdkVersion 26       // PLAN.md §0.1
    targetSdkVersion 34
    compileSdkVersion 34
}
```

`android/app/src/main/AndroidManifest.xml` — add the camera permission entry (Phase 3 will need it; declaring it now avoids a follow-up):

```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-feature android:name="android.hardware.camera" android:required="false" />
```

#### 8c. Smoke build

```bash
flutter pub get
flutter analyze
flutter test
flutter build web --dart-define-from-file=.env.json
flutter build apk --debug --dart-define-from-file=.env.json
flutter build ios --no-codesign --dart-define-from-file=.env.json     # macOS only — skip on WSL
```

All commands available on the developer's host must succeed before Step 9. iOS will be exercised in CI on a `macos-14` runner; the WSL developer is not expected to build iOS locally.

### Step 9 — Linting and analyzer config

Replace the generated `analysis_options.yaml` with:

```yaml
include: package:flutter_lints/flutter.yaml

analyzer:
  language:
    strict-casts: true
    strict-inference: true
    strict-raw-types: true
  errors:
    invalid_annotation_target: ignore
  exclude:
    - "**/*.g.dart"
    - "**/*.freezed.dart"

linter:
  rules:
    prefer_const_constructors: true
    prefer_const_literals_to_create_immutables: true
    avoid_print: true
    sort_constructors_first: true
    use_super_parameters: true
    unawaited_futures: true
    require_trailing_commas: true
```

`flutter analyze` must exit with no warnings.

### Step 9.5 — Native splash on `paper-50`

Default Flutter launch shows a flash of pure white before the first frame, which clashes with `paper-50` (`#FBF8F3`). Configure `flutter_native_splash` to render the app background through launch.

Append to `pubspec.yaml`:

```yaml
flutter_native_splash:
  color: "#FBF8F3"        # paper-50 light
  color_dark: "#141916"   # paper-50 dark
  android_12:
    color: "#FBF8F3"
    color_dark: "#141916"
  ios_content_mode: center
```

Then run `dart run flutter_native_splash:create`. Commit the generated platform files. The full logo-mark splash lands in Phase 9.4 — Phase 0 only neutralizes the white flash.

### Step 10 — Pre-commit hook (optional but recommended)

Install [`lefthook`](https://lefthook.dev) or use a plain `.git/hooks/pre-commit` shim that runs:

```
dart format --set-exit-if-changed .
flutter analyze
```

Document the install command in the PR description. The hook is not committed-by-default-ran; CI is the enforcement mechanism. Pre-commit is convenience.

### Step 11 — CI/CD pipelines

Three workflows. Names match the file paths in §1.

| Workflow | Trigger | What it produces |
|---|---|---|
| `ci.yml` | every PR + push to `main` | Lint, tests, debug builds for web + Android + iOS. **Gate** for merging. |
| `release-android.yml` | push to `main` | Signed AAB uploaded to Play Console **internal track**. |
| `release-ios.yml` | push to `main` | Signed IPA uploaded to **TestFlight** (internal testers). |

Both release workflows run **after** `ci.yml` succeeds (chained via `workflow_run`) so unstable code never ships.

#### 11a. `.github/workflows/ci.yml`

```yaml
name: ci

on:
  push:
    branches: [main]
  pull_request:

env:
  FLUTTER_VERSION: 3.24.5

jobs:
  analyze-test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: ${{ env.FLUTTER_VERSION }}
          channel: stable
          cache: true
      - run: flutter pub get
      - run: dart format --set-exit-if-changed .
      - run: flutter analyze
      - run: flutter test --coverage

  web-build:
    needs: analyze-test
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with: { flutter-version: "${{ env.FLUTTER_VERSION }}", channel: stable, cache: true }
      - run: flutter pub get
      - run: |
          flutter build web --release \
            --dart-define=SUPABASE_URL=https://stub.supabase.co \
            --dart-define=SUPABASE_ANON_KEY=stub
      # No artifact upload — web is dev-only. Build runs purely as a parity gate.

  android-build:
    needs: analyze-test
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-java@v4
        with: { distribution: temurin, java-version: "17" }
      - uses: subosito/flutter-action@v2
        with: { flutter-version: "${{ env.FLUTTER_VERSION }}", channel: stable, cache: true }
      - run: flutter pub get
      - run: |
          flutter build apk --debug \
            --dart-define=SUPABASE_URL=https://stub.supabase.co \
            --dart-define=SUPABASE_ANON_KEY=stub

  ios-build:
    needs: analyze-test
    runs-on: macos-14
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with: { flutter-version: "${{ env.FLUTTER_VERSION }}", channel: stable, cache: true }
      - run: flutter pub get
      - run: |
          flutter build ios --no-codesign --debug \
            --dart-define=SUPABASE_URL=https://stub.supabase.co \
            --dart-define=SUPABASE_ANON_KEY=stub
```

Stub `--dart-define` values keep `Env.assertConfigured()` happy without exposing real Supabase credentials to PR builds (forks could otherwise read them via workflow logs).

#### 11b. `.github/workflows/release-android.yml`

```yaml
name: release-android

on:
  workflow_run:
    workflows: ["ci"]
    branches: [main]
    types: [completed]

jobs:
  release:
    if: ${{ github.event.workflow_run.conclusion == 'success' }}
    runs-on: ubuntu-latest
    environment: production-android   # gates secrets behind environment protection
    steps:
      - uses: actions/checkout@v4
        with: { ref: ${{ github.event.workflow_run.head_sha }} }
      - uses: actions/setup-java@v4
        with: { distribution: temurin, java-version: "17" }
      - uses: subosito/flutter-action@v2
        with: { flutter-version: "3.24.5", channel: stable, cache: true }

      - name: Decode upload keystore
        run: |
          echo "${{ secrets.ANDROID_KEYSTORE_BASE64 }}" | base64 -d > android/app/upload-keystore.jks

      - name: Write key.properties
        run: |
          cat > android/key.properties <<EOF
          storeFile=upload-keystore.jks
          storePassword=${{ secrets.ANDROID_KEYSTORE_PASSWORD }}
          keyAlias=${{ secrets.ANDROID_KEY_ALIAS }}
          keyPassword=${{ secrets.ANDROID_KEY_PASSWORD }}
          EOF

      - run: flutter pub get

      - name: Build signed AAB
        run: |
          flutter build appbundle --release \
            --build-number=${{ github.run_number }} \
            --dart-define=SUPABASE_URL=${{ secrets.SUPABASE_URL }} \
            --dart-define=SUPABASE_ANON_KEY=${{ secrets.SUPABASE_ANON_KEY }}

      - name: Upload to Play Console (internal track)
        uses: r0adkll/upload-google-play@v1
        with:
          serviceAccountJsonPlainText: ${{ secrets.PLAY_SERVICE_ACCOUNT_JSON }}
          packageName: com.nutristack.app
          releaseFiles: build/app/outputs/bundle/release/app-release.aab
          track: internal
          status: completed
```

Required `android/app/build.gradle` patch to honor `key.properties` (apply during Step 8b):

```groovy
def keystoreProperties = new Properties()
def keystorePropertiesFile = rootProject.file('key.properties')
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
}

android {
    signingConfigs {
        release {
            keyAlias = keystoreProperties['keyAlias']
            keyPassword = keystoreProperties['keyPassword']
            storeFile = keystoreProperties['storeFile'] ? file(keystoreProperties['storeFile']) : null
            storePassword = keystoreProperties['storePassword']
        }
    }
    buildTypes {
        release {
            signingConfig = keystorePropertiesFile.exists() ? signingConfigs.release : signingConfigs.debug
        }
    }
}
```

Falling back to debug-signing when `key.properties` is missing keeps the local + PR-CI debug build green.

#### 11c. `.github/workflows/release-ios.yml`

```yaml
name: release-ios

on:
  workflow_run:
    workflows: ["ci"]
    branches: [main]
    types: [completed]

jobs:
  release:
    if: ${{ github.event.workflow_run.conclusion == 'success' }}
    runs-on: macos-14
    environment: production-ios
    steps:
      - uses: actions/checkout@v4
        with: { ref: ${{ github.event.workflow_run.head_sha }} }
      - uses: subosito/flutter-action@v2
        with: { flutter-version: "3.24.5", channel: stable, cache: true }

      - name: Install signing assets
        env:
          DIST_CERT_P12_BASE64:    ${{ secrets.IOS_DIST_CERT_P12_BASE64 }}
          DIST_CERT_PASSWORD:      ${{ secrets.IOS_DIST_CERT_PASSWORD }}
          PROVISIONING_PROFILE_B64: ${{ secrets.IOS_PROVISIONING_PROFILE_BASE64 }}
          KEYCHAIN_PASSWORD:       ${{ secrets.IOS_KEYCHAIN_PASSWORD }}
        run: |
          # Create a temp keychain and import the distribution cert.
          security create-keychain -p "$KEYCHAIN_PASSWORD" build.keychain
          security default-keychain -s build.keychain
          security unlock-keychain -p "$KEYCHAIN_PASSWORD" build.keychain
          security set-keychain-settings -lut 21600 build.keychain
          echo "$DIST_CERT_P12_BASE64" | base64 -d > /tmp/dist.p12
          security import /tmp/dist.p12 -k build.keychain -P "$DIST_CERT_PASSWORD" -T /usr/bin/codesign
          security set-key-partition-list -S apple-tool:,apple: -s -k "$KEYCHAIN_PASSWORD" build.keychain

          # Install the provisioning profile.
          mkdir -p ~/Library/MobileDevice/Provisioning\ Profiles
          echo "$PROVISIONING_PROFILE_B64" | base64 -d > ~/Library/MobileDevice/Provisioning\ Profiles/nutristack.mobileprovision

      - run: flutter pub get

      - name: Build signed IPA
        run: |
          flutter build ipa --release \
            --build-number=${{ github.run_number }} \
            --export-options-plist=ios/ExportOptions.plist \
            --dart-define=SUPABASE_URL=${{ secrets.SUPABASE_URL }} \
            --dart-define=SUPABASE_ANON_KEY=${{ secrets.SUPABASE_ANON_KEY }}

      - name: Upload to TestFlight
        env:
          API_KEY_ID:     ${{ secrets.APP_STORE_CONNECT_API_KEY_ID }}
          API_ISSUER_ID:  ${{ secrets.APP_STORE_CONNECT_API_ISSUER_ID }}
          API_KEY_BASE64: ${{ secrets.APP_STORE_CONNECT_API_KEY_BASE64 }}
        run: |
          mkdir -p ~/.appstoreconnect/private_keys
          echo "$API_KEY_BASE64" | base64 -d > ~/.appstoreconnect/private_keys/AuthKey_${API_KEY_ID}.p8
          xcrun altool --upload-app \
            --type ios \
            --file build/ios/ipa/nutristack.ipa \
            --apiKey "$API_KEY_ID" \
            --apiIssuer "$API_ISSUER_ID"
```

Commit `ios/ExportOptions.plist` with `method=app-store`, the team ID, and the bundle id `com.nutristack`. The provisioning profile referenced must be an **App Store distribution** profile, not Ad Hoc.

#### 11d. Versioning

- **Marketing version** (`pubspec.yaml` `version: X.Y.Z+B`) is hand-bumped per release. Phase 0 ships `0.1.0+1`.
- **Build number** is overridden by `--build-number=${{ github.run_number }}` so every merge gets a monotonically increasing build, which both Play and App Store require. The `+B` in `pubspec.yaml` is just a fallback for local builds.
- No automatic semver bump in Phase 0. A future routine could open a "bump version" PR after each TestFlight beta cycle — out of scope here.

#### 11e. Branch protection on `main`

(Configured in GitHub UI, not code — call this out in the PR description so the human applies it post-merge.)

- Require `ci.yml` to pass before merge.
- Require linear history (squash or rebase merges only) so `github.run_number` correlates 1:1 with build numbers.
- Restrict pushes — PRs only.

### Step 12 — Verification

Final acceptance gate before opening the Phase 0 PR:

- [ ] `flutter analyze` → 0 issues
- [ ] `flutter test` → all green (including the smoke test from Step 13 below)
- [ ] `scripts/dev-web.sh` from a WSL shell → Windows Chrome at `http://localhost:8080` shows blank `paper-50` background, no console errors
- [ ] Toggling Windows light/dark mode → web background switches to dark `paper-50` (`#141916`) on browser refresh
- [ ] (CI handles native parity) `ci.yml` green on the PR — proves web build, Android debug build, and iOS no-codesign build all compile
- [ ] (Post-merge, on a clean throwaway branch merged to `main`) `release-android.yml` and `release-ios.yml` both green — proves signing assets and store credentials work end-to-end
- [ ] An internal-track Android build appears in Play Console
- [ ] A TestFlight build appears in App Store Connect (processing state is fine)
- [ ] No file under `design/` modified (`git diff main -- design/` is empty)

### Step 13 — Smoke test

Add `test/theme/ns_theme_test.dart`:

```dart
void main() {
  group('NSTokens', () {
    test('light palette resolves brand to moss-700', () {
      expect(NSTokens.light().brand, const Color(0xFF2F5B41));
    });
    test('dark palette resolves brand to lifted moss', () {
      expect(NSTokens.dark().brand, const Color(0xFF8BB79A));
    });
    test('chip protein pair uses hand-tuned values', () {
      final t = NSTokens.light();
      expect(t.chipProteinBg, const Color(0xFFF4DCD4));
      expect(t.chipProteinFg, const Color(0xFF7A2F1E));
    });
  });

  testWidgets('Theme.extensions<NSTokens> resolves on a built tree', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: NSTheme.light(),
      home: Builder(builder: (ctx) {
        expect(ctx.ns.brand, const Color(0xFF2F5B41));
        return const SizedBox();
      }),
    ));
  });
}
```

The default `widget_test.dart` from `flutter create` should be deleted or replaced — it tests a counter that doesn't exist.

---

## 3. Acceptance criteria (Phase 0 deliverable)

Restating PLAN.md §0:

> **Deliverable:** App launches, shows a blank screen with correct theme, connects to Supabase.

Extended for this plan to cover the dev loop and release pipeline:

1. The smoke test in Step 13 passes.
2. **WSL → Chrome** runs the app and renders the correct `bg` color in both light and dark mode.
3. **Native parity** is proven by CI: web, Android (debug), and iOS (no-codesign) all compile on every PR.
4. `Supabase.instance.client` is reachable from any widget without throwing (the connection is "configured," not "authenticated" — auth lands in Phase 1).
5. `ci.yml` is green on a fresh PR from a clean branch.
6. Merging to `main` produces a signed Android AAB on Play Console internal track and a signed iOS build in TestFlight, both reachable by a tester device.

---

## 4. Out of scope for Phase 0

Reject scope-creep that touches any of these. They belong to later phases:

| Tempted to add | Belongs to |
|---|---|
| Sign-in screen | Phase 1.5 |
| `profiles` / `user_settings` tables, RLS, triggers | Phase 1.1–1.3 |
| `Card` / `Chip` / `Field` widget translations | Phase 2 (when first consumed) |
| `Ring` widget | Phase 6 |
| Bottom tab bar, FAB, routing | Phase 7 |
| Phosphor icon *usage* (the `phosphor_flutter` dep is added in Step 3, but no icons are rendered in Phase 0) | Phase 7 (or wherever first icon lands) |
| Seeded fixture data | Phase 2+ |
| Dark-mode toggle in UI | Phase 6 (header) / Phase 8 (settings) |
| Web parity for camera / OCR / native plugins | Never — web is dev-only. Phase 3+ guards with `kIsWeb`. |
| Public-track Play Store / App Store releases | Phase 9 (launch prep). Phase 0 ships only to internal tester groups. |
| Auto-bump of `pubspec.yaml` marketing version | Out of v1; build number alone is auto-incremented. |

Phase 0's job is the foundation. Resist building anything that won't be exercised by the deliverable test.

---

## 5. Resolved decisions

The original outstanding questions were resolved with the human before implementation. Recorded here so future phases inherit the same context.

1. **State management library — Riverpod.** `flutter_riverpod` ^2.5.1 is the project standard. Provider is not used. Locked in `pubspec.yaml` Step 3.

2. **Bundle identifier — confirmed.** iOS uses org `com.nutristack` (bundle id `com.nutristack`); Android uses application id `com.nutristack.app`. These are the canonical store identities; do not change them later.

3. **iOS deployment target — 15.5.** Reflects the `google_mlkit_text_recognition` 0.13 transitive minimum. Set in `ios/Podfile` and the Xcode project's `IPHONEOS_DEPLOYMENT_TARGET`. PLAN.md §0.1's "iOS 15+" is satisfied.

4. **Flutter version — 3.24.5.** Pinned via `.fvmrc`, mirrored in `.github/workflows/ci.yml`'s `FLUTTER_VERSION` env, and matched in the `pubspec.yaml` `environment.flutter` constraint. Bump these three together when the version moves.

5. **Supabase — one project, branching for dev/preview/prod.** A single Supabase project hosts all environments via Supabase branches. The local CLI (`supabase init`) lives in `supabase/` and points to whichever branch the developer has linked. No second cloud project is created for prod at GA; the production branch is promoted on the existing project.

6. **Google OAuth — created by human before Phase 1.** The Google Cloud OAuth 2.0 web client (for Supabase), iOS client, and Android client will be provisioned outside this repo and the IDs handed off when Phase 1 §1.4 begins. Phase 0 does not need them.

7. **Icon set — `phosphor_flutter`.** Added to `pubspec.yaml` in Step 3 at `^2.1.0`. No icons are rendered in Phase 0, but the dependency is locked so Phase 2+ can `import 'package:phosphor_flutter/phosphor_flutter.dart'` without a follow-up `pub get`.

8. **Splash on `paper-50` — included in Phase 0.** `flutter_native_splash` is added as a dev_dependency in Step 3 and configured in the new Step 9.5 with `paper-50` light/dark colors. The full logo-mark splash still lands in Phase 9.4 — Phase 0 only neutralizes the white-flash launch.

9. **Spacing tokens — plain `static const`.** `NSSpace` and `NSRadius` remain `abstract final class`es with `static const double` fields. They are not `ThemeExtension`s. The design system has no per-mode spacing variant.

10. **Dark mode — `ThemeMode.system` in Phase 0.** Phase 0 ships OS-following dark mode. The dashboard header toggle (overrides for the session) lands in Phase 6 per PLAN.md §6.2. The persisted user preference lands in Phase 8 per §8.1.

---

## 6. CI/CD prerequisites — accounts, certs, and secrets

These are **human-only** setup tasks. They cannot be automated by an agentic coder, but the release workflows in §11b/§11c will fail until each item is in place. Track them as a separate sub-task list on the Phase 0 issue; the code in this plan can land first and the release workflows will simply skip (no green run) until secrets exist.

### 6a. External accounts and identities

| Item | Cost | Owner | Notes |
|---|---|---|---|
| Apple Developer Program enrollment | $99/yr | Human | Required to issue distribution certs and submit to TestFlight. Org or individual — pick before iOS bundle id is locked. |
| App Store Connect app record | — | Human | Create with bundle id `com.nutristack`. Reserve the app name "NutriStack." |
| iOS distribution certificate (.p12) | — | Human | Generated in Apple Developer portal. Export from Keychain Access with password. |
| iOS App Store provisioning profile | — | Human | Tied to the dist cert + bundle id. App Store distribution method (not Ad Hoc). |
| App Store Connect API key | — | Human | Keys → Generate. App Manager role. Download `.p8` once — cannot re-download. |
| Google Play Console developer account | $25 one-time | Human | Required for Play Console uploads. |
| Play Console app record | — | Human | Create with package name `com.nutristack.app`. Reserve "NutriStack." |
| Android upload keystore (.jks) | — | Human | Generate with `keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`. **Back this file up offline** — losing it means losing the ability to ship updates without resetting Play App Signing. |
| Play Console service account JSON | — | Human | Cloud Console → IAM → service account with **Service Account User** role on the project; Play Console → Users → invite the service account email and grant **Release manager** + **Manage testing**. Download the JSON. |

### 6b. GitHub repository configuration

In **Settings → Environments**, create two environments. Both should have **required reviewers** (the human's own account is fine) so an accidental merge to `main` cannot ship without one tap of approval.

- `production-android`
- `production-ios`

In **Settings → Secrets and variables → Actions**, populate:

| Scope | Secret | Source |
|---|---|---|
| Repo | `SUPABASE_URL` | Supabase project settings → API |
| Repo | `SUPABASE_ANON_KEY` | Supabase project settings → API |
| `production-android` env | `ANDROID_KEYSTORE_BASE64` | `base64 -w 0 upload-keystore.jks` |
| `production-android` env | `ANDROID_KEYSTORE_PASSWORD` | from keystore creation |
| `production-android` env | `ANDROID_KEY_ALIAS` | from keystore creation (e.g. `upload`) |
| `production-android` env | `ANDROID_KEY_PASSWORD` | from keystore creation |
| `production-android` env | `PLAY_SERVICE_ACCOUNT_JSON` | contents of the service account JSON file |
| `production-ios` env | `IOS_DIST_CERT_P12_BASE64` | `base64 -w 0 dist-cert.p12` |
| `production-ios` env | `IOS_DIST_CERT_PASSWORD` | from .p12 export |
| `production-ios` env | `IOS_PROVISIONING_PROFILE_BASE64` | `base64 -w 0 nutristack.mobileprovision` |
| `production-ios` env | `IOS_KEYCHAIN_PASSWORD` | any random string — used only inside the runner |
| `production-ios` env | `APP_STORE_CONNECT_API_KEY_ID` | from API key page |
| `production-ios` env | `APP_STORE_CONNECT_API_ISSUER_ID` | from API key page (org-level) |
| `production-ios` env | `APP_STORE_CONNECT_API_KEY_BASE64` | `base64 -w 0 AuthKey_XXXX.p8` |

### 6c. Branch protection (set in GitHub UI post-merge)

- Require `ci.yml` to pass before merge into `main`.
- Require linear history (squash or rebase only).
- Block direct pushes to `main`; PRs only.

These three settings, plus the two `production-*` environments with required reviewers, give the chain: **PR → CI green → reviewer approval to merge → `ci.yml` re-runs on `main` → release workflows trigger → environment reviewer approves the deploy → TestFlight/Play upload**. Two human approvals total per release.

---

## 7. Commit / PR strategy

Stack the work into reviewable commits, each independently green:

1. `chore(bootstrap): flutter create scaffold (ios/android/web)` — Step 1 + 2.
2. `chore(deps): pin pubspec, add fonts and logo` — Step 3 + 4.
3. `feat(theme): NS color, type, spacing, shadow tokens` — Step 5.
4. `feat(env): main, app shell, Supabase init` — Step 6.
5. `chore(supabase): init local config + env template` — Step 7.
6. `chore(dev): WSL web target — index.html, manifest, dev script` — Step 7.5.
7. `chore(platform): iOS 15.5 + Android minSdk 26 + signing scaffolding` — Step 8.
8. `chore(lint): analysis_options + pre-commit` — Step 9 + 10.
9. `chore(ux): native splash on paper-50` — Step 9.5.
10. `ci: analyze, test, web/android/ios debug builds` — Step 11a.
11. `ci: signed Android release → Play internal track` — Step 11b.
12. `ci: signed iOS release → TestFlight` — Step 11c.
13. `test(theme): NSTokens smoke test` — Step 13.

Open one PR titled `Phase 0: bootstrap & infrastructure`. Reference `PLAN.md` Phase 0 in the description, link this plan file, and call out the §6 CI/CD prerequisites the human must complete in parallel. Phase 1 begins on a fresh branch off `main` post-merge — but only after the first successful TestFlight + Play internal build proves the pipeline end-to-end.
