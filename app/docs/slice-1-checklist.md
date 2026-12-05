# Slice 1 — hieu-app-slice1-20261119

Implementation scope: Flutter foundation and offline Demo. Authority: PRODUCT.md and the existing lib-main-dart surface brief. The Python backend was read, not edited.

| Gate | Status | Evidence |
|---|---|---|
| Flutter 3.47.8 / Dart 3.13.7 scaffold, Windows/Web/Android/iOS runners | PASS | pubspec.yaml, platform directories; SDK version checked on this host |
| Strict JSON schema, immutable collections, malformed data, safe URLs/keys | PASS | test/unit/domain_test.dart |
| Idempotent sorted merge, processing→ok, no duplicate ids | PASS | domain_test.dart and widget_test.dart |
| Demo launches without keys; 12 bilingual turns, 200 glossary terms | PASS | assets/demo.json, assets/README.md |
| Four retained GoRouter branches, session create/edit/bind, accent-insensitive search | PASS | widget_test.dart |
| Light/dark, VI/EN, 390×844 / 800×900 / 1280×800 at 1.0/1.3 scale | PASS | 12 layout combinations in widget_test.dart |
| Loading, empty, error/retry, settings recovery/write failure | PASS | widget_test.dart, view_models_test.dart |
| Scroll position preserved on new events, jump-to-latest action | PASS | widget_test.dart |
| Semantics, labeled controls, mobile 48dp targets | PASS | Flutter accessibility guideline tests; nested Navigator semantics boundary fixed after Chrome inspection |
| flutter analyze | PASS | evidence/slice1/analyze.log — no issues |
| flutter test -r expanded | PASS | evidence/slice1/test.log — 41 tests |
| flutter build web --release --no-web-resources-cdn | PASS | evidence/slice1/web.log, evidence/slice1/web.result.json — exit 0 |
| flutter build windows --debug | BLOCKED | evidence/slice1/windows.log — Visual Studio C++ toolchain absent, exit 1 |
| Real Chrome Web smoke | PASS | evidence/slice1-repeat3/browser.json, .impeccable/review/slice1-repeat3-desktop.png, slice1-repeat3-mobile.png — 0 errors, 0 external requests |
| Supabase, FastAPI, audio/provider calls, physical devices | NOT RUN | Outside Slice 1; no cloud credential/device supplied |

Each command's *.result.json contains exact command/cwd/UTC timestamps/exit code. Its *.sources.json contains SHA-256 hashes. The Windows failure is a host prerequisite failure, not a successful build. An initial test run is retained in evidence/slice1-initial; no test was removed or skipped to pass.

Data/repository tests use deterministic local data; no cloud is implied. Settings persistence uses shared_preferences, with a memory store in unit/widget tests. Sign-in is explicitly unavailable until Slice 2. No secrets or provider/device credentials are embedded. Public-key validation has inert fixtures, not real keys.

Review: awaiting Antigravity response in the task-specific coordination file.
