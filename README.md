# Wiremit Flutter practical

A Flutter app with three parts from the brief:

1. **Dashboard**: balance, card, identity status and recent activity, with
   loading, error, empty and refresh states.
2. **Flow A: Add card to Apple / Google Wallet**: card details behind
   biometrics, a one-time code, terms, progress and success/failure.
3. **Flow B: Identity verification**: document photo or upload, a
   randomised liveness check, review and submit. Images are encrypted on
   the device and deleted after submitting.

Built by TATENDA MHAKA for Wiremit, December 2026.



Also: [DECISIONS.md](DECISIONS.md) explains the main choices and trade-offs.

---

## Run it

Requires Flutter **3.38.6** stable (Dart 3.10).

```bash
flutter pub get
```

### In Chrome (no phone needed)

```bash
flutter run -d chrome
```

The browser preview stands in for things browsers can't do, and labels
each one: a confirm dialog replaces biometrics, and a sample image replaces
the camera if there isn't one (or if you turn on **No camera**, see below).
On a wide window the app is shown at phone width.

### On Android or iOS

```bash
flutter run            # a connected device or emulator
```

- **Android:** minimum SDK is Flutter's default. `MainActivity` is a
  `FlutterFragmentActivity` (needed by `local_auth`).
- **iOS:** run `cd ios && pod install` once. `permission_handler` needs
  its camera macro: add this to the `post_install` block in
  `ios/Podfile` (it's created on the first iOS build):

  ```ruby
  target.build_configurations.each do |config|
    config.build_settings['GCC_PREPROCESSOR_DEFINITIONS'] ||= ['$(inherited)', 'PERMISSION_CAMERA=1']
  end
  ```

## Try every state: Developer options

**Profile → Developer options** has switches for the states that are hard
to reach by hand:

| Switch | What it shows |
| --- | --- |
| Dashboard fails to load | Error state with retry (pull to refresh after changing it) |
| No activity | Empty state |
| Liveness: Pass / Fail a check / Time out | Liveness success, "we couldn't confirm", or timeout (applies to the 2nd check) |
| No camera | Placeholder camera preview and sample photo |
| Card not eligible | Wallet flow ends on the not-eligible screen |
| Wallet: Auto / Apple / Google | Preview the other platform's wallet wording |
| Approve identity now | Skip the mock 30 s review |
| Reset demo data | Back to a fresh account |

Other demo rules:

- **One-time code:** any 6 digits work except `000000`, which is always
  wrong. Three wrong codes end the flow.
- **Identity review:** "In review" turns into "Verified" after 30 s.
- **Card details:** test number `4000 0000 0000 4417`, CVV `381`. Not a
  real card.

**Profile → Component gallery** shows every design-system component in
each state, light and dark.

## Tests

```bash
flutter analyze
flutter test                                   # app: unit + widget tests
cd packages/wm_ui && flutter test              # components + goldens
```

What's covered:

- **Domain:** liveness engine (pass, timeout, failed check, hold resets).
- **Data:** dashboard mapping and date rebasing, redaction of card data in
  `toString`.
- **Services:** AES-GCM encrypt/decrypt round trip, tamper detection, delete.
- **Theme:** WCAG AA contrast for every text/background pair, light and dark.
- **Widgets:** dashboard loading/error/retry/hide balance/dark/200% text;
  layout sizes; wallet flow (disabled verify, three wrong codes, success
  updates the dashboard).
- **Goldens:** status chips, light and dark. Generated on Windows; CI runs
  them on Windows because font rendering differs by OS.

CI (`.github/workflows/ci.yaml`) checks formatting, analyzes, and runs all
of the above on every push.

## How it's built

```
lib/
  app/        composition root, app-wide state, theme mode, wallet strategy
  core/       formatters, validators, key-value store, debug settings
  domain/     models and the liveness state machine (pure Dart)
  data/       repositories (mocked) and DTO → model mapping
  services/   adapters around plugins: camera, permissions, biometrics,
              file picker, encrypted image store, secure screen
  features/   one folder per screen or flow: controller + widgets
packages/wm_ui/  design tokens and components, no app logic
tool/            generates the seeded dashboard JSON
```

- **State:** a `ChangeNotifier` controller per screen and flow, and
  `AppScope` (an `InheritedWidget`) for dependencies. No state package.
  See DECISIONS.md §1 for why.
- **Patterns:** repository (data), adapter (every plugin), strategy (Apple
  vs Google Wallet), composition root (`AppDependencies.production`).
- **Design system:** `packages/wm_ui` holds the tokens (`WmColors` as a
  `ThemeExtension`, `WmType`, `WmSpace`, `WmRadius`, `WmSize`, `WmMotion`),
  custom-painted icons and every component. Screens use tokens, never raw
  values. Poppins is bundled (OFL licence in `packages/wm_ui/fonts`).

### Packages

| Package | Why |
| --- | --- |
| `camera` | Document and selfie capture |
| `permission_handler` | Just-in-time camera permission, "open Settings" when permanently denied |
| `local_auth` | Biometrics / passcode before showing card details |
| `flutter_secure_storage` | Holds the image encryption key (Keychain / Keystore) |
| `cryptography` | AES-256-GCM for captured images |
| `path_provider` | App-private folder for encrypted files |
| `file_picker` | "Upload a file instead" (JPG, PNG, PDF ≤ 5 MB) |
| `shared_preferences` | Theme, hide-balance and demo state |

## Privacy and security

- **Images:** encrypted with AES-256-GCM before touching disk; key in
  secure storage; files in the app-private support folder (memory only on
  web); deleted on submit, abandon and app start. See DECISIONS.md §4.
- **Card details:** behind biometrics, hidden again after 30 s,
  `FLAG_SECURE` on Android while visible, never logged (`toString` is
  redacted and tested).
- **Background:** a privacy cover hides the app in the task switcher.
- **Phone number:** masked at the data layer; the UI never has the full
  number.
- **Permissions:** asked only when needed, after a one-line explanation,
  with an upload alternative if refused.

## Performance

- 1,000 activity items, parsed off the UI thread (`compute`) and rendered
  lazily with `ListView.builder`.
- `IndexedStack` keeps tab state without rebuilding.
- `const` widgets throughout (enforced by lints).


## UX rationale

**Hierarchy.** The balance is the largest thing on the dashboard. The next
action (verify identity, or the card's wallet status) sits right under it.
Activity comes last because it's for reading, not acting.

**One decision per screen.** Each step in flows A and B asks for one
thing, with one primary button. The step indicator shows how far there is
to go.

**Trust at sensitive moments.** Before the camera: why we need it. Before
showing card details: biometrics, a visible 30 s countdown. Before submit:
"your photos are encrypted on this phone and deleted once submitted".
Repeated in plain words where the worry happens.

**Failure is recoverable, not blaming.** A failed liveness check is amber,
names the move that failed, and gives specific tips. A wrong code says how
many attempts remain. Nothing dead-ends without a way back.

**Accessibility.** WCAG AA contrast (tested), 200% text (tested), 48 px
targets, labels on every icon, screen-reader announcements during
liveness, reduce-motion support, and status that never relies on colour
alone.




## Assumptions

- One customer, one card, USD. Mock data only; no network.
- Wallet provisioning is mocked: real PassKit / Google Pay push
  provisioning needs issuer entitlements.
- Liveness uses a simulated pose source. No real face detection runs.
- "In review" auto-approves after 30 s to show the full journey.

## What I'd do next

- Real face detection (e.g. ML Kit) as a `PoseSource`, plus passive
  liveness signals.
- Real wallet provisioning behind the existing `WalletRepository`.
- Integration tests on a device farm for camera and biometrics.
- Localisation (Shona and Ndebele), currency formatting per locale.
- Official Apple / Google Wallet button artwork (see below).

## Wallet brand guidelines

The add-to-wallet button follows the size, shape, black fill and wording
in Apple's and Google's guidelines. Their official artwork is licensed and
must be used unmodified, so it isn't bundled in this public repo. The
glyph in `WalletButton` is a neutral placeholder to swap for the official
asset in a real release.
