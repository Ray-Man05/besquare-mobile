from __future__ import annotations

import cv2
import numpy as np

from app.config import Settings
from app.face.types import Box, QualityReport


class ImageDecodeError(ValueError):
    pass


BLUR_NORMALIZED_SIDE = 128


def blur_score(gray: np.ndarray) -> float:
    """Resolution-independent sharpness: Laplacian variance at a fixed size.

    Raw Laplacian variance falls as faces get larger, because smooth skin covers
    more pixels. Normalizing to 128x128 makes the threshold comparable between a
    distant webcam face and a close portrait.
    """
    height, width = gray.shape[:2]
    if height == 0 or width == 0:
        return 0.0
    interpolation = (
        cv2.INTER_AREA
        if min(height, width) > BLUR_NORMALIZED_SIDE
        else cv2.INTER_LINEAR
    )
    normalized = cv2.resize(
        gray, (BLUR_NORMALIZED_SIDE, BLUR_NORMALIZED_SIDE), interpolation=interpolation
    )
    return float(cv2.Laplacian(normalized, cv2.CV_64F).var())


def decode_image(data: bytes) -> np.ndarray:
    """Decode JPEG/PNG bytes into a BGR uint8 image."""
    if not data:
        raise ImageDecodeError("empty image payload")
    buffer = np.frombuffer(data, dtype=np.uint8)
    image = cv2.imdecode(buffer, cv2.IMREAD_COLOR)
    if image is None or image.size == 0:
        raise ImageDecodeError("could not decode image")
    return image


def assess_face(
    image_bgr: np.ndarray,
    box: Box,
    settings: Settings,
) -> QualityReport:
    face_px = box.short_side
    crop = image_bgr[box.top : box.bottom, box.left : box.right]
    if crop.size == 0:
        return QualityReport(
            ok=False,
            face_px=face_px,
            blur_score=0.0,
            brightness=0.0,
            reasons=["no_face"],
        )

    gray = cv2.cvtColor(crop, cv2.COLOR_BGR2GRAY)
    sharpness = blur_score(gray)
    brightness = float(gray.mean() / 255.0)

    reasons: list[str] = []
    if face_px < settings.min_face_px:
        reasons.append("too_small")
    if sharpness < settings.blur_min:
        reasons.append("too_blurry")
    if brightness < settings.brightness_min:
        reasons.append("too_dark")
    if brightness > settings.brightness_max:
        reasons.append("too_bright")

    return QualityReport(
        ok=not reasons,
        face_px=face_px,
        blur_score=round(sharpness, 4),
        brightness=round(brightness, 4),
        reasons=reasons,
    )


def assess_frame(
    image_bgr: np.ndarray,
    settings: Settings,
) -> str | None:
    """Return a frame-level rejection reason, or None if the frame is usable."""
    height, width = image_bgr.shape[:2]
    if min(height, width) < settings.min_frame_side:
        return "too_small"

    gray = cv2.cvtColor(image_bgr, cv2.COLOR_BGR2GRAY)
    brightness = float(gray.mean() / 255.0)
    if brightness < settings.frame_brightness_min:
        return "too_dark"
    if brightness > settings.frame_brightness_max:
        return "too_bright"
    return None


def detect_image_type(data: bytes) -> str | None:
    """Sniff JPEG/PNG by magic bytes; content-type headers are not trusted."""
    if data.startswith(b"\xff\xd8\xff"):
        return "image/jpeg"
    if data.startswith(b"\x89PNG\r\n\x1a\n"):
        return "image/png"
    return None
