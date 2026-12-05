# AI Meeting Interpreter (`VTrans`) — Master Design System

> **Global Source of Truth** (`MASTER.md`), governed by `.agents/rules/master-skills-policy.md`, `ui-ux-pro-max`, `frontend-ui-engineering`, `design-system`, and `impeccable` (`Operate` mode — *Zalo / Messenger Clean Blue Chat*).

---

## 1. Visual World & Signature Identity

**Creative North Star:** *Lively Messenger / Zalo Chat Hierarchy*
Built for Electronics & Telecommunications Engineering (`ĐT-VT`) thesis-supervision sessions (`D:/hieu/python` + `D:/hieu/app`). Top-level navigation uses 4 dedicated destinations (**Trang chủ**, **Thiết bị & Người nói**, **Tra cứu**, **Cài đặt**). **Trang chủ** manages main conversations directly (no sub-sessions) alongside the live Messenger/Zalo chat stream with separate right-side header icons for **Tóm tắt** and **Biên bản**; **Thiết bị & Người nói** provides device binding, session-picker speaker attachment with notifications, and speaker deletion. Accent hierarchy uses multi-accent semantic pills (Azure, Violet, Emerald, Amber), Azure-to-Indigo gradient brand accents, deterministic colorful circular speaker/conversation avatars, and asymmetric Zalo/Messenger chat bubbles.

- **Signature Move:** Asymmetric tail chat bubbles (`18dp` corners with `4dp` tail corner), circular speaker avatars outside incoming messages, pill-rounded inline voice note players, a pinned bottom voice-record / reply dock (auto-unpinning at `> 1.5x` textScale), and a `240dp` left conversation list on wide desktop (`>= 1120dp`).
- **Strictly Forbidden:** Material `Icons.*`, raw hex `Color(0x...)` literals outside `app_tokens.dart`, `border-left`/`border-right` indicator stripes `> 1px`, emoji as UI icons, and `service_role` or private secrets in client code.

---

## 2. Three-Layer Token Architecture (`lib/ui/core/theme/app_tokens.dart`)

| Token | Light Hex | Dark Hex | Purpose |
|---|---|---|---|
| `canvas` / `chatCanvas` | `#EEF1F6` | `#18191A` | Chat feed ground & scaffold background |
| `surface` | `#FFFFFF` | `#242526` | App bar, chat header, conversation sidebar, right info drawer, cards |
| `ink` | `#14181F` | `#F0F2F5` | Primary transcript & heading ink |
| `secondary` | `#525C6B` | `#B5BDC9` | Secondary labels, captions, timestamps |
| `primary` | `#005CE6` | `#7CB8FF` | Zalo/Messenger blue actions, focus rings, active badges |
| `spine` | `#005CE6` | `#1C1F26` | Desktop left navigation rail |
| `navBarBg` | `#FFFFFF` | `#242526` | Compact mobile bottom navigation bar |
| `bubbleIncoming` | `#FFFFFF` | `#242526` | Teacher & other participants (left) |
| `bubbleOutgoing` | `#E5F1FF` | `#152E52` | Self / student turns (right) |
| `voiceChipIncoming` / `voiceChipOutgoing` | `#F0F3F8` / `#D2E6FF` | `#303338` / `#1E4073` | Inline original audio player pills |
| `rail` | `#F5F7FA` | `#1F2124` | Soft inner info cards & recorder bar |
| `teacher` / `student` | `#0052CC` / `#0E6B4E` | `#8AC0FF` / `#6EE7B7` | Role attribution text |
| `ok` / `processing` / `error` | `#0E6B4E` / `#A14B00` / `#C62828` | `#4ADE80` / `#FBBF24` / `#FCA5A5` | Turn processing states & destructive actions |

---

## 3. Component & Responsive Rules

1. **Breakpoints:**
   - `< 600dp`: Bottom `NavigationBar` (`74dp`), compact chat header + scrollable chat thread + pinned voice/reply dock (`textScale <= 1.5x`), modal bottom sheet (`75%`) for `TurnInspector`.
   - `600–1119dp`: Zalo Blue `NavigationRail` (`84dp`) + chat thread (with right `TurnInspector` drawer enabled at `>= 960dp`).
   - `>= 1120dp`: Full 4-column PC Messenger/Zalo workspace (`NavigationRail` + `240dp` Conversation Sidebar + Chat Thread & Bottom Dock + `308dp` Right Info Drawer).
2. **Touch Targets, Typography & Motion:** Minimum `48×48dp` interactive hit boxes, `2dp` primary focus outline, bundled `Inter` with `FontFeature.tabularFigures()` on indices/durations/latencies, and full `MediaQuery.disableAnimationsOf` support.
