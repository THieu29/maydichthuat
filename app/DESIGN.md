---
name: VTrans
description: Zalo / Messenger Clean Blue Chat Workspace for Vietnamese–English thesis supervision
colors:
  zalo-blue-primary: "#005CE6"
  zalo-blue-rail: "#005CE6"
  messenger-sky-dark: "#7CB8FF"
  outgoing-ice-blue: "#E5F1FF"
  outgoing-dark-navy: "#152E52"
  chat-canvas-light: "#EEF1F6"
  chat-canvas-dark: "#18191A"
  incoming-white: "#FFFFFF"
  incoming-dark: "#242526"
  info-drawer-light: "#F5F7FA"
  info-drawer-dark: "#1F2124"
  ink-primary: "#14181F"
  ink-secondary: "#525C6B"
  hairline-divider: "#DCE2EC"
  teacher-cobalt: "#0052CC"
  student-teal: "#0E6B4E"
  status-ok: "#0E6B4E"
  status-processing: "#A14B00"
  errata-crimson: "#C62828"
  demo-amber-bg: "#FFF4D6"
  demo-amber-ink: "#5C3800"
typography:
  headline:
    fontFamily: "Inter, sans-serif"
    fontSize: "1.5rem"
    fontWeight: 600
    lineHeight: 1.3
  title:
    fontFamily: "Inter, sans-serif"
    fontSize: "1.25rem"
    fontWeight: 600
    lineHeight: 1.35
  body:
    fontFamily: "Inter, sans-serif"
    fontSize: "1rem"
    fontWeight: 400
    lineHeight: 1.5
  label:
    fontFamily: "Inter, sans-serif"
    fontSize: "0.875rem"
    fontWeight: 600
    lineHeight: 1.4
rounded:
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "18px"
  pill: "999px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "24px"
  xxl: "32px"
components:
  button-primary:
    backgroundColor: "{colors.zalo-blue-primary}"
    textColor: "{colors.incoming-white}"
    rounded: "{rounded.md}"
    height: "48px"
  bubble-incoming:
    backgroundColor: "{colors.incoming-white}"
    borderColor: "{colors.hairline-divider}"
    rounded: "18px 18px 18px 4px"
  bubble-outgoing:
    backgroundColor: "{colors.outgoing-ice-blue}"
    rounded: "18px 18px 4px 18px"
  inspector-drawer:
    backgroundColor: "{colors.incoming-white}"
    width: "308px"
---

# Design System: VTrans

## Overview

**Visual World: "Zalo / Messenger Clean Blue Chat"**

VTrans is an `Operate`-mode bilingual thesis-supervision interpreter workspace for Electronics and Telecommunications Engineering (`ĐT-VT`). Its interface uses a clean `4`-tab navigation bar (**Trang chủ**, **Thiết bị & Người nói**, **Tra cứu**, **Cài đặt**). **Trang chủ** presents a flat list of main conversations alongside the live chat workspace (`LiveSessionScreen`) on wide desktop (`>= 1000dp`) and drills cleanly into main conversations on mobile, with separate right-side icon buttons for **Tóm tắt** (`Sparkles`) and **Biên bản** (`File`) in the conversation header. **Thiết bị & Người nói** manages hardware bindings, voice enrollment, session-targeted participant attachment with SnackBar confirmation, and speaker deletion. Built in a lively Messenger/Zalo palette (`#005CE6` Azure Rail + Azure-to-Indigo gradient emblems + deterministic multi-color speaker/conversation avatars + Violet/Emerald/Amber semantic badges).

**Key Characteristics:**
- **Desktop 3-Pane Chat Workspace (`>= 1120dp`):** Zalo Blue Rail (`84dp`) | Conversation Switcher Sidebar (`240dp`) | Active Chat Header + Bubble Stream + Voice/Reply Dock | Turn & Waveform Info Drawer (`308dp`).
- **Authentic Chat Bubble Grammar:** Incoming lecturer/participant bubbles (`#FFFFFF` / `#242526`) align left beside a circular `32dp` initial avatar with `bottomLeft: 4dp` tail; outgoing user (`Tôi`) bubbles (`#E5F1FF` / `#152E52`) align right with `bottomRight: 4dp` tail. Voice notes use soft tinted inner pills with circular play controls.
- **Voice-First Bottom Dock:** Offline device fallback recording and turn-reply input live in a pinned Messenger/Zalo composer bar (falling back into the scroll list cleanly at `> 1.5x` accessibility text scale).
- **Non-Color Redundancy & Contrast:** Every speaker role, turn status, language direction (`VI → EN`), and mode pill (`Demo` / `Đã kết nối`) pairs WCAG-AA colors (`>= 4.5:1`) with explicit labels and `MorphIcon` vector glyphs. Zero `Icons.*`, zero emoji UI icons, zero raw hex literals outside `app_tokens.dart`.
