"""Context selection, prompt construction and translation (3 experimental modes)."""

from __future__ import annotations

from dataclasses import dataclass, field

from ..llm.providers import LlmRouter
from ..models import GlossaryTerm, Lang, Mode, Turn
from .glossary import GlossaryIndex

LANG_NAME = {"vi": "Vietnamese", "en": "English"}
ROLE_NAME = {"teacher": "Lecturer", "student": "Student"}

SYSTEM_BASE = (
    "You are a professional technical interpreter in a thesis-supervision meeting between a "
    "lecturer and an undergraduate student of Electronics and Telecommunications Engineering "
    "at a Vietnamese university. Translate the utterance from {src} to {tgt}.\n"
    "Guidelines:\n"
    "1. Natural & clear phrasing: The input is a spoken transcript and may contain fillers, "
    "hesitations, or code-switching. Convey the full technical meaning in clear, natural, "
    "easy-to-understand spoken academic language. Break up long or passive clauses into "
    "direct, well-structured sentences rather than translating word-for-word.\n"
    "2. Technical precision: Preserve all quantities, units (dB, GHz, MHz, kHz, ohm, mA, V, "
    "ms, bit), part numbers (ESP32-S3, INMP441, SMA), and equations accurately. Never invent "
    "awkward word-by-word translations for standard engineering acronyms (such as I2S, DMA, "
    "SPI, I2C, UART, ADC, DAC, PWM, LDO, PCB, FPGA, FreeRTOS, FFT, FIR, IIR, SNR, BER, VNA, "
    "VSWR, S11, OFDM, QPSK).\n"
    "3. Academic register: When translating into Vietnamese, use natural university forms of "
    "address (the lecturer is 'thầy' and calls the student 'em'; the student calls the "
    "lecturer 'thầy', refers to self as 'em', and opens replies politely with 'Dạ' or "
    "'Dạ thưa thầy'). When translating into English, omit redundant Vietnamese conversational "
    "fillers ('dạ', 'ạ', 'thì là') while keeping a respectful academic tone.\n"
    "4. Output only the translation itself, with no quotes, labels, or explanations."
)


@dataclass
class TranslationRequest:
    text: str
    src: Lang
    tgt: Lang
    mode: Mode
    speaker_role: str | None = None
    history: list[Turn] = field(default_factory=list)


@dataclass
class TranslationResult:
    text: str
    model: str
    hits: list[GlossaryTerm]
    history_used: int
    messages: list[dict]


def estimate_tokens(text: str) -> int:
    return max(1, len(text) // 3)


def select_history(history: list[Turn], n: int, budget: int) -> list[Turn]:
    """Most recent `n` successful turns, oldest dropped first to fit the token budget."""
    ok = [t for t in history if t.status == "ok" and t.asr_text and t.translation][-n:] if n > 0 else []
    while ok and sum(estimate_tokens(t.asr_text or "") + estimate_tokens(t.translation or "")
                     for t in ok) > budget:
        ok.pop(0)
    return ok


def select_terms(index: GlossaryIndex | None, req: TranslationRequest, history: list[Turn],
                 top_k: int) -> list[GlossaryTerm]:
    if index is None or req.mode == "independent":
        return []
    terms = [h.term for h in index.find(req.text, req.src, top_k)]
    if req.mode == "glossary_history":
        # keep renderings of terms already used in this session consistent
        seen = {(t.vi, t.en) for t in terms}
        by_pair = {(t.vi, t.en): t for t in index.terms}
        for turn in reversed(history):
            for vi, en in turn.glossary_hits or []:
                key = (vi, en)
                if key not in seen and key in by_pair and len(terms) < top_k:
                    seen.add(key)
                    terms.append(by_pair[key])
    return terms[:top_k]


def _speaker_label(role: str | None, name: str | None = None) -> str:
    label = ROLE_NAME.get(role or "", "Speaker")
    return f"{label} ({name})" if name else label


def build_messages(req: TranslationRequest, terms: list[GlossaryTerm],
                   history: list[Turn]) -> list[dict]:
    system = SYSTEM_BASE.format(src=LANG_NAME[req.src], tgt=LANG_NAME[req.tgt])
    if terms:
        lines = "\n".join(
            f"- {t.target(req.src)} => {t.target(req.tgt)}" + (f" ({t.note})" if t.note else "")
            for t in terms
        )
        system += ("\n\nTerminology (use these target terms naturally and consistently whenever "
                   f"the source term or a variant appears):\n{lines}")
    msgs = [{"role": "system", "content": system}]
    if req.mode == "glossary_history" and history:
        lines = []
        for t in history:
            lbl = _speaker_label(t.speaker_role, t.speaker_name)
            lines.append(f"[{lbl}, {t.src_lang}] {t.asr_text}")
            lines.append(f"  -> [{t.tgt_lang}] {t.translation}")
        msgs.append({"role": "user", "content":
                     "Conversation so far (context only — use it to resolve pronouns like "
                     "'nó'/'cái này'/'khối đó'/'it'/'that stage' and keep terminology consistent; "
                     "do NOT translate it again):\n"
                     + "\n".join(lines)})
        msgs.append({"role": "assistant", "content": "Understood. Send the next utterance."})
    who = _speaker_label(req.speaker_role)
    msgs.append({"role": "user", "content":
                 f"Translate this {LANG_NAME[req.src]} utterance by the {who} into "
                 f"{LANG_NAME[req.tgt]}:\n{req.text}"})
    return msgs


def clean_output(text: str) -> str:
    t = text.strip()
    for prefix in ("Translation:", "Bản dịch:", "Dịch:"):
        if t.lower().startswith(prefix.lower()):
            t = t[len(prefix):].strip()
    if len(t) >= 2 and t[0] == t[-1] and t[0] in "\"'“”":
        t = t[1:-1].strip()
    if t.startswith("“") and t.endswith("”"):
        t = t[1:-1].strip()
    return t


class Translator:
    def __init__(self, llm: LlmRouter, glossary: GlossaryIndex | None,
                 top_k: int = 25, history_turns: int = 6, token_budget: int = 1500):
        self.llm = llm
        self.glossary = glossary
        self.top_k = top_k
        self.history_turns = history_turns
        self.token_budget = token_budget

    async def translate(self, req: TranslationRequest, history_turns: int | None = None
                        ) -> TranslationResult:
        n = self.history_turns if history_turns is None else history_turns
        history = select_history(req.history, n, self.token_budget)
        terms = select_terms(self.glossary, req, history, self.top_k)
        msgs = build_messages(req, terms, history if req.mode == "glossary_history" else [])
        max_tokens = min(1024, 64 + estimate_tokens(req.text) * 3)
        res = await self.llm.chat(msgs, max_tokens=max_tokens)
        return TranslationResult(clean_output(res.text), res.model, terms,
                                 len(history) if req.mode == "glossary_history" else 0, msgs)
