"""Download ONNX models (VAD + speaker embedding) into ./models.

Usage: uv run python tools/download_models.py [--all]
"""

from __future__ import annotations

import argparse
import sys
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MODELS = ROOT / "models"

SPK = "https://github.com/k2-fsa/sherpa-onnx/releases/download/speaker-recongition-models/"
DEFAULT = {
    "silero_vad.onnx":
        "https://github.com/snakers4/silero-vad/raw/master/src/silero_vad/data/silero_vad.onnx",
    "3dspeaker_speech_eres2net_base_sv_zh-cn_3dspeaker_16k.onnx":
        SPK + "3dspeaker_speech_eres2net_base_sv_zh-cn_3dspeaker_16k.onnx",
}
EXTRA = {  # alternative speaker models for the comparison experiment
    "wespeaker_en_voxceleb_resnet34.onnx": SPK + "wespeaker_en_voxceleb_resnet34.onnx",
    "nemo_en_titanet_small.onnx": SPK + "nemo_en_titanet_small.onnx",
}


def fetch(name: str, url: str) -> None:
    dst = MODELS / name
    if dst.exists() and dst.stat().st_size > 0:
        print(f"ok      {name}")
        return
    tmp = dst.with_suffix(".part")
    print(f"get     {name}")
    with urllib.request.urlopen(url, timeout=120) as r, open(tmp, "wb") as f:
        while chunk := r.read(1 << 16):
            f.write(chunk)
    tmp.replace(dst)
    print(f"saved   {name} ({dst.stat().st_size / 1e6:.1f} MB)")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--all", action="store_true", help="also fetch alternative speaker models")
    args = ap.parse_args()
    MODELS.mkdir(exist_ok=True)
    todo = {**DEFAULT, **(EXTRA if args.all else {})}
    failed = 0
    for name, url in todo.items():
        try:
            fetch(name, url)
        except Exception as exc:
            print(f"FAILED  {name}: {exc}", file=sys.stderr)
            failed += 1
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
