"""Run the 3-mode translation experiment (`independent`, `glossary`, `glossary_history`).

Supports:
  --source ref : use reference transcripts (isolates translation quality from ASR errors)
  --source asr : run full audio -> VAD -> speaker ID -> STT -> translation pipeline
  disk cache in .cache/ so repeated runs are deterministic and free of quota cost.

Usage:
  uv run python eval/run_eval.py --dialogues data/dialogues --source ref --out eval/results.md
"""

from __future__ import annotations

import argparse
import asyncio
import hashlib
import json
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from eval.metrics import bleu_chrf, evaluate_terms, percentiles, wer_cer  # noqa: E402
from vtrans.config import ROOT, Settings, get_settings  # noqa: E402
from vtrans.llm.providers import LlmProvider, LlmResult, LlmRouter  # noqa: E402
from vtrans.models import MODES, Mode, Session, Speaker, Turn, other_lang  # noqa: E402
from vtrans.pipeline import Pipeline  # noqa: E402
from vtrans.repo.base import MemoryRepo  # noqa: E402
from vtrans.services import build_embedder, build_llm, build_stt, build_vad  # noqa: E402
from vtrans.translate.glossary import GlossaryIndex, load_csv  # noqa: E402
from vtrans.translate.translator import TranslationRequest, Translator  # noqa: E402


class CachedLlm:
    def __init__(self, inner: LlmProvider, cache_dir: Path):
        self.inner = inner
        self.name = inner.name
        self.dir = cache_dir / "llm"
        self.dir.mkdir(parents=True, exist_ok=True)

    async def chat(self, messages: list[dict], max_tokens: int = 512) -> LlmResult:
        key = hashlib.sha256(
            json.dumps({"m": self.name, "msgs": messages, "max": max_tokens},
                       ensure_ascii=False, sort_keys=True).encode()
        ).hexdigest()
        f = self.dir / f"{key}.json"
        if f.exists():
            d = json.loads(f.read_text("utf-8"))
            return LlmResult(text=d["text"], model=d["model"])
        res = await self.inner.chat(messages, max_tokens=max_tokens)
        f.write_text(json.dumps({"text": res.text, "model": res.model}, ensure_ascii=False), "utf-8")
        return res


async def eval_dialogue_ref(d_dir: Path, mode: Mode, translator: Translator,
                            history_turns: int) -> list[dict]:
    manifest = [json.loads(x) for x in (d_dir / "manifest.jsonl").read_text("utf-8").splitlines()
                if x.strip()]
    history: list[Turn] = []
    out: list[dict] = []
    for item in manifest:
        src = item["lang"]
        tgt = other_lang(src)
        t0 = time.perf_counter()
        res = await translator.translate(
            TranslationRequest(
                text=item["ref_text"], src=src, tgt=tgt, mode=mode,
                speaker_role=item.get("role"), history=history,
            ),
            history_turns=history_turns,
        )
        mt_ms = int((time.perf_counter() - t0) * 1000)
        turn = Turn(
            id=f"{d_dir.name}-{item['idx']}", session_id=d_dir.name, idx=item["idx"],
            status="ok", speaker_role=item.get("role"), src_lang=src, tgt_lang=tgt,
            asr_text=item["ref_text"], translation=res.text, mode=mode, llm_model=res.model,
            glossary_hits=[[h.vi, h.en] for h in res.hits], t_mt_ms=mt_ms, t_total_ms=mt_ms,
        )
        history.append(turn)
        out.append({
            "dialogue_id": d_dir.name, "idx": item["idx"], "mode": mode,
            "src_lang": src, "pred_lang": src,
            "speaker_id": item.get("speaker_id"), "pred_speaker_id": item.get("speaker_id"),
            "ref_text": item["ref_text"], "asr_text": item["ref_text"],
            "ref_translation": item["ref_translation"], "translation": res.text,
            "terms": item.get("terms") or [], "hits": turn.glossary_hits,
            "history_used": res.history_used, "t_mt_ms": mt_ms, "t_total_ms": mt_ms,
        })
    return out


