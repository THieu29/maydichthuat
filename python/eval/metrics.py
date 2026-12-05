"""Evaluation metrics for STT, speaker ID, language ID, translation, terminology and latency."""

from __future__ import annotations

import re
import unicodedata
from collections import defaultdict
from dataclasses import dataclass

import numpy as np

from vtrans.models import GlossaryTerm, Lang, other_lang
from vtrans.translate.glossary import tokenize

_PUNCT = re.compile(r"[^\w\s]", re.UNICODE)
_SPACE = re.compile(r"\s+")


def norm_asr(text: str) -> str:
    s = unicodedata.normalize("NFC", text).lower()
    s = _PUNCT.sub(" ", s)
    return _SPACE.sub(" ", s).strip()


def wer_cer(refs: list[str], hyps: list[str]) -> tuple[float, float]:
    import jiwer

    pairs = [(norm_asr(r), norm_asr(h)) for r, h in zip(refs, hyps) if norm_asr(r)]
    if not pairs:
        return 0.0, 0.0
    r, h = [p[0] for p in pairs], [p[1] for p in pairs]
    return float(jiwer.wer(r, h)), float(jiwer.cer(r, h))


def bleu_chrf(refs: list[str], hyps: list[str]) -> tuple[float, float]:
    import sacrebleu

    pairs = [(r.strip(), h.strip()) for r, h in zip(refs, hyps) if r.strip()]
    if not pairs:
        return 0.0, 0.0
    r, h = [p[0] for p in pairs], [p[1] for p in pairs]
    bleu = sacrebleu.corpus_bleu(h, [r], tokenize="13a").score
    chrf = sacrebleu.corpus_chrf(h, [r], word_order=2).score
    return float(bleu), float(chrf)


def _contains_tokens(haystack: list[str], needle: list[str]) -> bool:
    if not needle or len(needle) > len(haystack):
        return False
    n = len(needle)
    return any(haystack[i:i + n] == needle for i in range(len(haystack) - n + 1))


def matched_variant(translation: str, term: GlossaryTerm, tgt: Lang) -> str | None:
    """Return the canonical variant matched in `translation` (primary or alias), else None."""
    toks = tokenize(translation, tgt, accents=True)
    candidates = term.source(tgt)  # primary + aliases in target language
    for cand in sorted(candidates, key=len, reverse=True):
        if _contains_tokens(toks, tokenize(cand, tgt, accents=True)):
            return cand.lower()
    return None


@dataclass
class TermStats:
    total: int
    correct: int
    accuracy: float
    repeated_groups: int
    consistent_groups: int
    consistency: float


def evaluate_terms(turns: list[dict], glossary: list[GlossaryTerm]) -> TermStats:
    """`turns`: each item has `dialogue_id`, `src_lang`, `translation`, `terms` (list[[vi, en]])."""
    by_pair = {(t.vi.lower(), t.en.lower()): t for t in glossary}
    total = correct = 0
    # (dialogue_id, (vi, en), tgt_lang) -> list of surface renderings used across turns
    group_variants: dict[tuple[str, tuple[str, str], str], list[str]] = defaultdict(list)

    for item in turns:
        src: Lang = item["src_lang"]
        tgt = other_lang(src)
        hyp = item.get("translation") or ""
        for vi, en in item.get("terms") or []:
            key = (vi.lower(), en.lower())
            term = by_pair.get(key) or GlossaryTerm(vi=vi, en=en)
            total += 1
            var = matched_variant(hyp, term, tgt)
            if var is not None:
                correct += 1
            group_variants[(item.get("dialogue_id", "default"), key, tgt)].append(var or "__MISS__")

    repeated = consistent = 0
    for variants in group_variants.values():
        if len(variants) >= 2:
            repeated += 1
            if "__MISS__" not in variants and len(set(variants)) == 1:
                consistent += 1

    return TermStats(
        total=total,
        correct=correct,
        accuracy=(correct / total) if total else 1.0,
        repeated_groups=repeated,
        consistent_groups=consistent,
        consistency=(consistent / repeated) if repeated else 1.0,
    )


def compute_eer(pos_scores: list[float], neg_scores: list[float]) -> tuple[float, float]:
    """Return `(eer, threshold)` from genuine vs. impostor cosine scores."""
    if not pos_scores or not neg_scores:
        return 0.0, 0.5
    pos = np.asarray(pos_scores, dtype=np.float64)
    neg = np.asarray(neg_scores, dtype=np.float64)
    thresholds = np.unique(np.concatenate([pos, neg]))
    best_eer, best_tau, best_gap = 1.0, 0.5, 1.0
    for t in thresholds:
        fnr = float(np.mean(pos < t))
        far = float(np.mean(neg >= t))
        gap = abs(fnr - far)
        if gap <= best_gap:
            best_gap = gap
            best_eer = 0.5 * (fnr + far)
            best_tau = float(t)
    return best_eer, best_tau


def percentiles(values: list[int | float]) -> tuple[float, float]:
    if not values:
        return 0.0, 0.0
    arr = np.asarray(values, dtype=np.float64)
    return float(np.percentile(arr, 50)), float(np.percentile(arr, 95))
