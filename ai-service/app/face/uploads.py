from __future__ import annotations

import json

from app.config import Settings
from app.errors import ApiError
from app.face.quality import detect_image_type

MAX_STUDENT_ID_LENGTH = 128


def check_image_bytes(data: bytes, max_bytes: int, index: int) -> None:
    """Validate an upload before spending time decoding it."""
    if not data:
        raise ApiError(400, "EMPTY_IMAGE", f"image at index {index} is empty")
    if len(data) > max_bytes:
        raise ApiError(
            413,
            "PAYLOAD_TOO_LARGE",
            f"image at index {index} exceeds the {max_bytes} byte limit",
        )
    if detect_image_type(data) is None:
        raise ApiError(
            415,
            "UNSUPPORTED_MEDIA",
            f"image at index {index} is not JPEG or PNG",
        )


def validate_enroll_count(count: int, settings: Settings) -> None:
    if count < 1:
        raise ApiError(400, "MISSING_IMAGES", "at least one image is required")
    if count > settings.max_enroll_images:
        raise ApiError(
            413,
            "TOO_MANY_IMAGES",
            f"at most {settings.max_enroll_images} images are allowed",
        )


def validate_frame_count(count: int, settings: Settings) -> None:
    if count < 1:
        raise ApiError(400, "MISSING_FRAMES", "at least one frame is required")
    if count > settings.max_frames:
        raise ApiError(
            413,
            "TOO_MANY_FRAMES",
            f"at most {settings.max_frames} frames are allowed",
        )


def check_video_bytes(data: bytes, max_bytes: int) -> None:
    """Validate an uploaded video before decoding it."""
    if not data:
        raise ApiError(400, "EMPTY_VIDEO", "video is empty")
    if len(data) > max_bytes:
        raise ApiError(
            413,
            "PAYLOAD_TOO_LARGE",
            f"video exceeds the {max_bytes} byte limit",
        )


def parse_student_ids(raw: str, max_students: int) -> list[str]:
    """Parse the JSON-encoded roster from the multipart form field."""
    try:
        parsed = json.loads(raw)
    except (TypeError, ValueError):
        raise ApiError(
            400, "INVALID_ROSTER", "studentIds must be a JSON array of strings"
        )

    if not isinstance(parsed, list):
        raise ApiError(
            400, "INVALID_ROSTER", "studentIds must be a JSON array of strings"
        )

    roster: list[str] = []
    for value in parsed:
        if not isinstance(value, str):
            raise ApiError(
                400, "INVALID_ROSTER", "studentIds must contain only strings"
            )
        student_id = value.strip()
        if not student_id or len(student_id) > MAX_STUDENT_ID_LENGTH:
            raise ApiError(
                400,
                "INVALID_ROSTER",
                f"every studentId must be 1-{MAX_STUDENT_ID_LENGTH} characters",
            )
        if student_id not in roster:
            roster.append(student_id)

    if not roster:
        raise ApiError(400, "INVALID_ROSTER", "studentIds must not be empty")
    if len(roster) > max_students:
        raise ApiError(
            413,
            "ROSTER_TOO_LARGE",
            f"at most {max_students} students are allowed per scan",
        )
    return roster


def validate_roster_list(values: list[str], max_students: int) -> list[str]:
    """Validate a JSON roster already decoded to a list of strings."""
    roster: list[str] = []
    for value in values:
        student_id = (value or "").strip()
        if not student_id or len(student_id) > MAX_STUDENT_ID_LENGTH:
            raise ApiError(
                400,
                "INVALID_ROSTER",
                f"every studentId must be 1-{MAX_STUDENT_ID_LENGTH} characters",
            )
        if student_id not in roster:
            roster.append(student_id)
    if not roster:
        raise ApiError(400, "INVALID_ROSTER", "studentIds must not be empty")
    if len(roster) > max_students:
        raise ApiError(
            413,
            "ROSTER_TOO_LARGE",
            f"at most {max_students} students are allowed per scan",
        )
    return roster


def validate_student_id(student_id: str) -> str:
    value = (student_id or "").strip()
    if not value or len(value) > MAX_STUDENT_ID_LENGTH:
        raise ApiError(
            400,
            "INVALID_STUDENT_ID",
            f"studentId must be 1-{MAX_STUDENT_ID_LENGTH} characters",
        )
    return value
