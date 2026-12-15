from __future__ import annotations

import numpy as np
import pytest

from app.config import Settings
from app.face.quality import (
    ImageDecodeError,
    assess_face,
    assess_frame,
    decode_image,
    detect_image_type,
)
from app.face.types import Box
from tests.fakes import TAG_NO_FACE, make_image, png_bytes


def test_decode_image_roundtrip() -> None:
    data = png_bytes(make_image(1))
    image = decode_image(data)
    assert image.shape == (240, 240, 3)
    assert image.dtype == np.uint8


@pytest.mark.parametrize("payload", [b"", b"not an image"])
def test_decode_image_rejects_garbage(payload: bytes) -> None:
    with pytest.raises(ImageDecodeError):
        decode_image(payload)


def test_detect_image_type_sniffs_magic_bytes() -> None:
    assert detect_image_type(png_bytes(make_image(1))) == "image/png"
    assert detect_image_type(b"\xff\xd8\xff\xe0" + b"\x00" * 16) == "image/jpeg"
    assert detect_image_type(b"GIF89a") is None


def test_assess_face_accepts_clear_face() -> None:
    image = make_image(1)
    box = Box(top=60, right=180, bottom=180, left=60)
    report = assess_face(image, box, Settings())
    assert report.ok is True
    assert report.face_px == 120
    assert report.reasons == []
    assert report.blur_score > Settings().blur_min
    assert 0.15 < report.brightness < 0.95


def test_assess_face_flags_small_face() -> None:
    image = make_image(1)
    box = Box(top=100, right=140, bottom=140, left=100)
    report = assess_face(image, box, Settings())
    assert report.ok is False
    assert "too_small" in report.reasons
    assert report.face_px == 40


def test_assess_face_flags_dark_frame() -> None:
    image = np.full((240, 240, 3), 5, dtype=np.uint8)
    box = Box(top=60, right=180, bottom=180, left=60)
    report = assess_face(image, box, Settings())
    assert report.ok is False
    assert "too_dark" in report.reasons


def test_assess_face_flags_bright_frame() -> None:
    image = np.full((240, 240, 3), 250, dtype=np.uint8)
    box = Box(top=60, right=180, bottom=180, left=60)
    report = assess_face(image, box, Settings())
    assert report.ok is False
    assert "too_bright" in report.reasons


def test_assess_face_flags_blurry_crop() -> None:
    image = np.full((240, 240, 3), 128, dtype=np.uint8)
    box = Box(top=60, right=180, bottom=180, left=60)
    report = assess_face(image, box, Settings())
    assert report.ok is False
    assert "too_blurry" in report.reasons


def test_assess_face_handles_empty_crop() -> None:
    image = make_image(TAG_NO_FACE)
    box = Box(top=180, right=180, bottom=180, left=180)
    report = assess_face(image, box, Settings())
    assert report.ok is False
    assert "no_face" in report.reasons


def test_assess_frame_accepts_usable_frame() -> None:
    assert assess_frame(make_image(1), Settings()) is None


def test_assess_frame_rejections() -> None:
    settings = Settings()
    assert assess_frame(np.zeros((32, 32, 3), np.uint8), settings) == "too_small"
    assert (
        assess_frame(np.full((240, 240, 3), 5, np.uint8), settings) == "too_dark"
    )
    assert (
        assess_frame(np.full((240, 240, 3), 252, np.uint8), settings) == "too_bright"
    )
