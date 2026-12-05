# Product

<!-- impeccable:product-schema 1 -->

## Platform

adaptive

## Stack

Flutter 3.47.8 (Adaptive: targeting Windows Desktop and Web first, structured cleanly for Android and iOS; Dart 3.13.7). Implementation ownership follows `AGENTS.md`: Antigravity authors `PRODUCT.md`, architecture/UX specification, and acceptance criteria; Codex implements the Flutter codebase and verification evidence.

## Users

Primary users are university lecturers (`teacher`) and undergraduate students (`student`) in Electronics and Telecommunications Engineering (`ĐT-VT`) conducting bilingual Vietnamese–English thesis-supervision meetings using a desk audio capture device (`desk-*`) connected to the `vtrans` backend (`D:/hieu/python`).

- **Situation:** The desk hardware may upload speech turns continuously (24/7) even while the client app is closed, or live during a supervision meeting while users follow the conversation, manage speakers/devices, and inspect technical terminology.
- **State of mind:** Task-focused (`Operate` mode). Users need immediate, trustworthy catch-up when opening the app, fast scanability of bilingual turns (`vi` ↔ `en`), unambiguous device/session status, and zero interference from decorative clutter.

## Product Purpose

Provide the client workspace for `vtrans` so users can:
1. **Never miss device activity ("24/7 catch-up + Realtime"):** On launch, fetch the active device's bound session and catch up all historical `turns` stored in Supabase while the app was closed, then stream live `INSERT` and `UPDATE` turn events over Supabase Realtime (`processing` → `asr_text` → `translation` / `ok` / `no_speech` / `error`).
2. **Operate the meeting workflow:** Authenticate with Supabase Auth, bind a desk device to a session (`POST /v1/devices/{device_id}/session`), manage speakers and trigger device or file-based voice enrollment (`POST /v1/devices/{device_id}/enroll`, `POST /v1/speakers/{speaker_id}/enroll`), upload test audio turns (`POST /v1/sessions/{session_id}/turns`), inspect timing/glossary metadata, play turn audio from the private `audio` bucket, and search past turns via accent-insensitive FTS (`search_turns`) and the ĐT-VT glossary (`glossary_terms`).
3. **Inspect without live cloud:** Include a clearly labeled local Demo mode (using deterministic sample data modeled on `D:/hieu/python/data/`) alongside configurable `--dart-define` / in-app settings for `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` (or anon key), and `VTRANS_API_URL`.

## Positioning

Unlike generic voice-note or single-utterance translators, this app surfaces `vtrans`'s turn-based academic interpreter metadata directly: speaker identity + confidence (`speaker_id`, `spk_score`, `lid_method`: `speaker | whisper | heuristic | lock`), translation context mode (`independent | glossary | glossary_history`) with `glossary_hits`, and stage-level latency breakdown (`t_vad_ms`, `t_spk_ms`, `t_stt_ms`, `t_mt_ms`, `t_total_ms`).

## Operating Context

- **Backend & Schema (`D:/hieu/python`):**
  - FastAPI endpoints (`Bearer` JWT): `/healthz`, `/v1/devices/{device_id}/session`, `/v1/devices/{device_id}/enroll`, `/v1/speakers/{speaker_id}/enroll`, `/v1/sessions/{session_id}/turns`.
  - Supabase Postgres tables (with RLS scoped to `owner = auth.uid()`): `sessions`, `speakers` (note: embeddings are server-only, not readable by client), `session_speakers`, `devices` (note: `token_hash` is server-only), `turns` (Realtime publication enabled), `glossary_terms` (read-only for authenticated users).
  - RPC: `public.search_turns(q, p_session, p_limit)` with `f_unaccent` full-text search.
  - Storage: private `audio` bucket (`{session_id}/{turn_id}.wav`), read-authorized for session owners.
- **Current Environment Constraints:**
  - `D:/hieu/app` and `D:/hieu/phan cung` are currently empty (greenfield client & hardware).
  - Local Flutter toolchain verified on host: `Flutter 3.47.8`, `Dart 3.13.7`, target devices detected: `windows`, `chrome`, `edge`. Android/iOS physical devices or emulators are not currently attached in this Windows environment (`NOT RUN` until available, though Material 3 / Cupertino adaptive layout rules apply).

