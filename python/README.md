---
title: VTrans Speech Translation API
emoji: 🎙️
colorFrom: blue
colorTo: indigo
sdk: docker
app_port: 7860
---

# vtrans — Dịch vụ xử lý lượt nói Việt–Anh (Đồ án ĐT-VT)

Dịch vụ xử lý theo từng lượt nói: **Silero VAD (ONNX)** → **Nhận diện người nói (`sherpa-onnx`)** → **Xác định ngôn ngữ tự động** → **STT (Groq Whisper-large-v3 → Gemini Flash)** → **Dịch có ngữ cảnh (Groq Llama 3.3 70B → Gemini Flash)** → **Supabase (Postgres + FTS không dấu + Realtime + Storage)**.

## Chạy cục bộ

```powershell
$env:UV_CACHE_DIR = "D:\.uv-cache"
uv sync
uv run python tools/download_models.py --all
uv run ruff check src tests eval tools
uv run pytest -v
```

Tạo `.env` từ `.env.example`, sau đó khởi động server:

```powershell
uv run uvicorn vtrans.main:app_factory --factory --reload --port 8000
```

## Công cụ & Thực nghiệm

- Khởi tạo thiết bị bàn trên Supabase:
  ```powershell
  uv run python tools/provision_device.py --id desk-01 --owner <user-uuid>
  ```
- Giả lập ESP32 gửi từng lượt nói:
  ```powershell
  uv run python tools/device_sim.py --dir data/dialogues/demo_01 --token <device-token>
  ```
- So sánh 3 mô hình Speaker Embedding (`ERes2Net`, `WeSpeaker ResNet34`, `NeMo TitaNet-small`):
  ```powershell
  uv run python eval/speaker_eval.py --dialogues data/dialogues
  ```
- Thực nghiệm 3 phương án dịch (`independent`, `glossary`, `glossary_history`) trên cùng mô hình:
  ```powershell
  uv run python eval/run_eval.py --dialogues data/dialogues --source ref --out eval/results.md
  ```
