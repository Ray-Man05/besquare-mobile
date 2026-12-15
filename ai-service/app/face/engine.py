from __future__ import annotations

from typing import Protocol

import cv2
import numpy as np

from app.config import Settings
from app.face.types import Box

EMBEDDING_SIZE = 128
PYRAMID_STOP_PX = 640


class FaceEngineError(RuntimeError):
    pass


class FaceEngine(Protocol):
    def detect(self, image_bgr: np.ndarray) -> list[Box]:
        ...

    def embed(self, image_bgr: np.ndarray, box: Box) -> np.ndarray:
        ...


class OpenCvFaceEngine:
    """YuNet detection and SFace embeddings through OpenCV's DNN module.

    Detection and embedding are separate because the API also needs to reject
    images before spending time on an embedding.
    """

    def __init__(self, settings: Settings) -> None:
        for path in (settings.yunet_model_path, settings.sface_model_path):
            if not path.is_file():
                raise FaceEngineError(
                    f"model file missing: {path}. "
                    "Run `uv run python scripts/fetch_models.py`."
                )
        self._settings = settings
        self._detector = cv2.FaceDetectorYN.create(
            str(settings.yunet_model_path),
            "",
            (320, 320),
            settings.detector_score_threshold,
            settings.detector_nms_threshold,
            settings.detector_top_k,
        )
        self._recognizer = cv2.FaceRecognizerSF.create(
            str(settings.sface_model_path), ""
        )

    def detect(self, image_bgr: np.ndarray) -> list[Box]:
        if image_bgr.ndim != 3 or image_bgr.shape[2] != 3:
            raise FaceEngineError("expected a 3-channel BGR image")
        full_height, full_width = image_bgr.shape[:2]

        # YuNet only finds faces of roughly 10-300 px, so large frames are
        # also searched at half, quarter, ... resolution.
        rows: list[np.ndarray] = []
        scaled = image_bgr
        try:
            while True:
                height, width = scaled.shape[:2]
                self._detector.setInputSize((width, height))
                _, faces = self._detector.detect(scaled)
                if faces is not None:
                    back = full_width / width
                    for row in faces:
                        mapped = row.copy()
                        mapped[:14] *= back
                        rows.append(mapped)
                if max(height, width) <= PYRAMID_STOP_PX:
                    break
                scaled = cv2.resize(
                    scaled,
                    (max(1, width // 2), max(1, height // 2)),
                    interpolation=cv2.INTER_AREA,
                )
        except cv2.error as exc:
            raise FaceEngineError(f"face detection failed: {exc}") from exc
        if not rows:
            return []

        keep = cv2.dnn.NMSBoxes(
            [row[:4].tolist() for row in rows],
            [float(row[14]) for row in rows],
            self._settings.detector_score_threshold,
            self._settings.detector_nms_threshold,
        )
        boxes: list[Box] = []
        for index in np.asarray(keep).flatten():
            x, y, w, h = rows[index][:4]
            boxes.append(
                Box(
                    top=max(0, int(y)),
                    right=min(full_width, int(x + w)),
                    bottom=min(full_height, int(y + h)),
                    left=max(0, int(x)),
                    landmarks=tuple(float(v) for v in rows[index][4:14]),
                )
            )
        return boxes

    def embed(self, image_bgr: np.ndarray, box: Box) -> np.ndarray:
        if len(box.landmarks) != 10:
            raise FaceEngineError("box has no landmarks; embed needs a detected box")
        row = np.array(
            [box.left, box.top, box.width, box.height, *box.landmarks, 1.0],
            dtype=np.float32,
        ).reshape(1, -1)
        try:
            aligned = self._recognizer.alignCrop(image_bgr, row)
            feature = self._recognizer.feature(aligned)
        except cv2.error as exc:
            raise FaceEngineError(f"embedding failed: {exc}") from exc
        embedding = np.asarray(feature, dtype=np.float32).flatten()
        if embedding.shape != (EMBEDDING_SIZE,):
            raise FaceEngineError(
                f"unexpected embedding shape {embedding.shape}, expected (128,)"
            )
        norm = float(np.linalg.norm(embedding))
        if norm == 0.0:
            raise FaceEngineError("embedding has zero norm")
        return embedding / norm
