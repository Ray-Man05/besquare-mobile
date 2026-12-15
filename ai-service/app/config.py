from __future__ import annotations

import os
from dataclasses import dataclass, field
from pathlib import Path


YUNET_FILE = "face_detection_yunet_2023mar.onnx"
SFACE_FILE = "face_recognition_sface_2021dec.onnx"


def _default_db_path() -> Path:
    return Path(__file__).resolve().parent.parent / "data" / "templates.sqlite3"


def _default_model_path(name: str) -> Path:
    return Path(__file__).resolve().parent.parent / "models" / name


def _env_float(name: str, default: float) -> float:
    raw = os.getenv(name)
    return float(raw) if raw is not None else default


def _env_int(name: str, default: int) -> int:
    raw = os.getenv(name)
    return int(raw) if raw is not None else default


@dataclass(frozen=True)
class Settings:
    service_version: str = "0.1.0"
    model_version: str = "opencv-yunet2023mar-sface2021dec-v1"

    # Face detection / recognition. match_distance is the L2 distance between
    # unit vectors, so 1.05 is a cosine similarity of about 0.45.
    yunet_model_path: Path = field(
        default_factory=lambda: _default_model_path(YUNET_FILE)
    )
    sface_model_path: Path = field(
        default_factory=lambda: _default_model_path(SFACE_FILE)
    )
    detector_score_threshold: float = 0.7
    detector_nms_threshold: float = 0.3
    detector_top_k: int = 5000
    match_distance: float = 1.05
    min_margin: float = 0.10
    min_hits: int = 2
    min_face_px: int = 80  # enrollment only
    scan_min_face_px: int = 32
    top_k: int = 3

    # Enrollment.
    max_enroll_images: int = 5
    min_enroll_accepted: int = 2
    max_enroll_image_bytes: int = 5 * 1024 * 1024
    blur_min: float = 60.0
    brightness_min: float = 0.15
    brightness_max: float = 0.95

    # Scan.
    max_frames: int = 8
    max_frame_bytes: int = 8 * 1024 * 1024
    max_roster: int = 200
    frame_brightness_min: float = 0.08
    frame_brightness_max: float = 0.98
    min_frame_side: int = 64

    # Runtime.
    db_path: Path = field(default_factory=_default_db_path)
    api_key: str | None = None
    cors_origins: tuple[str, ...] = ("*",)
    firebase_project_id: str | None = None

    @classmethod
    def from_env(cls) -> "Settings":
        cors_raw = os.getenv("AI_CORS_ORIGINS", "*")
        cors_origins = tuple(
            origin.strip() for origin in cors_raw.split(",") if origin.strip()
        )
        return cls(
            service_version=os.getenv("AI_SERVICE_VERSION", cls.service_version),
            model_version=os.getenv("AI_MODEL_VERSION", cls.model_version),
            yunet_model_path=Path(
                os.getenv("AI_YUNET_MODEL", str(_default_model_path(YUNET_FILE)))
            ),
            sface_model_path=Path(
                os.getenv("AI_SFACE_MODEL", str(_default_model_path(SFACE_FILE)))
            ),
            match_distance=_env_float("AI_MATCH_DISTANCE", cls.match_distance),
            min_margin=_env_float("AI_MIN_MARGIN", cls.min_margin),
            min_hits=_env_int("AI_MIN_HITS", cls.min_hits),
            min_face_px=_env_int("AI_MIN_FACE_PX", cls.min_face_px),
            scan_min_face_px=_env_int("AI_SCAN_MIN_FACE_PX", cls.scan_min_face_px),
            top_k=_env_int("AI_TOP_K", cls.top_k),
            max_enroll_images=_env_int(
                "AI_MAX_ENROLL_IMAGES", cls.max_enroll_images
            ),
            min_enroll_accepted=_env_int(
                "AI_MIN_ENROLL_ACCEPTED", cls.min_enroll_accepted
            ),
            max_enroll_image_bytes=_env_int(
                "AI_MAX_ENROLL_IMAGE_BYTES", cls.max_enroll_image_bytes
            ),
            blur_min=_env_float("AI_BLUR_MIN", cls.blur_min),
            brightness_min=_env_float("AI_BRIGHTNESS_MIN", cls.brightness_min),
            brightness_max=_env_float("AI_BRIGHTNESS_MAX", cls.brightness_max),
            max_frames=_env_int("AI_MAX_FRAMES", cls.max_frames),
            max_frame_bytes=_env_int("AI_MAX_FRAME_BYTES", cls.max_frame_bytes),
            max_roster=_env_int("AI_MAX_ROSTER", cls.max_roster),
            frame_brightness_min=_env_float(
                "AI_FRAME_BRIGHTNESS_MIN", cls.frame_brightness_min
            ),
            frame_brightness_max=_env_float(
                "AI_FRAME_BRIGHTNESS_MAX", cls.frame_brightness_max
            ),
            min_frame_side=_env_int("AI_MIN_FRAME_SIDE", cls.min_frame_side),
            db_path=Path(os.getenv("AI_DB_PATH", str(_default_db_path()))),
            api_key=os.getenv("AI_API_KEY") or None,
            cors_origins=cors_origins or ("*",),
            firebase_project_id=os.getenv("AI_FIREBASE_PROJECT_ID") or None,
        )
