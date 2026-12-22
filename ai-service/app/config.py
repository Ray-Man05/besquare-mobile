from __future__ import annotations

import os
from dataclasses import dataclass, field
from pathlib import Path


def _default_db_path() -> Path:
    return Path(__file__).resolve().parent.parent / "data" / "templates.sqlite3"


def _env_float(name: str, default: float) -> float:
    raw = os.getenv(name)
    return float(raw) if raw is not None else default


def _env_int(name: str, default: int) -> int:
    raw = os.getenv(name)
    return int(raw) if raw is not None else default


@dataclass(frozen=True)
class Settings:
    service_version: str = "0.1.0"
    model_version: str = "face_recognition-dlib-128d-v1"

    # Face detection / recognition.
    detector_model: str = "hog"
    match_distance: float = 0.60
    min_margin: float = 0.08
    min_hits: int = 2
    min_face_px: int = 80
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
    max_frame_bytes: int = 2 * 1024 * 1024
    max_roster: int = 200
    frame_brightness_min: float = 0.08
    frame_brightness_max: float = 0.98
    min_frame_side: int = 64

    # Video scan.
    max_video_bytes: int = 50 * 1024 * 1024
    max_video_duration_sec: float = 30.0
    video_sample_max: int = 8

    # On-device embedding scan (SFace / MobileFaceNet, cosine similarity).
    embedding_dim: int = 128
    sface_cosine_min: float = 0.363
    max_faces_per_frame: int = 30

    # Voice roll call (local faster-whisper on CPU).
    voice_model: str = "small"
    voice_compute_type: str = "int8"
    voice_cpu_threads: int = 8
    voice_language: str = "fr"
    # Keep under Starlette's 1 MiB multipart spool threshold (no temp file).
    voice_max_bytes: int = 1_000_000
    voice_max_seconds: float = 30.0
    voice_max_roster: int = 200
    voice_download_root: Path | None = None

    # Runtime.
    db_path: Path = field(default_factory=_default_db_path)
    api_key: str | None = None
    cors_origins: tuple[str, ...] = ("*",)

    @classmethod
    def from_env(cls) -> "Settings":
        cors_raw = os.getenv("AI_CORS_ORIGINS", "*")
        cors_origins = tuple(
            origin.strip() for origin in cors_raw.split(",") if origin.strip()
        )
        return cls(
            service_version=os.getenv("AI_SERVICE_VERSION", cls.service_version),
            model_version=os.getenv("AI_MODEL_VERSION", cls.model_version),
            detector_model=os.getenv("AI_DETECTOR_MODEL", cls.detector_model),
            match_distance=_env_float("AI_MATCH_DISTANCE", cls.match_distance),
            min_margin=_env_float("AI_MIN_MARGIN", cls.min_margin),
            min_hits=_env_int("AI_MIN_HITS", cls.min_hits),
            min_face_px=_env_int("AI_MIN_FACE_PX", cls.min_face_px),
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
            max_video_bytes=_env_int("AI_MAX_VIDEO_BYTES", cls.max_video_bytes),
            max_video_duration_sec=_env_float(
                "AI_MAX_VIDEO_DURATION_SEC", cls.max_video_duration_sec
            ),
            video_sample_max=_env_int("AI_FRAME_SAMPLE_MAX", cls.video_sample_max),
            sface_cosine_min=_env_float(
                "AI_SFACE_COSINE_MIN", cls.sface_cosine_min
            ),
            embedding_dim=_env_int("AI_EMBEDDING_DIM", cls.embedding_dim),
            max_faces_per_frame=_env_int(
                "AI_MAX_FACES_PER_FRAME", cls.max_faces_per_frame
            ),
            voice_model=os.getenv("AI_VOICE_MODEL", cls.voice_model),
            voice_compute_type=os.getenv(
                "AI_VOICE_COMPUTE_TYPE", cls.voice_compute_type
            ),
            voice_cpu_threads=_env_int(
                "AI_VOICE_CPU_THREADS", cls.voice_cpu_threads
            ),
            voice_language=os.getenv("AI_VOICE_LANGUAGE", cls.voice_language),
            voice_max_bytes=_env_int(
                "AI_VOICE_MAX_BYTES", cls.voice_max_bytes
            ),
            voice_max_seconds=_env_float(
                "AI_VOICE_MAX_SECONDS", cls.voice_max_seconds
            ),
            voice_max_roster=_env_int(
                "AI_VOICE_MAX_ROSTER", cls.voice_max_roster
            ),
            voice_download_root=(
                Path(root)
                if (root := os.getenv("AI_VOICE_DOWNLOAD_ROOT"))
                else None
            ),
            db_path=Path(os.getenv("AI_DB_PATH", str(_default_db_path()))),
            api_key=os.getenv("AI_API_KEY") or None,
            cors_origins=cors_origins or ("*",),
        )
