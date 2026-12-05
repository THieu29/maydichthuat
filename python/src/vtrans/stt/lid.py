"""Language-identification helpers (text heuristic)."""

from __future__ import annotations

import unicodedata

from ..models import Lang

# Letters that only occur in Vietnamese orthography (vs. plain English)
_VI_CHARS = set("ăâđêôơưĂÂĐÊÔƠƯ")
_VI_TONES = {"\u0300", "\u0301", "\u0303", "\u0309", "\u0323"}  # grave acute tilde hook dot


def vi_score(text: str) -> float:
    """Fraction of alphabetic words carrying Vietnamese-specific letters or tone marks."""
    words = [w for w in text.split() if any(c.isalpha() for c in w)]
    if not words:
        return 0.0
    hits = 0
    for w in words:
        d = unicodedata.normalize("NFD", w)
        if any(c in _VI_CHARS for c in w) or any(c in _VI_TONES for c in d) or "\u0306" in d \
                or "\u0302" in d or "\u031b" in d:
            hits += 1
    return hits / len(words)


def guess_lang(text: str, prev: Lang | None = None, threshold: float = 0.3) -> Lang | None:
    """Return 'vi'/'en' from text; None when undecidable (empty text)."""
    if not text.strip():
        return None
    s = vi_score(text)
    if s >= threshold:
        return "vi"
    if s == 0.0:
        return "en"
    return prev or ("vi" if s > 0.1 else "en")
