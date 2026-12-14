from __future__ import annotations

from pathlib import Path

import pytest

from app.config import Settings


def test_defaults_are_stable() -> None:
    settings = Settings()
    assert settings.match_distance == 0.60
    assert settings.min_margin == 0.08
    assert settings.min_hits == 2
    assert settings.min_face_px == 80
    assert settings.top_k == 3
    assert settings.max_frames == 8
    assert settings.max_enroll_images == 5
    assert settings.max_roster == 200
    assert settings.api_key is None


def test_from_env_reads_overrides(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("AI_MATCH_DISTANCE", "0.55")
    monkeypatch.setenv("AI_MIN_HITS", "3")
    monkeypatch.setenv("AI_MAX_ROSTER", "50")
    monkeypatch.setenv("AI_API_KEY", "k")
    monkeypatch.setenv("AI_CORS_ORIGINS", "http://a.test, http://b.test")
    monkeypatch.setenv("AI_DB_PATH", "custom.sqlite3")

    settings = Settings.from_env()
    assert settings.match_distance == 0.55
    assert settings.min_hits == 3
    assert settings.max_roster == 50
    assert settings.api_key == "k"
    assert settings.cors_origins == ("http://a.test", "http://b.test")
    assert settings.db_path == Path("custom.sqlite3")


def test_from_env_treats_blank_api_key_as_unset(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setenv("AI_API_KEY", "")
    monkeypatch.delenv("AI_CORS_ORIGINS", raising=False)
    settings = Settings.from_env()
    assert settings.api_key is None
    assert settings.cors_origins == ("*",)
