"""Rate how hard a song is for a learner (LY-03, S2-8).

The score combines word frequency, sentence complexity (words per line) and singing speed.
It uses no randomness and no AI, so the same song always gets the same level.
"""
from __future__ import annotations

from dataclasses import dataclass
from functools import lru_cache

from app.services.text_tools import words_in

# No word-frequency score for these: words are not separated the way the word list expects.
_NO_FREQUENCY = {"ko", "ja"}
_WEIGHTS = {"vocabulary": 0.35, "sentences": 0.30, "speed": 0.35}
BEGINNER_BELOW = 0.36
ADVANCED_FROM = 0.60
_LONGEST_LINE_S = 8.0  # longer gaps are instrumental, not slow singing


@dataclass
class Difficulty:
    level: str
    score: float
    vocabulary: float | None
    sentences: float
    speed: float

    def to_dict(self) -> dict:
        return {
            "level": self.level,
            "score": round(self.score, 2),
            "wordFrequency": None if self.vocabulary is None else round(self.vocabulary, 2),
            "sentenceComplexity": round(self.sentences, 2),
            "singingSpeed": round(self.speed, 2),
        }


def _scale(value: float, low: float, high: float) -> float:
    return min(1.0, max(0.0, (value - low) / (high - low)))


@lru_cache(maxsize=4)
def _common_words(language: str) -> dict[str, float]:
    from wordfreq import get_frequency_dict  # slow to load, so only when a song is rated

    return get_frequency_dict(language, "small")


def _word_count(text: str, language: str) -> float:
    if language == "ja":
        return sum(c.isalpha() for c in text) / 2.0  # no spaces: roughly 2 characters a word
    count = len(words_in(text))
    # Korean joins particles and endings to the word, so one written word carries more.
    return count * 1.5 if language == "ko" else count


def _vocabulary(lines: list[str], language: str) -> float | None:
    """How many different uncommon words the learner would meet.

    A count, not a share: a nursery rhyme with ten new words is easier than a rap with two hundred,
    even when both are full of words that are rare in ordinary text.
    """
    if language in _NO_FREQUENCY:
        return None
    try:
        known = _common_words(language)
    except LookupError:
        return None
    words = {w for line in lines for w in words_in(line) if len(w) > 1}
    if not words:
        return None
    # 1 in 10,000 words of ordinary text: roughly the most common 1,500 words of a language.
    rare = sum(known.get(w, 0.0) < 1e-4 for w in words)
    return _scale(rare, 5, 90)


def rate_difficulty(lines: list[dict], language: str | None) -> Difficulty | None:
    """Rate time-stamped lines ({'startMs', 'text'}). None ('Not rated') without a language or enough lines."""
    if not language:
        return None
    sung = [(i, line) for i, line in enumerate(lines) if _word_count(line["text"], language) > 0]
    if len(sung) < 3:
        return None
    texts = [line["text"] for _, line in sung]
    counts = [_word_count(t, language) for t in texts]

    seconds = 0.0
    for i, line in sung:
        gap = (lines[i + 1]["startMs"] - line["startMs"]) / 1000 if i + 1 < len(lines) else 4.0
        seconds += min(max(gap, 0.0), _LONGEST_LINE_S)

    vocabulary = _vocabulary(texts, language)
    sentences = _scale(sum(counts) / len(counts), 3.0, 10.0)
    speed = _scale(sum(counts) / seconds if seconds else 0.0, 0.8, 3.2)

    parts = {"sentences": sentences, "speed": speed}
    if vocabulary is not None:
        parts["vocabulary"] = vocabulary
    score = sum(_WEIGHTS[k] * v for k, v in parts.items()) / sum(_WEIGHTS[k] for k in parts)
    level = "beginner" if score < BEGINNER_BELOW else "advanced" if score >= ADVANCED_FROM else "intermediate"
    return Difficulty(level, score, vocabulary, sentences, speed)
