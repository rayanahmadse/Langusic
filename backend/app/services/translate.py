"""Translate a tapped word or line with the language model (LY-05, LY-06, S2-10)."""
from __future__ import annotations

from typing import Literal

import httpx
from pydantic import BaseModel, ValidationError

from app.config import Settings
from app.services import llm, prompts
from app.services.language import language_name

MAX_RETRIES = 2


class WordMeaning(BaseModel):
    kind: Literal["word", "name", "sound"]
    translation: str
    definition: str
    transliteration: str = ""


class LineMeaning(BaseModel):
    translation: str
    note: str = ""


async def _ask(client, settings, prompt: str, schema: dict, shape: type[BaseModel]):
    for _ in range(1 + MAX_RETRIES):
        try:
            return shape.model_validate(await llm.generate_json(client, settings, prompts.SYSTEM, prompt, schema))
        except (llm.LlmBadFormat, ValidationError):
            continue
    raise llm.LlmError("The translation could not be created. Please try again.")


async def translate_word(
    client: httpx.AsyncClient, settings: Settings, word: str, line: str, language: str, native: str
) -> dict:
    prompt = prompts.word_prompt(word, line, language_name(language), native)
    m = await _ask(client, settings, prompt, prompts.WORD_SCHEMA, WordMeaning)
    found = m.kind == "word" and bool(m.translation.strip())
    if not found:
        return {"found": False, "word": word}
    return {"found": True, "word": word, "translation": m.translation, "definition": m.definition, "transliteration": m.transliteration}


async def translate_line(client: httpx.AsyncClient, settings: Settings, line: str, language: str, native: str) -> dict:
    prompt = prompts.line_prompt(line, language_name(language), native)
    m = await _ask(client, settings, prompt, prompts.LINE_SCHEMA, LineMeaning)
    if not m.translation.strip():
        raise llm.LlmError("The translation could not be created. Please try again.")
    return {"translation": m.translation, "note": m.note}
