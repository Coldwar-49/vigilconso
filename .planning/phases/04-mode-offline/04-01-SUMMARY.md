# Plan 04-01 Summary — Toolchain & offline packages

**Status:** Complete (2026-12-06)

## Delivered
- Android toolchain upgraded (Gradle 8.14.3, AGP 8.12.1, Kotlin 2.2.20) and repo hygiene (commit bf0352d).
- Offline packages + drift web assets added (commit fe100fb).

## Verification
- Baseline APK saved outside repo: `C:/Users/fabri/vigilconso-baseline/` (see BASELINE.txt, used by 04-16 upgrade check).
- `flutter build apk --debug` after packages: SUCCESS (213 s).
- `flutter test`: 136 passed, 3 skipped, 1 failed — `test/widget_test.dart` "Counter increments smoke test", the untouched initial-commit template test (pre-existing, unrelated to this plan).
- Flutter prints deprecation warnings: Gradle/AGP/Kotlin "will soon be dropped" (upgrade to Gradle 9.1+/AGP 9.0.1+/Kotlin 2.3.20 later).

## Notes
- Merge into main only after builds pass: a push to main deploys the web app.
