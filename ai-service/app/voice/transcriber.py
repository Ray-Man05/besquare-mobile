from __future__ import annotations

import io
import threading
import wave
from dataclasses import dataclass
from pathlib import Path
from typing import Protocol

import numpy as np

VOICE_SAMPLE_RATE = 16000
VOICE_SILENCE_RMS = 0.005


@dataclass(frozen=True)
class VoiceTranscript:
    text: str
    language: str
    model: str
    duration_seconds: float


class VoiceTranscriber(Protocol):
    def transcribe(
        self, audio_bytes: bytes, roster_names: list[str]
    ) -> VoiceTranscript: ...


class VoiceTranscriptionError(Exception):
    """Raised when the local Whisper model cannot load or transcribe."""


def decode_wav_pcm16(audio_bytes: bytes) -> tuple[np.ndarray, float]:
    """Decode mono 16 kHz 16-bit PCM WAV bytes into float32 samples."""
    try:
        with wave.open(io.BytesIO(audio_bytes), "rb") as handle:
            if handle.getcomptype() != "NONE":
                raise ValueError("WAV must be uncompressed PCM")
            if handle.getnchannels() != 1:
                raise ValueError("WAV must be mono")
            if handle.getsampwidth() != 2:
                raise ValueError("WAV must be 16-bit PCM")
            if handle.getframerate() != VOICE_SAMPLE_RATE:
                raise ValueError(f"WAV must be {VOICE_SAMPLE_RATE} Hz")
            frame_count = handle.getnframes()
            frames = handle.readframes(frame_count)
    except (wave.Error, EOFError) as exc:
        raise ValueError(f"Invalid WAV file: {exc}") from exc

    if not frames:
        return np.zeros(0, dtype=np.float32), 0.0
    if len(frames) % 2 != 0:
        raise ValueError("Invalid WAV: truncated 16-bit samples")
    samples = np.frombuffer(frames, dtype="<i2").astype(np.float32) / 32768.0
    return samples, frame_count / float(VOICE_SAMPLE_RATE)


def build_voice_prompt(roster_names: list[str]) -> str:
    names = ", ".join(name.strip() for name in roster_names if name.strip())
    return (
        f"Appel des étudiants. Noms : {names}. "
        "Réponses possibles : présent, présente, absent, absente, ana hna."
    )


class WhisperTranscriber:
    """Lazy local faster-whisper wrapper (CPU int8 by default)."""

    def __init__(
        self,
        *,
        model_name: str = "small",
        compute_type: str = "int8",
        cpu_threads: int = 8,
        language: str = "fr",
        download_root: str | Path | None = None,
    ) -> None:
        self.model_name = model_name
        self.compute_type = compute_type
        self.cpu_threads = cpu_threads
        self.language = language
        self.download_root = str(download_root) if download_root else None
        self._model = None
        self._lock = threading.Lock()

    @property
    def model_version(self) -> str:
        return f"faster-whisper-{self.model_name}"

    def _ensure_model(self):
        if self._model is not None:
            return self._model
        with self._lock:
            if self._model is not None:
                return self._model
            try:
                from faster_whisper import WhisperModel

                self._model = WhisperModel(
                    self.model_name,
                    device="cpu",
                    compute_type=self.compute_type,
                    cpu_threads=self.cpu_threads,
                    download_root=self.download_root,
                )
            except Exception as exc:  # pragma: no cover - depends on model cache
                raise VoiceTranscriptionError(
                    f"Modèle vocal indisponible : {exc}"
                ) from exc
            return self._model

    def transcribe(
        self, audio_bytes: bytes, roster_names: list[str]
    ) -> VoiceTranscript:
        samples, duration = decode_wav_pcm16(audio_bytes)
        if samples.size == 0 or float(np.sqrt(np.mean(samples**2))) < VOICE_SILENCE_RMS:
            # Évite que Whisper « hallucine » le prompt sur un silence.
            return VoiceTranscript(
                text="",
                language=self.language,
                model=self.model_version,
                duration_seconds=duration,
            )
        model = self._ensure_model()
        try:
            segments, _info = model.transcribe(
                samples,
                language=self.language,
                beam_size=5,
                vad_filter=False,
                initial_prompt=build_voice_prompt(roster_names),
            )
            text = " ".join(segment.text.strip() for segment in segments).strip()
        except Exception as exc:  # pragma: no cover - runtime failures
            raise VoiceTranscriptionError(
                f"Transcription vocale impossible : {exc}"
            ) from exc
        return VoiceTranscript(
            text=text,
            language=self.language,
            model=self.model_version,
            duration_seconds=duration,
        )
