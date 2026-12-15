# Decisions

A short log of the choices that shaped this build: what was picked, what
was rejected, and why. Written 2026-12-14.These are the decisions as
reviewed and accepted.

## 1. No state management package

**Chosen:** `ChangeNotifier` controllers per screen and flow, plus one
`InheritedWidget` (`AppScope`) that hands out dependencies.

**Rejected:** Riverpod, Bloc, Provider.

**Why:** the app has three flows and one shared bit of state (identity,
wallet and freeze status in `AccountState`). A package would add concepts
a reviewer has to know without solving a problem we have. Every controller
is a plain class you can construct in a test with fakes. If the app grew
to dozens of screens sharing async state, I'd revisit this, probably with
Riverpod.

## 2. Repository, adapter and strategy patterns, one composition root

- **Repositories** (`Dashboard`, `Wallet`, `Identity`, `Card`) hide where
  data comes from. Today it's a bundled JSON and in-memory mocks; a real
  API replaces one class each.
- **Adapters** wrap every plugin (`CameraAdapter`, `PermissionService`,
  `Authenticator`, `DocumentPicker`, `KeyValueStore`, `BlobStorage`) so
  widgets never import a plugin and tests never need a platform channel.
- **Strategy**: `WalletPlatform` answers "Apple or Google Wallet?" once, so
  screens don't branch on `Platform.isIOS`.
- **Composition root**: `AppDependencies.production()` is the only place
  real implementations are chosen. Tests build `testDependencies()`.

## 3. Liveness is a pure Dart state machine

`LivenessEngine` has no timers, widgets or camera. The screen calls
`tick(dt)` every 50 ms, and a `PoseSource` says what the "camera" sees.
This makes pass, timeout and fail fully unit-testable without waiting in
real time, and a real face detector (ML Kit, say) would slot in as another
`PoseSource`.

- **"Look straight" always comes first**: it's the easiest way in and
  gives a neutral baseline. The other three are shuffled per attempt so a
  recorded video can't predict them.
- **Holds must be continuous**: losing the pose resets the hold.
- **Leaving the app mid-check restarts it.**
- **Failure is amber, not red**: nothing is wrong with the person; the
  attempt didn't work. The copy says which move failed and how to fix it.

**Honest limit:** the pose source is simulated. No real face detection
runs. The Developer screen can force a failed check or a timeout.

## 4. Captured images are encrypted at rest and deleted early

- AES-256-GCM (`cryptography` package). The 32-byte key lives in
  `flutter_secure_storage` (Keychain / Android Keystore-backed).
- Layout: `nonce | ciphertext | tag`. The image id is the associated data,
  so a file renamed to another id fails to decrypt.
- Files go in the app support directory (not Documents, not the gallery).
  On web they stay in memory only, so nothing lands in IndexedDB.
- Everything is deleted on submit, on abandoning the flow, and on every app
  start (to catch a crash mid-flow).
- Thumbnails on the review screen are decrypted into memory only.

## 5. Card details: biometrics, 30 s reveal, FLAG_SECURE

"Show details" needs `local_auth` (biometrics or device passcode). The
details hide after 30 s with a visible countdown. On Android the window
gets `FLAG_SECURE` while they show (no screenshots, blank in recents). An
app-wide privacy cover hides the content when the app goes inactive.
`PaymentCard.toString()` and `CardSecrets.toString()` are redacted so card
data can't leak into logs. A test checks this.

## 6. The wallet button is a stand-in, on purpose

Apple and Google require their official, unmodified button artwork,
downloaded under their brand terms. I didn't bundle it in a public repo.
`WalletButton` follows the guidelines' shape, size, black fill and
wording ("Add to Apple Wallet" / "Add to Google Wallet"). Its glyph is a
neutral placeholder, and the README says to swap in the official asset.
Real provisioning (PassKit / Google Pay Push Provisioning) needs issuer
entitlements, so the flow is mocked end to end.

## 7. Poppins has no tabular figures

Poppins doesn't support the `tnum` OpenType feature: its digits are
proportional, so a balance would shift width as it changed. `TabularText`
lays each digit in a fixed-width cell instead. Masked and revealed card
numbers take the same width, so the card doesn't reflow on reveal.

## 8. Activity list: `ListView.builder` without `itemExtent`

The list builds lazily (1,000 seeded items). I didn't set `itemExtent` or
`prototypeItem`: rows grow with the system text size (tested at 200%), so a
fixed extent would clip text for exactly the people who need it larger.
The JSON is parsed off the UI thread with `compute`.

## 9. Accessibility is tested, not just intended

- WCAG AA contrast for every text/background token pair, light and dark,
  checked in `test/theme/contrast_test.dart`.
- Layouts tested at 200% text on a 360 px wide screen.
- Status never relies on colour alone; chips always carry a label.
- 48 px minimum touch targets; every icon button has a tooltip and label.
- Reduce motion: `WmMotion.of(context)` returns zero duration.
- Liveness prompts are announced to screen readers; haptics mark progress.

## 10. Bugs found in the browser that tests missed

- **Nav bar `Column` defaulted to `MainAxisSize.max`**: it took the full
  height, and every tab body was 0 px tall. Widget tests passed because
  they found widgets by type, not by visible size. Fixed, with a
  regression test that checks sizes, not just presence.
- **`Expanded` + `Flexible` in a row splits by flex (50/50)**: amounts
  floated mid-row. The trailing part now takes its natural width, capped
  at half.
- **Camera opening could hang** on an unanswered browser prompt. Added a
  hint after 4 s, a 20 s timeout, and the shutter is disabled until the
  camera is ready.

## 11. Browser preview concessions

There's no device here, so the app also runs in Chrome:

- biometrics → a clearly labelled "web preview only" confirm dialog
- no camera → a generated placeholder image ("SAMPLE DOCUMENT")
- `FLAG_SECURE` and the privacy cover are skipped on web
- on wide windows the app is shown at phone width in a frame

None of these code paths run on Android or iOS.
