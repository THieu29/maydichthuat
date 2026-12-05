"""Glossary loading and longest-match term spotting (VI/EN)."""

from __future__ import annotations

import csv
import re
import unicodedata
from dataclasses import dataclass
from pathlib import Path

from ..models import GlossaryTerm, Lang

_PUNCT = re.compile(r"[^\w\s\-+/.#]", re.UNICODE)
_SPACE = re.compile(r"\s+")
_ACRONYM = re.compile(r"^[A-Za-z0-9\-/+#.]{2,10}$")


def _is_acronym(s: str) -> bool:
    s = s.strip()
    return bool(_ACRONYM.match(s)) and any("A" <= c <= "Z" for c in s)


def _code_switch_terms(t: GlossaryTerm) -> list[str]:
    existing = {x.strip().lower() for x in t.source("vi")}
    return [
        a for a in t.aliases_en
        if _is_acronym(a) and len(a.strip()) >= 3 and a.strip().lower() not in existing
    ]


def unaccent(s: str) -> str:
    s = s.replace("đ", "d").replace("Đ", "D")
    return "".join(c for c in unicodedata.normalize("NFD", s) if unicodedata.category(c) != "Mn")


def _en_stem(tok: str) -> str:
    if len(tok) > 4 and tok.endswith("ies"):
        return tok[:-3] + "y"
    if len(tok) > 3 and tok.endswith("s") and not tok.endswith("ss"):
        return tok[:-1]
    return tok


def tokenize(text: str, lang: Lang, accents: bool = True) -> list[str]:
    s = unicodedata.normalize("NFC", text).lower()
    if not accents:
        s = unaccent(s)
    s = _PUNCT.sub(" ", s)
    toks = [t.strip(".-/") for t in _SPACE.split(s)]
    toks = [t for t in toks if t]
    if lang == "en":
        toks = [_en_stem(t) for t in toks]
    return toks


@dataclass(frozen=True)
class Hit:
    term: GlossaryTerm
    surface: str


class GlossaryIndex:
    """Index of term surfaces per language for greedy longest-match spotting."""

    def __init__(self, terms: list[GlossaryTerm]):
        self.terms = terms
        # (lang, accents) -> first token -> list[(tokens, term, surface)]
        self._idx: dict[tuple[str, bool], dict[str, list]] = {}
        for lang in ("vi", "en"):
            for accents in (True, False):
                table: dict[str, list] = {}
                for t in terms:
                    surfaces = list(t.source(lang))  # type: ignore[arg-type]
                    if lang == "vi" and accents:
                        surfaces += _code_switch_terms(t)
                    for surf in surfaces:
                        if _is_acronym(surf) and len(surf.strip()) <= 2:
                            continue  # avoid lowercase 2-letter collisions (e.g. "am", "pm", "lo")
                        toks = tokenize(surf, lang, accents)  # type: ignore[arg-type]
                        # unaccented matching only for multi-syllable VI terms (avoid false hits)
                        if not toks or (not accents and (lang == "en" or len(toks) < 2)):
                            continue
                        table.setdefault(toks[0], []).append((toks, t, surf))
                for v in table.values():
                    v.sort(key=lambda x: len(x[0]), reverse=True)
                self._idx[(lang, accents)] = table

    def __len__(self) -> int:
        return len(self.terms)

    def find(self, text: str, lang: Lang, top_k: int = 25) -> list[Hit]:
        hits: list[Hit] = []
        seen: set[int] = set()
        for accents in (True, False):
            toks = tokenize(text, lang, accents)
            table = self._idx[(lang, accents)]
            if not table:
                continue
            i = 0
            while i < len(toks):
                matched = 0
                for cand, term, surf in table.get(toks[i], ()):
                    n = len(cand)
                    if toks[i:i + n] == cand:
                        if id(term) not in seen:
                            seen.add(id(term))
                            hits.append(Hit(term, surf))
                        matched = n
                        break
                i += matched or 1
        return hits[:top_k]


def load_csv(path: Path) -> list[GlossaryTerm]:
    """CSV columns: vi,en,aliases_vi,aliases_en,category,note (aliases separated by '|')."""
    out = []
    with open(path, encoding="utf-8-sig", newline="") as f:
        for row in csv.DictReader(f):
            vi, en = (row.get("vi") or "").strip(), (row.get("en") or "").strip()
            if not vi or not en:
                continue
            split = lambda s: [a.strip() for a in (s or "").split("|") if a.strip()]  # noqa: E731
            out.append(GlossaryTerm(vi=vi, en=en, aliases_vi=split(row.get("aliases_vi")),
                                    aliases_en=split(row.get("aliases_en")),
                                    category=(row.get("category") or "").strip() or None,
                                    note=(row.get("note") or "").strip() or None))
    return out
