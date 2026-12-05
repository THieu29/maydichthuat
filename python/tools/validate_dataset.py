"""Validate glossary CSV and all dialogue manifests against source spotting & target matching."""

from __future__ import annotations

import json
import sys
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from eval.metrics import matched_variant  # noqa: E402
from vtrans.models import GlossaryTerm, other_lang  # noqa: E402
from vtrans.translate.glossary import GlossaryIndex, load_csv  # noqa: E402

VALID_CATEGORIES = {"dsp", "comm", "rf", "circuit", "embedded", "net", "speech", "edu"}


def validate(glossary_path: Path, dialogues_dir: Path) -> tuple[list[str], list[dict]]:
    errors: list[str] = []
    terms = load_csv(glossary_path)
    if len(terms) < 200:
        errors.append(f"Expected >= 200 glossary terms, found {len(terms)}")

    seen_pairs: set[tuple[str, str]] = set()
    by_pair: dict[tuple[str, str], GlossaryTerm] = {}
    for t in terms:
        key = (t.vi.lower(), t.en.lower())
        if key in seen_pairs:
            errors.append(f"Duplicate glossary entry: {t.vi} / {t.en}")
        seen_pairs.add(key)
        by_pair[key] = t
        if t.category not in VALID_CATEGORIES:
            errors.append(f"Invalid category '{t.category}' on {t.vi}")

    idx = GlossaryIndex(terms)
    false_hits = idx.find("I am testing the circuit today at 2 pm.", "en")
    if false_hits:
        errors.append(
            f"False-positive glossary hit on benign English: {[h.term.en for h in false_hits]}"
        )

    dirs = sorted(p.parent for p in dialogues_dir.rglob("manifest.jsonl"))
    if not dirs:
        errors.append(f"No dialogues found under {dialogues_dir}")

    summary_rows: list[dict] = []
    for d_dir in dirs:
        manifest = [
            json.loads(x) for x in (d_dir / "manifest.jsonl").read_text("utf-8").splitlines()
            if x.strip()
        ]
        sp_path = d_dir / "speakers.json"
        if not sp_path.exists():
            errors.append(f"{d_dir.name}: missing speakers.json")
        else:
            for sp in json.loads(sp_path.read_text("utf-8")):
                if not (d_dir / "enroll" / f"{sp['id']}.wav").exists():
                    errors.append(f"{d_dir.name}: missing enroll/{sp['id']}.wav")

        term_total = 0
        term_counts: Counter[tuple[str, str]] = Counter()
        lang_counts: Counter[str] = Counter()

        for item in manifest:
            turn_id = f"{d_dir.name}#{item['idx']}"
            src = item["lang"]
            tgt = other_lang(src)
            lang_counts[src] += 1

            if not (d_dir / item["audio"]).exists():
                errors.append(f"{turn_id}: missing audio file {item['audio']}")

            spotted = {(h.term.vi.lower(), h.term.en.lower())
                       for h in idx.find(item["ref_text"], src, top_k=50)}
            for vi, en in item.get("terms") or []:
                term_total += 1
                key = (vi.lower(), en.lower())
                term_counts[key] += 1
                term = by_pair.get(key)
                if term is None:
                    errors.append(f"{turn_id}: term [{vi}, {en}] missing from glossary_dtvt.csv")
                    continue
                if key not in spotted:
                    errors.append(
                        f"{turn_id}: source text ({src}) did not spot [{vi}, {en}]: "
                        f"{item['ref_text']}"
                    )
                if matched_variant(item["ref_translation"], term, tgt) is None:
                    errors.append(
                        f"{turn_id}: ref_translation ({tgt}) missing target variant for [{vi}, {en}]: "
                        f"{item['ref_translation']}"
                    )

        repeated_terms = sum(1 for c in term_counts.values() if c >= 2)
        summary_rows.append({
            "dialogue": d_dir.name,
            "turns": len(manifest),
            "vi": lang_counts["vi"],
            "en": lang_counts["en"],
            "terms": term_total,
            "repeated_terms": repeated_terms,
        })

    return errors, summary_rows


def main() -> int:
    glossary_path = ROOT / "data" / "glossary_dtvt.csv"
    dialogues_dir = ROOT / "data" / "dialogues"
    errors, rows = validate(glossary_path, dialogues_dir)

    terms = load_csv(glossary_path)
    cats = defaultdict(int)
    for t in terms:
        cats[t.category or "none"] += 1

    print(f"Glossary terms: {len(terms)} ({dict(sorted(cats.items()))})")
    print()
    print("| Dialogue | Turns | VI | EN | Term Annotations | Repeated Term Groups |")
    print("|---|---:|---:|---:|---:|---:|")
    tot = Counter()
    for r in rows:
        print(f"| `{r['dialogue']}` | {r['turns']} | {r['vi']} | {r['en']} | "
              f"{r['terms']} | {r['repeated_terms']} |")
        for k in ("turns", "vi", "en", "terms", "repeated_terms"):
            tot[k] += r[k]
    print(f"| **Total ({len(rows)} dialogues)** | **{tot['turns']}** | **{tot['vi']}** | "
          f"**{tot['en']}** | **{tot['terms']}** | **{tot['repeated_terms']}** |")

    if errors:
        print("\nVALIDATION ERRORS:")
        for e in errors:
            print(f"- {e}")
        return 1
    print("\nValidation PASSED: 0 errors.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
