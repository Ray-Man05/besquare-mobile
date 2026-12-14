from __future__ import annotations

from typing import Protocol

import cv2
import numpy as np

from app.face.types import Box

EMBEDDING_SIZE = 128


class FaceEngineError(RuntimeError):
    pass


class FaceEngine(Protocol):
    def detect(self, image_bgr: np.ndarray) -> list[Box]:
        ...

    def embed(self, image_bgr: np.ndarray, box: Box) -> np.ndarray:
        ...


class DlibFaceEngine:
    """Thin wrapper around face_recognition/dlib.

    Detection and embedding are separate because the API also needs to reject
    images before spending time on an embedding.
    """

    def __init__(self, detector_model: str = "hog") -> None:
        if detector_model not in {"hog", "cnn"}:
            raise ValueError("detector_model must be 'hog' or 'cnn'")
        self.detector_model = detector_model

    @staticmethod
    def _face_recognition():
        import face_recognition

        return face_recognition

    def detect(self, image_bgr: np.ndarray) -> list[Box]:
        if image_bgr.ndim != 3 or image_bgr.shape[2] != 3:
            raise FaceEngineError("expected a 3-channel BGR image")
        rgb = cv2.cvtColor(image_bgr, cv2.COLOR_BGR2RGB)
        try:
            locations = self._face_recognition().face_locations(
                rgb, model=self.detector_model
            )
        except (RuntimeError, ValueError) as exc:  # dlib surfaces plain exceptions
            raise FaceEngineError(f"face detection failed: {exc}") from exc
        return [Box(*location) for location in locations]

    def embed(self, image_bgr: np.ndarray, box: Box) -> np.ndarray:
        rgb = cv2.cvtColor(image_bgr, cv2.COLOR_BGR2RGB)
        try:
            encodings = self._face_recognition().face_encodings(
                rgb,
                known_face_locations=[box.as_tuple()],
                num_jitters=0,
                model="large",
            )
        except (RuntimeError, ValueError) as exc:
            raise FaceEngineError(f"embedding failed: {exc}") from exc
        if not encodings:
            raise FaceEngineError("no embedding produced for the given box")
        embedding = np.asarray(encodings[0], dtype=np.float32)
        if embedding.shape != (EMBEDDING_SIZE,):
            raise FaceEngineError(
                f"unexpected embedding shape {embedding.shape}, expected (128,)"
            )
        return embedding
