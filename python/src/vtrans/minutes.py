"""Meeting summary & structured Markdown minutes generator (LLM + deterministic fallback)."""

from __future__ import annotations

import json
import logging
import re
from dataclasses import dataclass
from datetime import datetime, timezone
from typing import Literal

from .llm.providers import LlmRouter
from .models import Session, Speaker, Turn

log = logging.getLogger(__name__)
Locale = Literal["vi", "en"]

_MAX_TRANSCRIPT_CHARS = 24_000
_ACTION_RE = re.compile(
    r"\b(cần|nên|sẽ|hãy|kiểm tra|đo lại|thử lại|cập nhật|hoàn thiện|bổ sung|"
    r"tuần sau|buổi sau|tiếp theo|should|need to|will|please|check|measure|"
    r"verify|update|next|action|follow up)\b",
    re.IGNORECASE,
)


@dataclass(frozen=True)
class GeneratedMinutes:
    summary: str
    minutes_md: str
    summarized_at: str
    model: str | None = None


def _role_name(role: str | None, is_vi: bool) -> str:
    if role == "teacher":
        return "Giảng viên" if is_vi else "Lecturer"
    if role == "student":
        return "Sinh viên" if is_vi else "Student"
    return "Người nói" if is_vi else "Speaker"


def _valid_turns(turns: list[Turn]) -> list[Turn]:
    valid = [
        t for t in turns
        if t.status == "ok" and ((t.asr_text or "").strip() or (t.translation or "").strip())
    ]
    valid.sort(key=lambda t: t.idx)
    return valid


def _speaker_label(turn: Turn, by_id: dict[str, Speaker], is_vi: bool) -> str:
    sp = by_id.get(turn.speaker_id or "")
    name = (sp.name if sp else None) or turn.speaker_name
    role = (sp.role if sp else None) or turn.speaker_role
    if not name:
        return "Người nói" if is_vi else "Speaker"
    return f"{name} ({_role_name(role, is_vi)})"


def _preferred_text(t: Turn, is_vi: bool) -> str:
    target = "vi" if is_vi else "en"
    if t.src_lang == target and (t.asr_text or "").strip():
        return (t.asr_text or "").strip()
    if t.tgt_lang == target and (t.translation or "").strip():
        return (t.translation or "").strip()
    return (t.translation or t.asr_text or "").strip()


def _collect_terms(valid: list[Turn]) -> list[tuple[str, str, int]]:
    counts: dict[tuple[str, str], int] = {}
    labels: dict[tuple[str, str], tuple[str, str]] = {}
    for t in valid:
        for hit in t.glossary_hits or []:
            if len(hit) < 2:
                continue
            key = (hit[0].lower(), hit[1].lower())
            counts[key] = counts.get(key, 0) + 1
            labels[key] = (hit[0], hit[1])
    ranked = sorted(counts.items(), key=lambda kv: kv[1], reverse=True)
    return [(labels[k][0], labels[k][1], n) for k, n in ranked[:12]]


