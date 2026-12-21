from __future__ import annotations

from dataclasses import dataclass, field

import cv2
import numpy as np

from app.face.engine import FaceEngineError
from app.face.types import Box
from app.voice.transcriber import VoiceTranscript

EMBEDDING_SIZE = 128

TAG_NO_FACE = 255
TAG_MULTI_FACE = 254


def centered_box(height: int, width: int) -> Box:
    side = max(16, min(height, width) // 2)
    top = (height - side) // 2
    left = (width - side) // 2
    return Box(top=top, right=left + side, bottom=top + side, left=left)


def vector_for(code: int) -> np.ndarray:
    vector = np.zeros(EMBEDDING_SIZE, dtype=np.float32)
    vector[code % EMBEDDING_SIZE] = 1.0
    return vector


def make_image(
    tag: int,
    *,
    size: tuple[int, int] = (240, 240),
    background: int = 128,
    face_side: int | None = None,
) -> np.ndarray:
    """Build a deterministic BGR image.

    The red channel of pixel (0, 0) is the tag the fake engine reads. The face
    region is filled with noise so the Laplacian blur check sees texture.
    """
    height, width = size
    image = np.full((height, width, 3), background, dtype=np.uint8)

    if face_side is None:
        box = centered_box(height, width)
    else:
        side = max(8, face_side)
        top = (height - side) // 2
        left = (width - side) // 2
        box = Box(top=top, right=left + side, bottom=top + side, left=left)

    rng = np.random.default_rng(tag + 1)
    noise = rng.integers(0, 256, (box.height, box.width, 3), dtype=np.uint8)
    image[box.top : box.bottom, box.left : box.right] = noise
    image[0, 0] = (tag % 256, 0, 0)
    return image


def make_flat_image(
    tag: int, *, size: tuple[int, int] = (240, 240), level: int = 128
) -> np.ndarray:
    """A detected face with no texture: exercises the blur gate."""
    height, width = size
    image = np.full((height, width, 3), level, dtype=np.uint8)
    image[0, 0] = (tag % 256, 0, 0)
    return image


def png_bytes(image: np.ndarray) -> bytes:
    ok, buffer = cv2.imencode(".png", image)
    assert ok, "failed to encode test image"
    return buffer.tobytes()


@dataclass
class FakeEngine:
    """Deterministic face engine used by the fast test suite.

    It never loads dlib. Tags let a test say "this image shows student 3" without
    depending on real recognition quality.
    """

    vectors: dict[int, np.ndarray] | None = None
    fail_embed: bool = False
    detect_calls: int = 0
    embed_calls: int = 0

    def _tag(self, image_bgr: np.ndarray) -> int:
        return int(image_bgr[0, 0, 0])

    def detect(self, image_bgr: np.ndarray) -> list[Box]:
        self.detect_calls += 1
        tag = self._tag(image_bgr)
        height, width = image_bgr.shape[:2]
        if tag == TAG_NO_FACE:
            return []
        if tag == TAG_MULTI_FACE:
            left = centered_box(height, width)
            offset = left.width // 4
            return [
                left,
                Box(
                    top=left.top,
                    right=min(width, left.right + offset),
                    bottom=left.bottom,
                    left=left.left + offset,
                ),
            ]
        return [centered_box(height, width)]

    def embed(self, image_bgr: np.ndarray, box: Box) -> np.ndarray:
        self.embed_calls += 1
        if self.fail_embed:
            raise FaceEngineError("fake embedding failure")
        tag = self._tag(image_bgr)
        if self.vectors and tag in self.vectors:
            return np.asarray(self.vectors[tag], dtype=np.float32)
        return vector_for(tag)


@dataclass
class FakeTranscriber:
    transcript: str = "Salmane Elouzi présent"
    language: str = "fr"
    model: str = "faster-whisper-small"
    duration_seconds: float = 1.0
    error: Exception | None = None
    calls: list[tuple[bytes, list[str]]] = field(default_factory=list)

    def transcribe(
        self, audio_bytes: bytes, roster_names: list[str]
    ) -> VoiceTranscript:
        self.calls.append((audio_bytes, list(roster_names)))
        if self.error is not None:
            raise self.error
        return VoiceTranscript(
            text=self.transcript,
            language=self.language,
            model=self.model,
            duration_seconds=self.duration_seconds,
        )
