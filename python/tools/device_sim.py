"""Simulate the ESP32 desk recorder against a running vtrans server.

Streams every turn of a dialogue directory (`manifest.jsonl` + WAV files) to `POST /v1/turns`
and prints speaker ID, language, transcript, translation and latency.

Usage:
  uv run python tools/device_sim.py --dir data/dialogues/demo_01 --token <device-token>
"""

from __future__ import annotations

import argparse
import json
import time
from pathlib import Path

import httpx


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--dir", type=Path, required=True, help="dialogue folder with manifest.jsonl")
    ap.add_argument("--url", default="http://127.0.0.1:8000")
    ap.add_argument("--token", required=True, help="X-Device-Token")
    ap.add_argument("--repeat", type=int, default=1, help="repeat dialogue N times (soak test)")
    args = ap.parse_args()

    raw_lines = (args.dir / "manifest.jsonl").read_text("utf-8").splitlines()
    manifest = [json.loads(line) for line in raw_lines if line.strip()]
    headers = {"X-Device-Token": args.token, "Content-Type": "audio/wav"}
    ok = err = 0
    rtts: list[int] = []
    with httpx.Client(base_url=args.url, timeout=60.0) as client:
        for r in range(args.repeat):
            for item in manifest:
                wav = (args.dir / item["audio"]).read_bytes()
                t0 = time.perf_counter()
                resp = client.post("/v1/turns", content=wav, headers=headers)
                rtt = int((time.perf_counter() - t0) * 1000)
                rtts.append(rtt)
                if resp.status_code == 200:
                    d = resp.json()
                    ok += 1
                    print(f"[{r+1}:{item['idx']:02d}] {d.get('status')} spk={d.get('speaker')} "
                          f"lang={d.get('src_lang')}({d.get('lid_method')}) "
                          f"srv={d.get('t_total_ms')}ms rtt={rtt}ms\n"
                          f"  ASR: {d.get('asr_text')}\n  MT : {d.get('translation')}")
                else:
                    err += 1
                    print(f"[{r+1}:{item['idx']:02d}] HTTP {resp.status_code}: {resp.text}")
    rtts.sort()
    p50 = rtts[len(rtts) // 2] if rtts else 0
    p95 = rtts[int(len(rtts) * 0.95)] if rtts else 0
    print(f"\nsummary: ok={ok} err={err} rtt_p50={p50}ms rtt_p95={p95}ms")
    return 0 if err == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
