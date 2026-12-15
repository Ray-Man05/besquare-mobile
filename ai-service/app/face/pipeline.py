from __future__ import annotations

from dataclasses import dataclass, field

import numpy as np

from app.config import Settings
from app.face.engine import FaceEngine, FaceEngineError
from app.face.matching import match_embedding
from app.face.quality import ImageDecodeError, assess_face, assess_frame, decode_image
from app.face.types import (
    Detection,
    EnrollItemResult,
    FrameIssue,
)


@dataclass(frozen=True)
class EnrollOutcome:
    items: list[EnrollItemResult]
    embeddings: list[np.ndarray] = field(default_factory=list)

    @property
    def accepted(self) -> int:
        return len(self.embeddings)


@dataclass(frozen=True)
class ScanOutcome:
    frames_processed: int
    rejections: list[FrameIssue]
    detections: list[Detection]


def build_enrollments(
    images: list[bytes],
    engine: FaceEngine,
    settings: Settings,
) -> EnrollOutcome:
    """Turn raw enrollment photos into embeddings plus per-image diagnostics.

    One face per photo is required on purpose: a group photo would silently
    enroll the wrong person. Every rejection carries a stable reason code so the
    Flutter side can tell the student what to fix.
    """
    items: list[EnrollItemResult] = []
    embeddings: list[np.ndarray] = []

    for index, data in enumerate(images):
        try:
            image = decode_image(data)
        except ImageDecodeError:
            items.append(
                EnrollItemResult(index=index, ok=False, reasons=["decode_failed"])
            )
            continue

        boxes = engine.detect(image)
        if not boxes:
            items.append(EnrollItemResult(index=index, ok=False, reasons=["no_face"]))
            continue
        if len(boxes) > 1:
            items.append(
                EnrollItemResult(index=index, ok=False, reasons=["multiple_faces"])
            )
            continue

        box = boxes[0]
        report = assess_face(image, box, settings)
        if not report.ok:
            items.append(
                EnrollItemResult(
                    index=index,
                    ok=False,
                    face_px=report.face_px,
                    blur_score=report.blur_score,
                    brightness=report.brightness,
                    reasons=report.reasons,
                )
            )
            continue

        try:
            embedding = engine.embed(image, box)
        except FaceEngineError:
            items.append(
                EnrollItemResult(index=index, ok=False, reasons=["embed_failed"])
            )
            continue

        embeddings.append(embedding)
        items.append(
            EnrollItemResult(
                index=index,
                ok=True,
                face_px=report.face_px,
                blur_score=report.blur_score,
                brightness=report.brightness,
                reasons=[],
            )
        )

    return EnrollOutcome(items=items, embeddings=embeddings)


def build_detections(
    frames: list[bytes],
    templates: dict[str, list[np.ndarray]],
    engine: FaceEngine,
    settings: Settings,
) -> ScanOutcome:
    """Detect and match every usable face in every frame.

    Frames are the unit of evidence: a student hit in two different frames is
    much stronger than two hits in one frame, so aggregation counts distinct
    frame indexes later.
    """
    detections: list[Detection] = []
    rejections: list[FrameIssue] = []
    frames_processed = 0

    for index, data in enumerate(frames):
        try:
            image = decode_image(data)
        except ImageDecodeError:
            rejections.append(FrameIssue(index=index, reason="decode_failed"))
            continue

        frame_reason = assess_frame(image, settings)
        if frame_reason is not None:
            rejections.append(FrameIssue(index=index, reason=frame_reason))
            continue

        frames_processed += 1

        for box in engine.detect(image):
            if box.short_side < settings.scan_min_face_px:
                continue
            try:
                embedding = engine.embed(image, box)
            except FaceEngineError:
                continue
            candidates = (
                match_embedding(embedding, templates, settings.top_k)
                if templates
                else []
            )
            detections.append(
                Detection(frame_index=index, box=box, candidates=candidates)
            )

    return ScanOutcome(
        frames_processed=frames_processed,
        rejections=rejections,
        detections=detections,
    )
