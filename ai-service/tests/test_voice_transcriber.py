from __future__ import annotations

import io
import wave

import numpy as np
import pytest

from app.voice.transcriber import (
    VoiceTranscriptionError,
    WhisperTranscriber,
    build_voice_prompt,
    decode_wav_pcm16,
)


def _wav_bytes(
    samples_pcm16: bytes,
    sample_rate: int = 16000,
    channels: int = 1,
    width: int = 2,
) -> bytes:
    buffer = io.BytesIO()
    with wave.open(buffer, "wb") as handle:
        handle.setnchannels(channels)
        handle.setsampwidth(width)
        handle.setframerate(sample_rate)
        handle.writeframes(samples_pcm16)
    return buffer.getvalue()


def test_decode_wav_pcm16_decodes_mono_16k() -> None:
    samples = np.arange(1600, dtype=np.int16)
    audio, duration = decode_wav_pcm16(_wav_bytes(samples.tobytes()))

    assert audio.dtype == np.float32
    assert audio.shape == (1600,)
    assert duration == pytest.approx(0.1, abs=1e-3)
    np.testing.assert_allclose(audio[:3], samples[:3].astype(np.float32) / 32768.0)


@pytest.mark.parametrize(
    "audio_bytes",
    [
        _wav_bytes(b"\x00\x00" * 160, channels=2),
        _wav_bytes(b"\x00\x00" * 160, sample_rate=8000),
        _wav_bytes(b"\x00" * 160, width=1),
        b"not a wav file",
    ],
)
def test_decode_wav_pcm16_rejects_unsupported_format(audio_bytes: bytes) -> None:
    with pytest.raises(ValueError):
        decode_wav_pcm16(audio_bytes)


def test_build_voice_prompt_contains_roster_and_phrases() -> None:
    prompt = build_voice_prompt(["Salmane Elouzi", "Walid Idrissi Labkhati"])

    assert prompt.startswith("Appel des étudiants. Noms : ")
    assert "Salmane Elouzi" in prompt
    assert "Walid Idrissi Labkhati" in prompt
    assert "présent" in prompt
    assert "absent" in prompt


def test_whisper_transcriber_returns_empty_transcript_for_silence(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    import faster_whisper

    class _FailIfCalled:
        def __init__(self, *args, **kwargs):
            raise AssertionError("model must not load for silent audio")

    monkeypatch.setattr(faster_whisper, "WhisperModel", _FailIfCalled)
    transcriber = WhisperTranscriber(model_name="small")
    wav = _wav_bytes(b"\x00\x00" * 1600)

    result = transcriber.transcribe(wav, ["Salmane Elouzi"])

    assert result.text == ""
    assert result.duration_seconds == pytest.approx(0.1)


def test_whisper_transcriber_wraps_runtime_failures(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    import faster_whisper

    class _FailingModel:
        def __init__(self, *args, **kwargs):
            pass

        def transcribe(self, *args, **kwargs):
            raise RuntimeError("decode boom")

    monkeypatch.setattr(faster_whisper, "WhisperModel", _FailingModel)
    transcriber = WhisperTranscriber(model_name="small")
    wav = _wav_bytes(np.full(160, 1000, dtype=np.int16).tobytes())

    with pytest.raises(VoiceTranscriptionError, match="Transcription vocale impossible"):
        transcriber.transcribe(wav, ["Salmane Elouzi"])


def test_whisper_transcriber_wraps_model_load_errors(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    import faster_whisper

    class _BrokenWhisperModel:
        def __init__(self, *args, **kwargs):
            raise RuntimeError("boom")

    monkeypatch.setattr(faster_whisper, "WhisperModel", _BrokenWhisperModel)
    transcriber = WhisperTranscriber(model_name="small")
    wav = _wav_bytes(np.full(160, 1000, dtype=np.int16).tobytes())

    with pytest.raises(VoiceTranscriptionError, match="Modèle vocal indisponible"):
        transcriber.transcribe(wav, ["Salmane Elouzi"])
