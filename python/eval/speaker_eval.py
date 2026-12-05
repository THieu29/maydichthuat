"""Compare speaker embedding models on dialogue directories (accuracy, EER, latency).

Usage:
  uv run python eval/speaker_eval.py --dialogues data/dialogues
"""

from __future__ import annotations

import argparse
import json
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from eval.metrics import compute_eer, percentiles  # noqa: E402
from vtrans.audio import wav as wavio  # noqa: E402
from vtrans.config import get_settings  # noqa: E402
from vtrans.models import Speaker  # noqa: E402
from vtrans.speaker.embedder import SherpaEmbedder, cosine, match  # noqa: E402

CANDIDATES = (
    "3dspeaker_speech_eres2net_base_sv_zh-cn_3dspeaker_16k.onnx",
    "wespeaker_en_voxceleb_resnet34.onnx",
    "nemo_en_titanet_small.onnx",
)


def evaluate_model(model_path: Path, dialogues: list[Path], tau: float, margin: float) -> dict:
    emb = SherpaEmbedder(model_path)
    pos, neg, times = [], [], []
    total = correct = confident_correct = confident_total = 0

    for d in dialogues:
        raw_lines = (d / "manifest.jsonl").read_text("utf-8").splitlines()
        manifest = [json.loads(x) for x in raw_lines if x.strip()]
        speakers: list[Speaker] = []
        enroll_dir = d / "enroll"
        if enroll_dir.exists():
            for wav_file in sorted(enroll_dir.glob("*.wav")):
                sid = wav_file.stem
                audio = wavio.decode(wav_file.read_bytes())
                vec = emb.embed(audio).astype(float).tolist()
                speakers.append(Speaker(id=sid, name=sid, lang="auto", emb_model=emb.name,
                                        emb_enrolled=vec, emb_current=vec))
        for item in manifest:
            audio = wavio.decode((d / item["audio"]).read_bytes())
            t0 = time.perf_counter()
            v = emb.embed(audio)
            times.append(int((time.perf_counter() - t0) * 1000))
            gt = item.get("speaker_id") or item.get("speaker")
            for sp in speakers:
                s = cosine(v, sp.emb_enrolled)  # type: ignore[arg-type]
                (pos if sp.id == gt else neg).append(s)
            m = match(v, speakers, emb.name)
            total += 1
            if m.speaker and m.speaker.id == gt:
                correct += 1
            if m.speaker and m.score >= tau and m.margin >= margin:
                confident_total += 1
                if m.speaker.id == gt:
                    confident_correct += 1

    eer, eer_tau = compute_eer(pos, neg)
    p50, p95 = percentiles(times)
    return {
        "model": model_path.stem,
        "turns": total,
        "top1_acc": round(correct / total, 4) if total else 0.0,
        "confident_rate": round(confident_total / total, 4) if total else 0.0,
        "confident_acc": round(confident_correct / confident_total, 4) if confident_total else 0.0,
        "eer": round(eer, 4),
        "eer_tau": round(eer_tau, 3),
        "p50_ms": round(p50, 1),
        "p95_ms": round(p95, 1),
    }


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--dialogues", type=Path, default=Path("data/dialogues"))
    args = ap.parse_args()
    s = get_settings()
    dirs = sorted(p.parent for p in args.dialogues.rglob("manifest.jsonl"))
    rows = []
    for name in CANDIDATES:
        path = s.models_dir / name
        if path.exists():
            rows.append(evaluate_model(path, dirs, s.spk_tau, s.spk_margin))
    for r in rows:
        print(json.dumps(r, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
