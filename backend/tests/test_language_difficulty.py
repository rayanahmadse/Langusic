"""Language detection and difficulty (S2-7, S2-8; test cases TID15 to TID17). Lines are made up for the tests."""
import httpx
import pytest
import respx
from fastapi.testclient import TestClient

from app.config import Settings, get_settings
from app.main import app
from app.services.difficulty import rate_difficulty
from app.services.language import detect_language

SAMPLES = {
    "en": ["The morning train is leaving without me", "I keep your letter inside my coat", "Nobody told me it would be raining", "We were walking home together"],
    "es": ["La casa de mi abuela tiene un jardín", "Mañana vamos a comer con los amigos", "No quiero que te vayas tan pronto", "El perro duerme en la cocina"],
    "fr": ["Le petit chat dort sur la chaise", "Nous allons au marché chaque matin", "Je ne sais pas pourquoi tu pleures", "Il fait froid dans cette maison"],
    "de": ["Der Hund schläft unter dem Tisch", "Wir gehen morgen zusammen einkaufen", "Ich weiß nicht, warum du weinst", "Das Wetter ist heute sehr schön"],
    "ko": ["오늘은 날씨가 정말 좋아요", "우리는 같이 학교에 가요", "나는 커피를 마시고 있어요", "Baby 내일 다시 만나요"],
    "ja": ["今日はとてもいい天気ですね", "明日は友達と学校に行きます", "私はコーヒーを飲んでいます", "Baby また会いましょう"],
}


def timed(texts, seconds_each):
    return [{"startMs": int(i * seconds_each * 1000), "text": t} for i, t in enumerate(texts)]


@pytest.mark.parametrize("code", SAMPLES)
def test_language_is_detected(code):
    assert detect_language(SAMPLES[code]) == code


def test_two_line_song_is_not_detected():
    assert detect_language(SAMPLES["en"][:2]) is None


def test_repeated_lines_do_not_count_as_more_text():
    assert detect_language(["Oh my love is here"] * 20) is None


def test_no_words_is_not_detected():
    assert detect_language(["♪", "", "..."]) is None


SLOW_SIMPLE = ["The sun is up", "The sky is blue", "I see a tree", "I see you too", "The day is new"]
FAST_COMPLEX = [
    f"{a} {b} {c} while {d} beneath the {e} of {f} and {g} forever"
    for a, b, c, d, e, f, g in zip(
        ["Turbulent", "Crimson", "Relentless", "Fractured", "Venomous", "Gilded", "Hollow", "Feral"] * 3,
        ["architects", "marauders", "alchemists", "sentinels", "orators", "vagabonds", "heretics", "jesters"] * 3,
        ["whisper", "calculate", "unravel", "fabricate", "ricochet", "deliberate", "smoulder", "masquerade"] * 3,
        ["staggering", "genuflecting", "meandering", "languishing", "pirouetting", "simmering", "careening", "brooding"] * 3,
        ["scaffolding", "chandelier", "parapet", "labyrinth", "mausoleum", "gauntlet", "obelisk", "catacomb"] * 3,
        ["arrogance", "melancholy", "indifference", "perjury", "delirium", "opulence", "remorse", "bravado"] * 3,
        ["treachery", "solitude", "vengeance", "mutiny", "insomnia", "avarice", "folklore", "entropy"] * 3,
    )
]


def test_slow_simple_song_is_beginner():
    assert rate_difficulty(timed(SLOW_SIMPLE, 5), "en").level == "beginner"


def test_fast_song_with_long_sentences_is_advanced():
    assert rate_difficulty(timed(FAST_COMPLEX, 2.5), "en").level == "advanced"


def test_same_song_gets_the_same_rating():
    lines = timed(FAST_COMPLEX, 3)
    assert rate_difficulty(lines, "en") == rate_difficulty(lines, "en")


def test_same_words_sung_faster_are_harder():
    assert rate_difficulty(timed(SLOW_SIMPLE, 1), "en").score > rate_difficulty(timed(SLOW_SIMPLE, 5), "en").score


def test_not_rated_without_language_or_enough_lines():
    assert rate_difficulty(timed(SLOW_SIMPLE, 5), None) is None
    assert rate_difficulty(timed(SLOW_SIMPLE[:2], 5), "en") is None


@pytest.fixture
def client():
    app.dependency_overrides[get_settings] = lambda: Settings(_env_file=None)
    with TestClient(app) as c:
        yield c
    app.dependency_overrides.clear()


def _lrclib(lines):
    lrc = "\n".join(f"[00:{i * 4:02d}.00] {t}" for i, t in enumerate(lines))
    respx.get("https://lrclib.net/api/search").mock(
        return_value=httpx.Response(200, json=[{"trackName": "T", "artistName": "A", "duration": 60, "syncedLyrics": lrc}])
    )


@respx.mock
def test_lyrics_answer_has_language_and_difficulty(client):
    _lrclib(SAMPLES["es"])
    body = client.get("/api/v1/songs/lyrics", params={"title": "T", "artist": "A"}).json()
    assert body["language"] == {"code": "es", "name": "Spanish"}
    assert body["difficulty"]["level"] in {"beginner", "intermediate", "advanced"}


@respx.mock
def test_learner_can_pick_the_language_when_it_is_not_detected(client):
    _lrclib(["Oh my love"] * 4)
    params = {"title": "T", "artist": "A"}
    body = client.get("/api/v1/songs/lyrics", params=params).json()
    assert body["language"] is None and body["difficulty"] is None
    body = client.get("/api/v1/songs/lyrics", params=params | {"language": "en"}).json()
    assert body["language"]["name"] == "English"
    assert body["difficulty"]["level"] == "beginner"
    assert client.get("/api/v1/songs/lyrics", params=params | {"language": "xx"}).status_code == 400
