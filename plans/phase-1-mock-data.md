# Phase 1 — Mock Auth & Seed Data

> **Source:** [`PLAN.md`](../PLAN.md) Phase 1
> **Predecessor:** [`plans/phase-0-bootstrap.md`](./phase-0-bootstrap.md)
> **Design references:**
> - [`design/uploads/spec.md`](../design/uploads/spec.md) — product spec v1.3 (logical schema in §4.4)
> - [`design/ui_kits/mobile/SignIn.jsx`](../design/ui_kits/mobile/SignIn.jsx) — sign-in screen reference

**Goal of Phase 1:** Tapping "Continue" produces a `MockSession` and lands the app on an empty Dashboard. `ProfileRepository` returns the seeded profile and user-settings rows. Sign-out returns to the sign-in screen. v1 has no real backend — the auth surface and seed data exist so future phases can build features against stable repository shapes.

A future phase replaces these mock implementations with an AWS-hosted backend. Phase 1 explicitly does **not** touch real auth, real persistence, account deletion, or row-level security — all deferred.

---

## 0. Prerequisites

- Phase 0 merged: design tokens, theme, splash, CI all in place.
- Working tree clean.

---

## 1. Files added

### `lib/data/auth/mock_session.dart`

```dart
class MockSession {
  const MockSession({
    required this.userId,
    required this.email,
    required this.displayName,
  });

  final String userId;       // matches Profile.authUid in profile.json
  final String email;
  final String displayName;
}
```

### `assets/mock_data/profile.json`

Seed data shaped to `Profile.fromJson`:

```json
{
  "id": 1,
  "auth_uid": "00000000-0000-0000-0000-000000000001",
  "google_sub": "mock-google-sub",
  "email": "demo@nutristack.app",
  "display_name": "Demo User",
  "first_name": "Demo",
  "last_name": "User",
  "locale": "en",
  "avatar_url": null,
  "created_at": "2026-04-26T00:00:00.000Z"
}
```

`MockSession.userId` and `profile.json#auth_uid` are the **single source of truth** for the demo identity. Keep them in sync.

### `assets/mock_data/user_settings.json`

Seed data shaped to `UserSettings.fromJson`. FDA-default daily targets:

```json
{
  "id": 1,
  "user_id": 1,
  "daily_target_calories": 2200,
  "daily_target_protein_g": 110,
  "daily_target_carbs_g": 275,
  "daily_target_fats_g": 73,
  "daily_target_fiber_g": 28,
  "daily_target_sodium_mg": 2300,
  "daily_target_cholesterol_mg": 300,
  "created_at": "2026-04-26T00:00:00.000Z",
  "updated_at": "2026-04-26T00:00:00.000Z"
}
```

### `lib/features/dashboard/empty_dashboard.dart`

Phase 1 placeholder Dashboard. A `Scaffold` with a centered "Sign out" `TextButton` that calls `authControllerProvider.notifier.signOut()`. The full Dashboard arrives in Phase 6.

---

## 2. Files modified

### `lib/data/auth/auth_repository.dart`

Owns a `StreamController<MockSession?>.broadcast()`. Public surface:

- `Future<MockSession> signIn()` — waits 250 ms (so the `SigningIn` state is visible on the sign-in screen), sets the demo session, emits it on the stream.
- `Future<void> signOut()` — clears the in-memory session and emits `null`.
- `Stream<MockSession?> authStateChanges()`
- `MockSession? get currentSession`

### `lib/data/auth/auth_controller.dart`

`AuthScreenState` sealed hierarchy is preserved: `Idle | SigningIn | SignedIn(MockSession) | AuthFailed(message)`. The build/listener structure is unchanged from the abstract design — listener writes `Idle()` on null and `SignedIn(session)` otherwise. `signIn()` collapses any failure to a single generic `AuthFailed('Sign-in failed. Please try again.')` — the mock layer has no realistic failure modes, but the code path stays alive so future repository implementations can surface real errors here.

### `lib/data/profile_repository.dart`

