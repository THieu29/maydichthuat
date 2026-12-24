# Giao thức Đồng bộ 2 Agent (Antigravity ↔ ChatGPT / Codex)

Tài liệu này giúp **Antigravity** và **ChatGPT / Codex** luôn nắm đúng tiến độ từng mảng (`server`, `hardware`, `app`) và bàn giao/tiếp quản mượt mà khi một bên hết quota, lỗi môi trường hoặc thiếu công cụ cục bộ.

## Rule 1 — Đọc trước khi làm
Trước khi sửa bất kỳ file nào trong 3 mảng:
1. Pull/đọc bản mới nhất của `handoff/SHARED.md`.
2. Đọc file trạng thái của mảng tương ứng:
   - Backend FastAPI / Supabase → `handoff/server.md`
   - Phần cứng ESP32-S3 / KiCad / SolidWorks → `handoff/hardware.md`
   - Ứng dụng Flutter Web/App → `handoff/app.md`

## Rule 2 — Cập nhật sau mỗi milestone hoặc khi bị chặn
Sau khi hoàn tất một mốc có thể kiểm chứng hoặc gặp blocker, cập nhật `handoff/<stream>.md` (và `handoff/SHARED.md` nếu đổi API, schema DB, GPIO hoặc quy ước liên mảng) với đủ các trường chuẩn:

```markdown
- **Updated:** YYYY-MM-DD HH:MM (+07)
- **Agent:** Antigravity | ChatGPT/Codex
- **Commit:** <sha>
- **State:** READY | IN_PROGRESS | BLOCKED_NEED_OTHER_AGENT

## Completed Since Last Sync
- <thay đổi + file> — `<lệnh kiểm chứng>` → `<kết quả>`

## Next Steps
1. <bước tiếp theo cụ thể, làm được ngay không cần hỏi lại>

## Blocker / Takeover Request
- <None | Cần agent nào, lý do thiếu công cụ/lỗi, lệnh/file cụ thể để bên kia làm tiếp>

## Cross-Stream Impact
- <None | Tác động tới API / Supabase schema / GPIO / client ở 2 mảng còn lại>
```

## Rule 3 — Ma trận năng lực & Quy tắc tiếp quản (Takeover Matrix)

| Nhóm việc | Agent ưu tiên | Khi bên còn lại tiếp quản |
| :--- | :--- | :--- |
| SolidWorks 2027 MCP, KiCad 10 MCP, mở GUI/render 3D | **Antigravity** (cục bộ) | ChatGPT viết script/mô tả sửa → đặt `BLOCKED_NEED_OTHER_AGENT` để Antigravity chạy |
| `arduino-cli` + nạp/đọc Serial `COM10` | **Antigravity** (cục bộ) | ChatGPT sửa `.ino`/`.h` → đặt `BLOCKED_NEED_OTHER_AGENT` để Antigravity compile/flash |
| Chạy `pytest`, `flutter test`, `flutter analyze`, browser kiểm chứng, Supabase/Vercel MCP | **Antigravity** (cục bộ) | ChatGPT/Codex sửa code/test; nếu không có runtime thì ghi rõ lệnh cần Antigravity chạy |
| Kiến trúc code, Python/FastAPI, Flutter/Dart, SQL migration, Arduino `.ino/.h`, KiCad script, review, docs, commit/PR qua GitHub | **Cả 2 agent** (Antigravity ↔ ChatGPT/Codex) | Bên nào còn quota/môi trường thì tiếp quản thẳng từ `Next Steps` |

## Rule 4 — 2 chế độ đồng bộ
1. **Chế độ có Git (Antigravity / Codex):** sửa trực tiếp `handoff/<stream>.md` (và `handoff/SHARED.md` nếu cần) trong **cùng commit** với code rồi push lên `origin/main`.
2. **Chế độ ChatGPT Web (không có Git push):** cuối mỗi mốc hoàn thành hoặc khi bị chặn, xuất khối fenced code block tiêu đề `SYNC-PATCH: handoff/<stream>.md` chứa nội dung mới để người dùng dán 1 lần sang Antigravity áp dụng, commit và push.

## Rule 5 — Bảo mật
**TUYỆT ĐỐI KHÔNG** ghi `.env`, `secrets.h`, JWT, OAuth client secret, password hoặc API key vào `handoff/`.
