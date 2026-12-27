# Taxila One

Unofficial student companion for UET Taxila (a reimagined AMSYS). Flutter, Android first, iOS ready.

## Commands
```bash
flutter pub get
dart run build_runner build -d        # freezed, json, riverpod, drift codegen
flutter gen-l10n                      # also runs on `flutter run/test`
dart format --set-exit-if-changed lib test integration_test
flutter analyze                       # must be zero issues (infos included)
flutter test
flutter test integration_test         # needs a device/emulator
flutter build apk --debug
dart run drift_dev make-migrations    # after bumping schemaVersion
```

## Architecture
- Feature-first: `lib/features/<feature>/{domain,data,presentation}`; shared code in `lib/core`, app wiring in `lib/app`.
- `domain/` is pure Dart: no Flutter, Drift or Riverpod imports. Entities are freezed. Use cases only where real logic exists (calculators, planner).
- `data/` implements domain repository interfaces with Drift. The local DB is the source of truth. Drift rows are named `*Row` and mapped to entities.
- `presentation/` uses Riverpod (generator, `@riverpod`) and go_router.
- Two data modes, each its own SQLite file: `demo` (seeded fictional data, resettable) and `personal`. Switching modes never touches the other file.
- Future official API: implement `RemoteAcademicSource` (lib/core/sync). Do not build a backend, scrape AMSYS, invent endpoints or ask for AMSYS passwords.

## Conventions
- All academic rules live in `AcademicPolicy` (versioned, user-editable). Never hardcode thresholds, weights or grade bands in widgets.
- Computed academic output is labelled "Estimate, confirm with your department".
- Styling comes from `lib/core/theme` tokens (`Spacing`, `Radii`, `Motion`, `StatusColors`, text theme). No raw colors, sizes or durations in screens.
- Status is never color alone: always icon + text label (see `StatusLabel`, `SafetyMarginStrip`).
- Every async screen goes through `AsyncValueView` / `StateView` (loading, empty, error).
- Strings go in `lib/l10n/app_en.arb`; read with `context.l10n`.
- Failures: repositories throw `AppFailure` subclasses; never catch-and-ignore.
- Time: use `clockProvider`, not `DateTime.now()`, so logic is testable. Notifications use Asia/Karachi.
- Motion 150–300 ms via `Motion` tokens, which collapse to zero when reduced motion is on.
- 48dp touch targets; no overflow at 360dp width and 200% text scale.
- No TODOs, dead buttons, or analyzer warnings. Generated files (`*.g.dart`, `*.freezed.dart`, `lib/l10n/gen`) are gitignored; run build_runner after pulling.

## Constraints
- Never add Claude/AI attribution in code, commits or docs.
- Justify any new dependency in the PR/commit message.
