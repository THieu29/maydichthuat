---
version: 1
slug: "lib-main-dart"
primary_target: "lib/main.dart"
related_targets: []
---

# Surface Brief — VTrans Client Shell (`lib/main.dart`)

- **Scope & Visitor Mode:** Core adaptive application shell (`Operate` mode) covering Authentication, Live Session (24/7 catch-up + Realtime turn stream + Meeting Minutes), Sessions & Devices management (including single/multi/all delete), Search & ĐT-VT Glossary, and Connection Settings.
- **Audience & Job:** University lecturers (`teacher`) and undergraduate students (`student`) in Electronics & Telecommunications Engineering reviewing bilingual Vietnamese–English thesis-supervision turns captured by `vtrans` desk hardware (`D:/hieu/python`).
- **Primary Task & Constraints:** Immediately recover missed turns uploaded while the app was closed, follow live turns (`processing` → `asr_text` → `translation`) without UI jank, compare source vs translation effortlessly side-by-side on wide screens, generate/copy Markdown meeting minutes, manage/delete sessions safely, search turns without accents, and support configurable Live Supabase/FastAPI credentials alongside an explicitly labeled offline Demo mode.

## Direction contract

- **THESIS:** Bilingual Vietnamese–English thesis supervision modeled on a facing-page academic folio rather than a consumer chat app or sterile blue-gray sheet: warm cotton reading plane anchored by a committed deep Academic Forest navigation spine, side-by-side Nguyên bản | Bản dịch parallel columns on wide viewports, inline ĐT–VT terminology chips, and warm stone marginalia telemetry.
- **OWN-WORLD:** Light archival cotton `#F4F1E8`, ivory folio sheet `#FDFCF9`, warm stone marginalia `#EAE5D9`, committed Academic Forest spine `#133828`, Forest primary `#14532D`, Oxford Navy teacher `#1E466E`, Burnished Ochre student `#7C4A03`, errata crimson `#B42318`, warm stone hairlines `#CFC7B8`; matched Dark night-cloth `#131613`, folio sheet `#1D201D`, marginalia `#171B18`, deep botanical spine `#0E241A`, Emerald Mist primary `#6EE7B7`, Ice Blue teacher `#93C5FD`, Warm Gold student `#FCD34D` (all pairs >= 6.4:1 WCAG AA/AAA). Single-family `Inter` with `tabularFigures` on indices and telemetry, crisp `8dp` architectural corners (`6dp` badges/chips, `12dp` dialogs).
- **STORY:** User launches app -> unmistakable Demo/Live masthead & Forest spine establish context -> catch-up restores session & turns -> user scans horizontal facing-page bilingual turns and inline glossary chips, clicks any row to inspect marginalia latency/audio, opens structured Meeting Minutes, or manages/bulk-deletes sessions.
- **FIRST VIEWPORT:** Deep Forest `NavigationRail` (`>= 600dp`) / `NavigationBar` (`< 600dp`), crisp `surface` top masthead with Forest monogram badge + Live/Demo status pill + account action, persistent semantic mode banner, session dossier header bar (`Dropdown`, device/turn/mode chips, `Tóm tắt & biên bản`, delete, sample/upload actions), centered folio turn stream with 2-column facing-page layout (`>= 640dp` & normal text scale), and `308dp` warm stone `TurnInspector` marginalia rail (`>= 960dp`).
- **FORM:** Facing-Page Bilingual Folio (Candidate 1, user-selected Impeccable's Pick from `seed:e2f3882a8affe5c6`), raised with bilateral vertical-rule comparison (`notation-diagram-systems-labanotation`), high-contrast wayfinding direction pills (`wayfinding-cartography-signage-terminal-yellow-wayfinding`), unmistakable live-status strip (`signals-instruments-split-flap-concourse`), zero-bevel flat tonal fields (`digital-design-canon-metro-typographic-tiles`), and crisp perimeter selection (`pop-culture-shelf-streaming-title-card-wall`).
- **FINISH:** unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