## Capabilities and Constraints

- **Must-have MVP scope (per user confirmation):**
  1. Runtime configuration (`--dart-define` + Settings persistence) for backend & Supabase endpoints, plus explicit Demo mode toggle.
  2. Supabase authentication screen (email/password sign-in, password manager/paste friendly, sign-out) and session persistence.
  3. Live Session Workspace: active device status & session binding, ordered bilingual turn feed with catch-up on launch + Realtime `INSERT`/`UPDATE` merge, speaker/language/mode badges, glossary hit chips, latency details, audio playback, and manual WAV upload / turn submission (`POST /v1/sessions/{id}/turns`) where supported.
  4. Sessions, Devices & Speakers management: create/edit sessions (`translate_mode`, `history_turns`, `lang_lock`), attach speakers to sessions, arm device enrollment (`POST /v1/devices/{id}/enroll`) or upload enrollment audio.
  5. Search & Glossary view: accent-insensitive search across turns (`search_turns` RPC or local Demo search) and ĐT-VT glossary browsing (`glossary_terms`).
- **Security & Privacy Constraints:**
  - Never embed `SUPABASE_SERVICE_ROLE_KEY`, Groq/Gemini API keys, or device secrets in the client app; use publishable/anon key + user JWT only.
  - Treat all backend/transcript strings as untrusted data; validate configuration URLs (`https://` in production, `http://127.0.0.1` / `localhost` allowed for local dev).
- **UI/UX & Engineering Constraints:**
  - Adaptive layout using `LayoutBuilder` and `MediaQuery.sizeOf(context)` (`NavigationBar` on compact `< 600dp`, `NavigationRail` on medium/expanded `>= 600dp`, constrained reading width on desktop/web).
  - Both Light and Dark themes as first-class semantic color schemes with `>= 4.5:1` text contrast and `>= 3:1` icon/border contrast.
  - Zero emoji as UI icons (consistent vector icon family / SVG only); minimum touch targets (`>= 48x48dp` Android / `>= 44x44pt` iOS); full `Semantics` labels and keyboard traversal; localization (`l10n` `.arb` for Vietnamese `vi` and English `en`).
  - Clean MVVM + Repository architecture (`data/services`, `data/repositories`, `domain/models`, `ui/core`, `ui/features/*`) with unit + widget tests and `dart analyze` (`strict-casts`, `strict-inference`, `strict-raw-types`).

## Evidence on Hand

- Verified backend codebase and schema in `D:/hieu/python` (FastAPI + Supabase SQL migration `20261115000000_init.sql` + `200` glossary terms in `data/glossary_dtvt.csv` + `6` dialogues / `80` turns in `data/dialogues/`).
- **Absences (must not be fabricated):** No live Supabase project credentials, no deployed `vtrans` HTTPS URL, no physical ESP32 hardware firmware (`D:/hieu/phan cung` is empty), and no Android/iOS emulator screenshots in this Windows environment.

## Product Principles

1. **Catch-up first, live second:** Opening the app must restore the latest device session state and missed turns before attaching the Realtime stream so no 24/7 device output is lost between app opens.
2. **Trustworthy bilingual scanability:** Original transcript (`asr_text`) and translation (`translation`), speaker identity/role, and language direction (`VI -> EN` / `EN -> VI`) must read at a glance without modal interruptions.
3. **Honest connection & mode state:** Clearly distinguish Live Supabase/Backend state, Processing/Error turn states, and offline Demo mode; never present sample data as live device telemetry.
4. **Adaptive native ergonomics:** Respect desktop/web keyboard + mouse precision alongside mobile touch targets (`>= 44-48px`), safe areas, dynamic text scaling, and reduced motion.
5. **Client security boundary:** Only user JWT + publishable key on client; server-only secrets stay in `D:/hieu/python`.

## Accessibility & Inclusion

- Semantic labels (`Semantics`) on all interactive icon controls, status indicators, and turn cards; screen-reader order matches visual reading order.
- Never rely on color alone for turn status (`processing`, `ok`, `no_speech`, `error`), speaker role, or language direction—always pair with text/icon labels.
- Support `MediaQuery.textScalerOf` / system font scaling, `MediaQuery.disableAnimationsOf` (reduced motion), and full keyboard navigation on Desktop/Web.