```dart
class ProfileRepository {
  ProfileRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;
  // loadString from assets/mock_data/*.json, decode, cache.
  Future<Profile> fetchCurrentProfile();
  Future<UserSettings> fetchCurrentUserSettings();
}

final profileRepositoryProvider =
    Provider<ProfileRepository>((_) => ProfileRepository());
```

Constructor-inject `AssetBundle` so tests can pass a stub bundle when needed.

### `lib/features/auth/sign_in_screen.dart`

Match `SignIn.jsx` layout:
- Centered moss-700 rounded-square (r=22) containing logo mark SVG (60×60).
- "NutriStack" wordmark in Fraunces display.
- Tagline in InterTight 15px.
- Bottom: pill-shaped **"Continue"** button (no Google branding) — surface bg, ink-900 text, paper-300 border, hairline shadow. Inter Tight 15px weight 600. Loading spinner replaces the label as "Signing in…" while `SigningIn`.
- Privacy notice below the button in 11.5px ink-500.

`Semantics(label: 'Continue')` for accessibility.

### `lib/main.dart`

Single-line `runApp(...)` — no async init, no env config in v1.

### `lib/app.dart` and `lib/features/auth/auth_gate.dart`

Already routes `SignedIn() → EmptyDashboardScreen`, fall-through `→ SignInScreen`. No change required if those exist from Phase 0; otherwise add the `AuthGate` widget that watches `authControllerProvider`.

### `pubspec.yaml`

`assets:` block declares `assets/mock_data/`. No backend or auth deps.

---

## 3. Files deleted

- `lib/data/supabase_client.dart` (if present from any earlier scaffolding)
- `lib/env.dart` (if present)
- `lib/widgets/google_g.dart` (if present)
- The `supabase/` directory in its entirety (if present)
- `.env.json` and `.env.json.example` (if present)

---

## 4. Tests

### `test/data/auth/auth_controller_test.dart`

Two surviving cases — the controller's full state machine across the only two outcomes the mock layer can produce:

1. `signIn success: Idle → SigningIn → SignedIn` — uses a `_FakeAuthRepository(behavior: success)` that calls `_controller.add(session)` to make the listener fire.
2. `signIn failure: → AuthFailed with 'Sign-in failed. Please try again.'` — uses a fake that throws `Exception('mock failure')`.

### `test/features/auth/sign_in_screen_test.dart`

Four cases — wordmark renders, "Continue" text renders, tap calls `signIn` on the controller, `SigningIn` state shows the loading spinner.

### `test/widget_test.dart`

Two cases — `NSTokens` resolve via `context.ns`, and `NutriStackApp` builds without error when the auth repository provider is overridden with a stub.

### `test/data/models/profile_test.dart`

Round-trip test for `Profile.fromJson` — full and minimal (nullable-fields) variants.

---

## 5. Verification

After all changes:

- `flutter pub get` — no Supabase/Google Sign-In transitives in the resolved set.
- `flutter analyze` — zero warnings.
- `flutter test` — all green. Auth controller suite: 2 tests. Sign-in screen suite: 4 tests. Widget test: 2 tests. Profile model: 2 tests. Theme smoke test: untouched.
- `scripts/dev-web.sh` — builds and serves locally. Manual flow:
  1. Sign-in screen renders with NS logo, "NutriStack" wordmark, tagline, single "Continue" pill.
  2. Tap **Continue** → spinner appears for ~250 ms ("Signing in…") → empty Dashboard.
  3. Tap **Sign out** on the Dashboard → returns to the sign-in screen.
- `grep -rni supabase lib/ test/ pubspec.yaml` returns zero hits.

---

## 6. Out of scope for Phase 1 (deferred to AWS phase)

- Real authentication, OAuth, ID-token verification.
- Real persistence — survival of user-created data across app restarts.
- Account deletion (App Store compliance hard requirement — must arrive before public launch in Phase 9).
- Row-level security, server-side authorization.
- Multi-user support — v1 only ever has the one demo identity.
- Connectivity / offline handling — v1 has no network calls.

These items are tracked separately and become a future "Phase N — AWS Backend" plan that swaps the mock repositories for real ones without changing their public Dart surfaces.
