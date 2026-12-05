"""Generate speech WAV files for dialogue directories under `data/dialogues/`
(Windows SAPI5 TTS when available, falling back to deterministic formant synthesis).
"""

from __future__ import annotations

import argparse
import json
import os
import subprocess
from pathlib import Path

import numpy as np

from vtrans.audio import wav as wavio

ROOT = Path(__file__).resolve().parents[1]
SR = 16000

VOICES = {
    "spk_teacher": "Microsoft David Desktop",
    "spk_student": "Microsoft Zira Desktop",
}

PROFILES = {
    "spk_teacher": (118.0, (520.0, 1480.0, 2450.0)),
    "spk_student": (195.0, (720.0, 1980.0, 2950.0)),
}

ENROLL_TEXT = {
    "spk_teacher": (
        "Hello, I am the thesis supervisor in the Department of Electronics and "
        "Telecommunications Engineering. Today we are reviewing the system design and test results."
    ),
    "spk_student": (
        "Good morning professor, I am the undergraduate student presenting the progress report "
        "on my hardware prototype, signal processing pipeline, and experimental measurements."
    ),
}


def synth_voice(
    seconds: float, f0: float, formants: tuple[float, float, float], seed: int
) -> np.ndarray:
    rng = np.random.default_rng(seed)
    n = int(seconds * SR)
    t = np.arange(n, dtype=np.float32) / SR
    phase = 2 * np.pi * f0 * t + 0.15 * np.sin(2 * np.pi * 4.5 * t)
    sig = np.zeros(n, dtype=np.float32)
    for k in range(1, 18):
        fk = k * f0
        gain = sum(np.exp(-0.5 * ((fk - fm) / (0.18 * fm)) ** 2) for fm in formants)
        sig += (gain / k) * np.sin(k * phase + rng.uniform(0, 2 * np.pi))
    env = np.clip(0.55 + 0.45 * np.sin(2 * np.pi * 4.2 * t), 0.15, 1.0)
    sig = sig * env + 0.008 * rng.standard_normal(n).astype(np.float32)
    pad = np.zeros(int(0.2 * SR), dtype=np.float32)
    return np.concatenate([pad, wavio.normalize(sig, 0.75), pad])


def collect_jobs(d_dir: Path, force: bool = False) -> list[dict]:
    enroll = d_dir / "enroll"
    enroll.mkdir(parents=True, exist_ok=True)
    raw_lines = (d_dir / "manifest.jsonl").read_text("utf-8").splitlines()
    manifest = [json.loads(x) for x in raw_lines if x.strip()]

    jobs = []
    for i, (sid, txt) in enumerate(ENROLL_TEXT.items()):
        dst = enroll / f"{sid}.wav"
        if force or not dst.exists():
            jobs.append({"sid": sid, "voice": VOICES[sid], "text": txt,
                         "dst": str(dst), "dur": 4.5, "seed": 100 + i})
    for item in manifest:
        sid = item["speaker_id"]
        txt = item["ref_text"] if item["lang"] == "en" else item["ref_translation"]
        dst = d_dir / item["audio"]
        if force or not dst.exists():
            jobs.append({"sid": sid, "voice": VOICES[sid], "text": txt,
                         "dst": str(dst), "dur": 2.6,
                         "seed": 200 + int(item["idx"]) + abs(hash(d_dir.name)) % 1000})
    return jobs


def generate_dirs(dirs: list[Path], force: bool = False) -> int:
    jobs: list[dict] = []
    for d_dir in dirs:
        jobs += collect_jobs(d_dir, force=force)
    if not jobs:
        return 0

    tmp_dir = ROOT / ".cache"
    tmp_dir.mkdir(parents=True, exist_ok=True)
    jobs_file = tmp_dir / "tts_jobs.json"
    jobs_file.write_text(json.dumps(jobs, ensure_ascii=False), encoding="utf-8")

    env = {**os.environ, "TEMP": str(tmp_dir), "TMP": str(tmp_dir)}
    ps = (
        "Add-Type -AssemblyName System.Speech; "
        "$s = New-Object System.Speech.Synthesis.SpeechSynthesizer; "
        f"$jobs = Get-Content -Raw -Encoding UTF8 '{jobs_file}' | ConvertFrom-Json; "
        "foreach ($j in $jobs) { "
        "  $s.SelectVoice($j.voice); "
        "  $s.SetOutputToWaveFile($j.dst); "
        "  $s.Speak($j.text); "
        "  $s.SetOutputToNull(); "
        "} "
        "$s.Dispose()"
    )
    subprocess.run(["powershell", "-NoProfile", "-Command", ps],
                   capture_output=True, text=True, env=env)

    pad = np.zeros(int(0.2 * SR), dtype=np.float32)
    for j in jobs:
        p = Path(j["dst"])
        if p.exists() and p.stat().st_size > 100:
            audio = wavio.decode(p.read_bytes(), SR)
            full = np.concatenate([pad, wavio.normalize(audio, 0.85), pad])
        else:
            f0, fm = PROFILES[j["sid"]]
            full = synth_voice(j["dur"], f0, fm, j["seed"])
        p.write_bytes(wavio.encode(full, SR))
    return len(jobs)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--dir", type=Path, default=None, help="Single dialogue directory (default: all)")
    ap.add_argument("--force", action="store_true", help="Regenerate existing WAV files")
    args = ap.parse_args()

    if args.dir is not None:
        dirs = [args.dir]
    else:
        dirs = sorted(p.parent for p in (ROOT / "data" / "dialogues").rglob("manifest.jsonl"))
    n = generate_dirs(dirs, force=args.force)
    print(f"generated {n} WAV files across {len(dirs)} dialogue(s)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