def build_minutes_messages(
    session: Session,
    turns: list[Turn],
    speakers: list[Speaker],
    locale: Locale = "vi",
) -> list[dict[str, str]]:
    is_vi = locale == "vi"
    by_id = {sp.id: sp for sp in speakers}
    valid = _valid_turns(turns)
    terms = _collect_terms(valid)

    lines: list[str] = []
    used = 0
    for t in valid:
        who = _speaker_label(t, by_id, is_vi)
        direction = f"{(t.src_lang or '?').upper()}->{(t.tgt_lang or '?').upper()}"
        line = (
            f"#{t.idx:02d} [{who} | {direction}]\n"
            f"  Original: {(t.asr_text or '').strip()}\n"
            f"  Translation: {(t.translation or '').strip()}"
        )
        if used + len(line) > _MAX_TRANSCRIPT_CHARS and lines:
            lines.append("... [truncated middle turns] ...")
            break
        lines.append(line)
        used += len(line)

    term_block = ", ".join(f"{vi} ({en})" for vi, en, _ in terms) if terms else "None"
    lang_note = (
        "Write BOTH 'summary' and 'minutes_md' in clear, professional Vietnamese."
        if is_vi else
        "Write BOTH 'summary' and 'minutes_md' in clear, professional English."
    )
    heading_spec = (
        "# BIÊN BẢN CUỘC HỌP\n"
        "## 1. Thông tin chung\n"
        "## 2. Thành phần tham dự\n"
        "## 3. Tóm tắt nội dung\n"
        "## 4. Các điểm thảo luận chính\n"
        "## 5. Hành động & việc cần theo dõi\n"
        "## 6. Thuật ngữ kỹ thuật nổi bật"
        if is_vi else
        "# MEETING MINUTES\n"
        "## 1. General Information\n"
        "## 2. Participants\n"
        "## 3. Executive Summary\n"
        "## 4. Key Discussion Points\n"
        "## 5. Action Items & Follow-Ups\n"
        "## 6. Key Technical Terminology"
    )
    system = (
        "You are an expert technical secretary for bilingual Vietnamese-English "
        "electronics and telecommunications meetings. "
        f"{lang_note} "
        "Ground every statement strictly in the provided transcript; never invent facts, "
        "metrics, dates, or action items that were not spoken. "
        'Return ONLY a valid JSON object with exactly two string keys: '
        '"summary" (3-5 concise sentences summarizing goal, decisions, and next steps) and '
        '"minutes_md" (complete structured Markdown meeting minutes following the headings below).\n\n'
        f"Required Markdown structure:\n{heading_spec}"
    )
    user = (
        f"Session title: {session.title}\n"
        f"Session ID: {session.id}\n"
        f"Translation mode: {session.translate_mode}\n"
        f"Completed turns: {len(valid)} / {len(turns)}\n"
        f"Detected technical terms: {term_block}\n\n"
        f"Transcript:\n" + "\n".join(lines)
    )
    return [{"role": "system", "content": system}, {"role": "user", "content": user}]


def parse_minutes_response(raw: str) -> tuple[str, str] | None:
    text = raw.strip()
    if text.startswith("```"):
        text = re.sub(r"^```(?:json)?\s*", "", text)
        text = re.sub(r"\s*```$", "", text)
    start = text.find("{")
    end = text.rfind("}")
    if start < 0 or end <= start:
        return None
    try:
        obj = json.loads(text[start : end + 1])
    except json.JSONDecodeError:
        return None
    if not isinstance(obj, dict):
        return None
    summary = obj.get("summary")
    minutes_md = obj.get("minutes_md")
    if (
        isinstance(summary, str)
        and summary.strip()
        and isinstance(minutes_md, str)
        and minutes_md.strip()
    ):
        return summary.strip(), minutes_md.strip()
    return None