async def eval_dialogue_asr(d_dir: Path, mode: Mode, s: Settings, glossary: list,
                            llm_router: LlmRouter) -> list[dict]:
    repo = MemoryRepo(glossary=glossary)
    translator = Translator(llm_router, GlossaryIndex(glossary), top_k=s.glossary_top_k,
                            history_turns=s.history_turns, token_budget=s.history_token_budget)
    pipe = Pipeline(s, repo, build_vad(s), build_stt(s), translator, build_embedder(s))

    manifest = [json.loads(x) for x in (d_dir / "manifest.jsonl").read_text("utf-8").splitlines()
                if x.strip()]
    speakers: list[Speaker] = []
    meta_path = d_dir / "speakers.json"
    if meta_path.exists():
        for sp in json.loads(meta_path.read_text("utf-8")):
            speakers.append(Speaker(**sp))
    sess = Session(id=d_dir.name, title=d_dir.name, translate_mode=mode, history_turns=s.history_turns)
    repo.add_session(sess, speakers)

    enroll_dir = d_dir / "enroll"
    if enroll_dir.exists() and pipe.embedder is not None:
        for wav_file in sorted(enroll_dir.glob("*.wav")):
            if wav_file.stem in repo.speakers:
                await pipe.enroll(wav_file.stem, wav_file.read_bytes(), min_speech_s=1.0)

    out: list[dict] = []
    for item in manifest:
        wav_bytes = (d_dir / item["audio"]).read_bytes()
        turn = await pipe.process(sess, wav_bytes, store_audio=False)
        out.append({
            "dialogue_id": d_dir.name, "idx": item["idx"], "mode": mode,
            "src_lang": item["lang"], "pred_lang": turn.src_lang,
            "speaker_id": item.get("speaker_id"), "pred_speaker_id": turn.speaker_id,
            "ref_text": item["ref_text"], "asr_text": turn.asr_text or "",
            "ref_translation": item["ref_translation"], "translation": turn.translation or "",
            "terms": item.get("terms") or [], "hits": turn.glossary_hits or [],
            "t_mt_ms": turn.t_mt_ms or 0, "t_total_ms": turn.t_total_ms or 0,
        })
    await pipe.drain()
    return out


def summarize_mode(mode: Mode, rows: list[dict], glossary: list) -> dict:
    refs_asr = [r["ref_text"] for r in rows]
    hyps_asr = [r["asr_text"] for r in rows]
    wer, cer = wer_cer(refs_asr, hyps_asr)

    refs_mt = [r["ref_translation"] for r in rows]
    hyps_mt = [r["translation"] for r in rows]
    bleu, chrf = bleu_chrf(refs_mt, hyps_mt)

    vi_en = [r for r in rows if r["src_lang"] == "vi"]
    en_vi = [r for r in rows if r["src_lang"] == "en"]
    bleu_vi_en, chrf_vi_en = bleu_chrf([r["ref_translation"] for r in vi_en],
                                       [r["translation"] for r in vi_en])
    bleu_en_vi, chrf_en_vi = bleu_chrf([r["ref_translation"] for r in en_vi],
                                       [r["translation"] for r in en_vi])

    tstats = evaluate_terms(rows, glossary)
    lid_ok = sum(1 for r in rows if r["pred_lang"] == r["src_lang"])
    spk_rows = [r for r in rows if r.get("speaker_id")]
    spk_ok = sum(1 for r in spk_rows if r.get("pred_speaker_id") == r.get("speaker_id"))
    p50, p95 = percentiles([r["t_total_ms"] for r in rows])

    return {
        "mode": mode, "turns": len(rows),
        "lid_acc": round(lid_ok / len(rows), 4) if rows else 0.0,
        "spk_acc": round(spk_ok / len(spk_rows), 4) if spk_rows else 1.0,
        "wer": round(wer, 4), "cer": round(cer, 4),
        "bleu": round(bleu, 2), "chrf": round(chrf, 2),
        "bleu_vi_en": round(bleu_vi_en, 2), "chrf_vi_en": round(chrf_vi_en, 2),
        "bleu_en_vi": round(bleu_en_vi, 2), "chrf_en_vi": round(chrf_en_vi, 2),
        "term_acc": round(tstats.accuracy * 100, 1),
        "term_hits": f"{tstats.correct}/{tstats.total}",
        "term_consistency": round(tstats.consistency * 100, 1),
        "p50_ms": round(p50, 1), "p95_ms": round(p95, 1),
    }


