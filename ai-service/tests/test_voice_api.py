from __future__ import annotations

import io
import json
import wave
from pathlib import Path
from typing import Iterator

import pytest
from fastapi.testclient import TestClient

from app.config import Settings
from app.main import create_app
from app.voice.transcriber import VoiceTranscriptionError
from tests.fakes import FakeEngine, FakeTranscriber


def _wav_bytes(samples: int = 1600) -> bytes:
    buffer = io.BytesIO()
    with wave.open(buffer, "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(16000)
        handle.writeframes(b"\x00\x00" * samples)
    return buffer.getvalue()


def _client(
    tmp_path: Path, transcriber: FakeTranscriber, **setting_overrides
) -> TestClient:
    settings = Settings(
        db_path=tmp_path / "voice.sqlite3",
        **setting_overrides,
    )
    app = create_app(
        settings=settings,
        engine=FakeEngine(),
        transcriber=transcriber,
    )
    return TestClient(app)


@pytest.fixture
def transcriber() -> FakeTranscriber:
    return FakeTranscriber()


def _post(
    client: TestClient,
    *,
    roster: str | None = json.dumps(["Salmane Elouzi", "Walid Idrissi Labkhati"]),
    audio: bytes | None = None,
    filename: str = "voice.wav",
    headers: dict[str, str] | None = None,
):
    data = {} if roster is None else {"rosterNames": roster}
    files = {}
    if audio is not None:
        files["audio"] = (filename, audio, "audio/wav")
    return client.post(
        "/voice/transcribe",
        data=data,
        files=files or None,
        headers=headers or {},
    )


def test_transcribe_returns_transcript_and_passes_roster(
    tmp_path: Path, transcriber: FakeTranscriber
) -> None:
    wav = _wav_bytes()
    with _client(tmp_path, transcriber) as client:
        response = _post(client, audio=wav)

    assert response.status_code == 200
    body = response.json()
    assert body["transcript"] == "Salmane Elouzi présent"
    assert body["model"] == "faster-whisper-small"
    assert body["language"] == "fr"
    assert body["durationSeconds"] == 1.0
    assert transcriber.calls == [(wav, ["Salmane Elouzi", "Walid Idrissi Labkhati"])]


def test_transcribe_requires_audio_and_roster(
    tmp_path: Path, transcriber: FakeTranscriber
) -> None:
    wav = _wav_bytes()
    with _client(tmp_path, transcriber) as client:
        missing_audio = _post(client, audio=None)
        missing_roster = _post(client, roster=None, audio=wav)
        empty_roster = _post(client, roster="", audio=wav)
        invalid_json = _post(client, roster="not-json", audio=wav)

    assert missing_audio.status_code in (400, 422)
    assert missing_roster.status_code in (400, 422)
    assert empty_roster.status_code == 400
    assert empty_roster.json()["code"] == "INVALID_ROSTER"
    assert invalid_json.status_code == 400
    assert invalid_json.json()["code"] == "INVALID_ROSTER"


def test_transcribe_rejects_too_many_roster_names(
    tmp_path: Path, transcriber: FakeTranscriber
) -> None:
    names = [f"Étudiant {index}" for index in range(201)]
    with _client(tmp_path, transcriber) as client:
        response = _post(client, roster=json.dumps(names), audio=_wav_bytes())

    assert response.status_code == 400
    assert response.json()["code"] == "INVALID_ROSTER"


def test_transcribe_rejects_large_audio(
    tmp_path: Path, transcriber: FakeTranscriber
) -> None:
    with _client(tmp_path, transcriber, voice_max_bytes=10) as client:
        response = _post(client, audio=_wav_bytes(samples=100))

    assert response.status_code == 413
    assert response.json()["code"] == "AUDIO_TOO_LARGE"
    assert transcriber.calls == []


def test_transcribe_rejects_oversized_content_length_before_parsing(
    tmp_path: Path, transcriber: FakeTranscriber
) -> None:
    oversized = b"x" * (1_100_000)
    with _client(tmp_path, transcriber) as client:
        response = _post(client, audio=oversized)

    assert response.status_code == 413
    assert response.json()["code"] == "AUDIO_TOO_LARGE"
    assert transcriber.calls == []


def test_transcribe_rejects_long_audio(
    tmp_path: Path, transcriber: FakeTranscriber
) -> None:
    # 31 s clip: rejected from the WAV duration before the model is called.
    long_wav = _wav_bytes(samples=31 * 16000)
    with _client(tmp_path, transcriber, voice_max_seconds=30.0) as client:
        response = _post(client, audio=long_wav)

    assert response.status_code == 413
    assert response.json()["code"] == "AUDIO_TOO_LONG"
    assert transcriber.calls == []


def test_transcribe_rejects_invalid_wav_before_transcriber(
    tmp_path: Path, transcriber: FakeTranscriber
) -> None:
    with _client(tmp_path, transcriber) as client:
        response = _post(client, audio=b"not a wav file")

    assert response.status_code == 400
    assert response.json()["code"] == "INVALID_AUDIO"
    assert transcriber.calls == []


def test_transcribe_maps_invalid_audio_and_unavailable(
    tmp_path: Path, transcriber: FakeTranscriber
) -> None:
    transcriber.error = ValueError("bad wav")
    with _client(tmp_path, transcriber) as client:
        invalid = _post(client, audio=_wav_bytes())
    assert invalid.status_code == 400
    assert invalid.json()["code"] == "INVALID_AUDIO"

    transcriber.error = VoiceTranscriptionError("model missing")
    with _client(tmp_path, transcriber) as client:
        unavailable = _post(client, audio=_wav_bytes())
    assert unavailable.status_code == 503
    assert unavailable.json()["code"] == "VOICE_UNAVAILABLE"


def test_transcribe_checks_api_key(
    tmp_path: Path, transcriber: FakeTranscriber
) -> None:
    with _client(tmp_path, transcriber, api_key="secret-key") as client:
        denied = _post(client, audio=_wav_bytes())
        allowed = _post(
            client,
            audio=_wav_bytes(),
            headers={"X-API-Key": "secret-key"},
        )

    assert denied.status_code == 401
    assert allowed.status_code == 200