def fallback_minutes(
    session: Session,
    turns: list[Turn],
    speakers: list[Speaker],
    locale: Locale = "vi",
    now: datetime | None = None,
) -> GeneratedMinutes:
    is_vi = locale == "vi"
    ts = (now or datetime.now(timezone.utc)).astimezone(timezone.utc).isoformat()
    by_id = {sp.id: sp for sp in speakers}
    valid = _valid_turns(turns)
    terms = _collect_terms(valid)

    participants: dict[str, int] = {}
    vi_en = en_vi = 0
    for t in valid:
        who = _speaker_label(t, by_id, is_vi)
        participants[who] = participants.get(who, 0) + 1
        if t.src_lang == "vi":
            vi_en += 1
        elif t.src_lang == "en":
            en_vi += 1

    actions = [
        t for t in valid
        if _ACTION_RE.search(f"{t.asr_text or ''} {t.translation or ''}")
    ][:6]

    if not valid:
        summary = (
            f'Cuộc họp "{session.title}" hiện chưa có lượt nói hoàn tất nào để tổng hợp.'
            if is_vi else
            f'Meeting "{session.title}" has no completed turns to summarize yet.'
        )
    else:
        parts = [
            (
                f'Cuộc họp "{session.title}" ghi nhận {len(valid)} lượt trao đổi hoàn tất '
                f"({vi_en} lượt VI → EN, {en_vi} lượt EN → VI) với {len(participants)} người tham gia."
                if is_vi else
                f'Meeting "{session.title}" recorded {len(valid)} completed turns '
                f"({vi_en} VI → EN, {en_vi} EN → VI) across {len(participants)} participant(s)."
            )
        ]
        if terms:
            top_str = ", ".join(f"{vi} ({en})" for vi, en, _ in terms[:6])
            parts.append(
                f"Chủ đề & thuật ngữ trọng tâm: {top_str}."
                if is_vi else
                f"Key technical topics: {top_str}."
            )
        summary = "\n".join(parts)

    md: list[str] = [
        "# BIÊN BẢN CUỘC HỌP" if is_vi else "# MEETING MINUTES",
        "",
        "## 1. Thông tin chung" if is_vi else "## 1. General Information",
        f"- **{'Chủ đề' if is_vi else 'Title'}:** {session.title}",
        f"- **{'Mã phiên' if is_vi else 'Session ID'}:** `{session.id}`",
        f"- **{'Thời điểm lập biên bản (UTC)' if is_vi else 'Minutes generated (UTC)'}:** {ts}",
        f"- **{'Tổng số lượt hoàn tất' if is_vi else 'Completed turns'}:** {len(valid)} / {len(turns)}",
        "",
        "## 2. Thành phần tham dự" if is_vi else "## 2. Participants",
    ]
    if not participants:
        md.append("- Chưa xác định người tham dự." if is_vi else "- No participants recorded.")
    else:
        for who, count in participants.items():
            md.append(
                f"- {who}: {count} lượt phát biểu" if is_vi else f"- {who}: {count} turn(s)"
            )
    md += [
        "",
        "## 3. Tóm tắt nội dung" if is_vi else "## 3. Executive Summary",
        summary,
        "",
        "## 4. Hành động & điểm cần theo dõi" if is_vi else "## 4. Action Items & Follow-Ups",
    ]
    if not actions:
        md.append(
            "- Chưa phát hiện yêu cầu/hành động cụ thể nào trong biên bản."
            if is_vi else
            "- No explicit action items detected in the transcript."
        )
    else:
        for t in actions:
            who = _speaker_label(t, by_id, is_vi)
            md.append(f"- **[#{t.idx:02d} · {who}]** {_preferred_text(t, is_vi)}")
    if terms:
        md += [
            "",
            "## 5. Thuật ngữ kỹ thuật ĐT–VT nổi bật" if is_vi else "## 5. Key Engineering Terminology",
            "| Thuật ngữ (VI) | Thuật ngữ (EN) | Số lần |" if is_vi else "| Vietnamese | English | Count |",
            "|---|---|---:|",
        ]
        for vi, en, n in terms[:10]:
            md.append(f"| {vi} | {en} | {n} |")

    return GeneratedMinutes(summary=summary, minutes_md="\n".join(md).strip(), summarized_at=ts, model=None)


async def generate_meeting_minutes(
    llm: LlmRouter | None,
    session: Session,
    turns: list[Turn],
    speakers: list[Speaker],
    locale: Locale = "vi",
) -> GeneratedMinutes:
    now = datetime.now(timezone.utc)
    ts = now.isoformat()
    valid = _valid_turns(turns)
    if not valid or llm is None:
        return fallback_minutes(session, turns, speakers, locale=locale, now=now)
    messages = build_minutes_messages(session, turns, speakers, locale=locale)
    try:
        res = await llm.chat(messages, max_tokens=2048)
        parsed = parse_minutes_response(res.text)
        if parsed is not None:
            summary, minutes_md = parsed
            return GeneratedMinutes(
                summary=summary,
                minutes_md=minutes_md,
                summarized_at=ts,
                model=res.model,
            )
        log.warning("LLM minutes response was not valid JSON; using deterministic fallback")
    except Exception as exc:
        log.warning("LLM minutes generation failed (%s); using deterministic fallback", exc)
    return fallback_minutes(session, turns, speakers, locale=locale, now=now)