def render_markdown(summaries: list[dict], all_rows: dict[Mode, list[dict]]) -> str:
    hdr = (
        "| Mode | Turns | BLEU | chrF++ | BLEU (VI→EN) | BLEU (EN→VI) "
        "| Term Acc (%) | Term Consistency (%) | WER | CER | Latency p50/p95 (ms) |"
    )
    lines = [
        "# Evaluation Results — 3 Translation Context Modes",
        "",
        hdr,
        "|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|",
    ]
    for s in summaries:
        lines.append(
            f"| `{s['mode']}` | {s['turns']} | **{s['bleu']:.2f}** | {s['chrf']:.2f} | "
            f"{s['bleu_vi_en']:.2f} | {s['bleu_en_vi']:.2f} | "
            f"**{s['term_acc']:.1f}%** ({s['term_hits']}) | "
            f"**{s['term_consistency']:.1f}%** | {s['wer']:.3f} | {s['cer']:.3f} | "
            f"{s['p50_ms']:.0f} / {s['p95_ms']:.0f} |"
        )
    lines += ["", "## Qualitative Diff Examples", ""]
    base_rows = all_rows.get("independent") or []
    for i, r0 in enumerate(base_rows[:10]):
        r1 = (all_rows.get("glossary") or [r0])[i]
        r2 = (all_rows.get("glossary_history") or [r0])[i]
        if len({r0["translation"], r1["translation"], r2["translation"]}) > 1:
            lines += [
                f"### Turn {r0['dialogue_id']}#{r0['idx']} (`{r0['src_lang']}`)",
                f"- **Source**: {r0['asr_text']}",
                f"- **Reference**: {r0['ref_translation']}",
                f"- `independent`: {r0['translation']}",
                f"- `glossary`: {r1['translation']}",
                f"- `glossary_history`: {r2['translation']}",
                "",
            ]
    return "\n".join(lines)


async def run() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--dialogues", type=Path, default=ROOT / "data" / "dialogues")
    ap.add_argument("--glossary", type=Path, default=ROOT / "data" / "glossary_dtvt.csv")
    ap.add_argument("--modes", default="independent,glossary,glossary_history")
    ap.add_argument("--source", choices=("ref", "asr"), default="ref")
    ap.add_argument("--out", type=Path, default=ROOT / "eval" / "results.md")
    args = ap.parse_args()

    s = get_settings().model_copy(update={"eval_mode": True})
    glossary = load_csv(args.glossary)
    base_llm = build_llm(s)
    cached_providers = [CachedLlm(p, s.cache_dir) for p in base_llm.providers[:1]]
    llm = LlmRouter(cached_providers, allow_fallback=False)
    translator = Translator(llm, GlossaryIndex(glossary), top_k=s.glossary_top_k,
                            history_turns=s.history_turns, token_budget=s.history_token_budget)

    dirs = sorted(p.parent for p in args.dialogues.rglob("manifest.jsonl"))
    modes: list[Mode] = [m.strip() for m in args.modes.split(",") if m.strip() in MODES]  # type: ignore[misc]

    summaries = []
    all_rows: dict[Mode, list[dict]] = {}
    for m in modes:
        rows: list[dict] = []
        for d in dirs:
            if args.source == "ref":
                rows += await eval_dialogue_ref(d, m, translator, s.history_turns)
            else:
                rows += await eval_dialogue_asr(d, m, s, glossary, llm)
        all_rows[m] = rows
        summaries.append(summarize_mode(m, rows, glossary))

    md = render_markdown(summaries, all_rows)
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(md, "utf-8")
    print(md)
    return 0


if __name__ == "__main__":
    raise SystemExit(asyncio.run(run()))
