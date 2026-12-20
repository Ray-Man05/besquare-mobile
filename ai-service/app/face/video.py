from __future__ import annotations

import math
import tempfile
from pathlib import Path

import cv2

from app.errors import ApiError

# Fallback assumption when a container exposes no FPS metadata at all.
_FALLBACK_FPS = 30.0


def _positive_finite(value: object) -> float:
    try:
        number = float(value or 0.0)
    except (TypeError, ValueError):
        return 0.0
    if not math.isfinite(number) or number <= 0:
        return 0.0
    return number


def _evenly_spaced_indexes(total: int, n: int) -> list[int]:
    if n <= 1:
        return [0]
    return [round(i * (total - 1) / (n - 1)) for i in range(n)]


def _collect_frames(cap: cv2.VideoCapture, targets: list[int]) -> list[cv2.typing.MatLike]:
    target_set = set(targets)
    collected: dict[int, cv2.typing.MatLike] = {}
    index = 0
    while len(collected) < len(targets):
        ok, frame = cap.read()
        if not ok:
            break
        if index in target_set:
            collected[index] = frame
        index += 1
    return [collected[i] for i in targets if i in collected]


def sample_video_frames(
    data: bytes, *, max_frames: int, max_duration_sec: float
) -> list[bytes]:
    """Decode a video and return up to max_frames evenly spaced JPEG frames.

    Raw video bytes are written to a temporary file only for OpenCV decoding,
    then deleted in a finally block; only the sampled JPEG frames leave this
    function in memory. When the container lacks frame-count/FPS metadata, the
    decode streams twice: once to count frames and enforce duration (retaining
    nothing), then again to collect only the sampled frames, keeping memory
    bounded to max_frames regardless of the input size.
    """
    tmp_path: Path | None = None
    cap: cv2.VideoCapture | None = None
    try:
        with tempfile.NamedTemporaryFile(suffix=".video", delete=False) as tmp:
            tmp.write(data)
            tmp_path = Path(tmp.name)

        def open_capture() -> cv2.VideoCapture:
            capture = cv2.VideoCapture(str(tmp_path))
            if not capture.isOpened():
                capture.release()
                raise ApiError(400, "INVALID_VIDEO", "could not decode video")
            return capture

        try:
            cap = open_capture()
            fps = _positive_finite(cap.get(cv2.CAP_PROP_FPS))
            total_value = _positive_finite(cap.get(cv2.CAP_PROP_FRAME_COUNT))
            total = int(total_value) if total_value >= 1 else 0

            frames: list[cv2.typing.MatLike] = []
            if fps > 0 and total > 0:
                if total / fps > max_duration_sec:
                    raise ApiError(
                        413,
                        "VIDEO_TOO_LONG",
                        f"video exceeds {max_duration_sec:g} seconds",
                    )
                n = min(max_frames, total)
                targets = _evenly_spaced_indexes(total, n)
                frames = _collect_frames(cap, targets)
            else:
                # No usable metadata: first pass counts frames and measures the
                # duration without retaining frames.
                count = 0
                last_pos_ms = 0.0
                estimated_limit = int(max_duration_sec * _FALLBACK_FPS) + 1
                while True:
                    ok, _ = cap.read()
                    if not ok:
                        break
                    count += 1
                    pos_ms = _positive_finite(cap.get(cv2.CAP_PROP_POS_MSEC))
                    if pos_ms > 0:
                        last_pos_ms = pos_ms
                        if pos_ms / 1000.0 > max_duration_sec:
                            raise ApiError(
                                413,
                                "VIDEO_TOO_LONG",
                                f"video exceeds {max_duration_sec:g} seconds",
                            )
                    elif count > estimated_limit:
                        raise ApiError(
                            413,
                            "VIDEO_TOO_LONG",
                            f"video exceeds {max_duration_sec:g} seconds",
                        )
                if count == 0:
                    raise ApiError(400, "INVALID_VIDEO", "video contains no frames")
                if last_pos_ms <= 0 and count / _FALLBACK_FPS > max_duration_sec:
                    raise ApiError(
                        413,
                        "VIDEO_TOO_LONG",
                        f"video exceeds {max_duration_sec:g} seconds",
                    )
                n = min(max_frames, count)
                targets = _evenly_spaced_indexes(count, n)
                cap.release()
                cap = open_capture()
                frames = _collect_frames(cap, targets)

            if not frames:
                raise ApiError(400, "INVALID_VIDEO", "video contains no frames")

            encoded: list[bytes] = []
            for frame in frames:
                ok, buffer = cv2.imencode(".jpg", frame)
                if ok:
                    encoded.append(buffer.tobytes())
            if not encoded:
                raise ApiError(400, "INVALID_VIDEO", "video contains no frames")
            return encoded
        except cv2.error as exc:
            raise ApiError(400, "INVALID_VIDEO", "could not decode video") from exc
        finally:
            if cap is not None:
                cap.release()
    finally:
        if tmp_path is not None:
            tmp_path.unlink(missing_ok=True)
