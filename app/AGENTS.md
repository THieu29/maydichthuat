# Quy tắc Bắt buộc: Áp dụng Toàn bộ Hệ sinh thái Skill Đã Cài đặt

> **Priority Rule:** Workspace files (`./AGENTS.md`, `./.agents/skills/`) always override Global files (`~/.gemini/GEMINI.md`, `~/.agents/skills/`) on conflict. All skill paths resolve to a Single Source of Truth via Directory Junction.

Mọi yêu cầu, thiết kế, chỉnh sửa code, gỡ lỗi và phản hồi trong dự án này **BẮT BUỘC** phải tuân thủ đồng thời 5 bộ kỹ năng đã cài đặt tại `./.agents/skills/`:

1. **Phong cách & Thực thi (`ponytail` + `caveman`):** Trả lời thẳng trọng tâm ở dòng đầu, không rào đón, giữ nguyên tuyệt đối thông số kỹ thuật, kiểm tra trước khi sửa (`investigate-first`), sửa gọn (`surgical-patch`), chạy test trước khi dừng (`verify-and-stop`), và kết thúc bằng 1–2 dòng nêu rõ phần *Chưa kiểm tra* + *Rủi ro*.
2. **Giao diện (`pbakaus/impeccable` + `ui-ux-pro-max` + `frontend-ui-engineering`):** Tuân thủ tiêu chuẩn Impeccable và `D:\hieu\app\design-system\ai-meeting-interpreter\MASTER.md`. Không dùng emoji làm icon UI (chỉ dùng SVG/Material Icons), đảm bảo vùng chạm `>= 44px`, `:focus-visible`, `prefers-reduced-motion` và CSS biến ngữ nghĩa.
3. **Chất lượng Code & Bảo mật (`addyosmani/agent-skills`):** Áp dụng `code-simplification`, `code-review-and-quality` (5 trục), `security-and-hardening` (`html.escape()`, bảo vệ `.env`/`serverkey.json`), `api-and-interface-design` và `debugging-and-error-recovery`.
4. **Định tuyến AI & Chịu lỗi (`OmniRoute` skills):** Luôn duy trì cơ chế auto-fallback đa model (`omni-resilience`, `omni-combos-routing`) và tối ưu prompt/token (`omni-compression`).
5. **Kích hoạt theo ngữ cảnh:** Đọc `./.agents/skills/<skill>/SKILL.md` tương ứng trước khi thực hiện tác vụ chuyên sâu.

## Bộ skill đã chọn cho dự án (12/11/2026)

Danh sách 29 skill tại `tasks/skills-selection.json` và `skills-lock.json` là bộ ưu tiên cho Flutter, FastAPI, firmware và thực nghiệm. Các nguyên tắc chất lượng trên được áp dụng theo tác vụ; chỉ đọc skill liên quan. `.agents/skills` là junction tới thư viện dùng chung, nên số thư mục ở đó có thể lớn hơn danh sách project. Skill ngoài danh sách chỉ dùng khi người dùng gọi rõ hoặc phạm vi công việc thay đổi.

## Đánh giá & Tích hợp Repo Tham khảo (23/11/2026)

1. **`mattpocock/skills` (MIT, clone tại `third_party/mattpocock-skills/`):** **Phù hợp & đã áp dụng bổ sung.** Bộ skill nhỏ gọn, độc lập nền tảng; áp dụng các phần bổ trợ chưa trùng lặp với `./.agents/skills/` gồm `domain-modeling`, `improve-codebase-architecture`, `diagnosing-bugs`, `grill-me`, `handoff`, `to-spec` và `writing-for-agents` (cùng luồng TDD/review sẵn có).
2. **`github/spec-kit` (MIT):** **Không clone vào repo dự án.** `spec-kit` định hướng khởi tạo dự án mới bằng bộ CLI Python `.specify/` và template spec/plan/tasks nặng tính quy trình, trùng lặp với `spec-driven-development`, `planning-and-task-breakdown`, `AGENTS.md` và `docs/final-checklist.md` đang vận hành ổn định trong workspace.

Giữ `omni-resilience`, `omni-combos-routing`, `omni-compression` cho tích hợp OmniRoute. Theo kế hoạch nghiên cứu, chế độ vận hành có fallback và ghi model thực tế; chế độ thực nghiệm khóa model, retry hữu hạn và ghi lỗi.

## Đồng bộ 2 Agent (Antigravity ↔ ChatGPT/Codex)

Trước khi bắt đầu, đọc `../handoff/PROTOCOL.md`, `../handoff/SHARED.md` và `../handoff/app.md`. Sau mỗi mốc hoàn thành hoặc khi gặp giới hạn công cụ/quota, cập nhật `../handoff/app.md` (và `../handoff/SHARED.md` nếu đổi API/schema client phụ thuộc) trong cùng commit & push lên `origin/main`; nếu không có quyền push Git, xuất khối `SYNC-PATCH: handoff/app.md` để bên còn lại áp dụng. Không bao giờ ghi `.env`, `secrets.h`, token hay API key vào `handoff/`.

## VTrans UI
Khi sửa giao diện, đọc skills/vtrans-ui/SKILL.md trong app. Dùng affectUI và Lucian UX/UI Prompt để tham khảo tương tác. Thử Motion và Anime.js tại tools/ui-lab. Trong Flutter dùng widget Dart tương đương, tôn trọng giảm chuyển động và kiểm tra truy cập bàn phím.

## Tổng kết ngày khi usage còn 5%

Khi hạn mức sử dụng còn **5% hoặc ít hơn**, lập tức cập nhật bàn giao và gửi người dùng bản tóm tắt công việc đã hoàn thành trong ngày theo giờ Việt Nam. Áp dụng Rule 6 trong `handoff/PROTOCOL.md`.
