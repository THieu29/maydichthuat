"""Generate supabase/seed_glossary.sql from data/glossary_dtvt.csv."""

from __future__ import annotations

import csv
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def q(s: str | None) -> str:
    return "'" + (s or "").replace("'", "''") + "'"


def arr(s: str | None) -> str:
    xs = [x.strip() for x in (s or "").split("|") if x.strip()]
    return "array[" + ",".join(q(x) for x in xs) + "]::text[]" if xs else "'{}'::text[]"


def build_sql(csv_path: Path) -> tuple[str, int]:
    rows = list(csv.DictReader(open(csv_path, encoding="utf-8-sig")))
    vals = [
        f"({q(r['vi'])},{q(r['en'])},{arr(r['aliases_vi'])},{arr(r['aliases_en'])},"
        f"{q(r['category'])},{q(r['note'])})"
        for r in rows if r.get("vi") and r.get("en")
    ]
    sql = (
        "delete from public.glossary_terms;\n"
        "insert into public.glossary_terms (vi,en,aliases_vi,aliases_en,category,note) values\n"
        + ",\n".join(vals)
        + "\non conflict (vi,en) do update set aliases_vi=excluded.aliases_vi, "
          "aliases_en=excluded.aliases_en, category=excluded.category, note=excluded.note;\n"
    )
    return sql, len(vals)


if __name__ == "__main__":
    sql, n = build_sql(ROOT / "data" / "glossary_dtvt.csv")
    out = ROOT / "supabase" / "seed_glossary.sql"
    out.write_text(sql, encoding="utf-8")
    print(f"wrote {n} terms -> {out}")
