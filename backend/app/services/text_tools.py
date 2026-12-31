"""Word helpers shared by the lyric and lesson services."""
from __future__ import annotations

import re
import unicodedata

# A word: letters (and combining marks), with inner apostrophes or hyphens.
_WORD_RE = re.compile(r"[^\W\d_]+(?:[\u0300-\u036f\u0900-\u097f\u064b-\u0652]+[^\W\d_]*)*(?:['’\-][^\W\d_]+)*", re.UNICODE)

# Written without spaces between words, so words are matched as parts of the text.
NO_SPACE_LANGUAGES = {"ja"}
# Particles are attached to the end of words, so a dictionary form only matches the start.
PARTICLE_LANGUAGES = {"ko"}
# Short words are joined on with an apostrophe, as in "l'amour". English "don't" stays one word.
ELISION_LANGUAGES = {"fr", "it"}


def normalise(text: str) -> str:
    """Lower-case, composed form with plain apostrophes, for comparing words."""
    return unicodedata.normalize("NFC", text or "").replace("’", "'").casefold().strip()


def words_in(text: str) -> list[str]:
    return [normalise(w) for w in _WORD_RE.findall(unicodedata.normalize("NFC", text or ""))]


def _matchable(text: str, language: str) -> list[str]:
    """Words, with hyphenated words (and elided ones in French and Italian) split into their parts."""
    joiners = "['-]" if language in ELISION_LANGUAGES else "-"
    return [part for word in words_in(text) for part in re.split(joiners, word) if part]


def contains_word(text: str, word: str, language: str) -> bool:
    """True when `word` (one word or a short phrase) really appears in `text`.

    Whole words only: 'son' is not found inside 'canson'.
    """
    target = normalise(word)
    if not target:
        return False
    if language in NO_SPACE_LANGUAGES:
        return target in normalise(text)
    parts = _matchable(target, language)
    if not parts:
        return False
    have = _matchable(text, language)
    for i in range(len(have) - len(parts) + 1):
        window = have[i : i + len(parts)]
        if window == parts:
            return True
        if language in PARTICLE_LANGUAGES and window[:-1] == parts[:-1] and window[-1].startswith(parts[-1]):
            return True
    return False
