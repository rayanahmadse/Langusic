"""Identify the language a song is sung in from its lyrics (LY-02, S2-7).

Runs offline. When the text is too short or the result is uncertain the answer is None,
and the app asks the learner to pick the language: a wrong language is never shown as certain.
"""
from __future__ import annotations

from langdetect import DetectorFactory, LangDetectException, detect_langs

from app.services.text_tools import words_in

# langdetect samples at random; a fixed seed gives the same song the same answer every time.
DetectorFactory.seed = 0

LANGUAGES = {
    "es": "Spanish",
    "fr": "French",
    "de": "German",
    "it": "Italian",
    "pt": "Portuguese",
    "ko": "Korean",
    "ja": "Japanese",
    "en": "English",
    "ur": "Urdu",
    "hi": "Hindi",
    "ar": "Arabic",
    "tr": "Turkish",
}

MIN_LINES = 3
MIN_LETTERS = 40
MIN_CONFIDENCE = 0.8


def language_name(code: str) -> str:
    return LANGUAGES.get(code, code)


def _script_share(text: str, *ranges: tuple[int, int]) -> float:
    letters = [c for c in text if c.isalpha()]
    if not letters:
        return 0.0
    return sum(any(lo <= ord(c) <= hi for lo, hi in ranges) for c in letters) / len(letters)


def detect_language(lines: list[str]) -> str | None:
    """Return a language code from LANGUAGES, or None when it cannot be told reliably."""
    # A repeated chorus should not count many times.
    unique = list(dict.fromkeys(line.strip() for line in lines if words_in(line)))
    text = "\n".join(unique)
    if len(unique) < MIN_LINES or sum(c.isalpha() for c in text) < MIN_LETTERS:
        # Korean and Japanese pack more into fewer letters, but still need enough lines.
        if len(unique) < MIN_LINES or sum(ord(c) > 0x3000 for c in text) < MIN_LETTERS // 2:
            return None

    # K-pop and J-pop mix in English; the script says more than the word mix does.
    if _script_share(text, (0xAC00, 0xD7A3)) >= 0.2:
        return "ko"
    if _script_share(text, (0x3040, 0x30FF)) >= 0.1:
        return "ja"

    try:
        best = detect_langs(text)[0]
    except LangDetectException:
        return None
    if best.prob < MIN_CONFIDENCE or best.lang not in LANGUAGES:
        return None
    return best.lang
