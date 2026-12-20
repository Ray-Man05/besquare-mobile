from __future__ import annotations

import tempfile
from pathlib import Path

import cv2
import numpy as np
import pytest

from app.errors import ApiError
from app.face import video as video_module
from app.face.video import _evenly_spaced_indexes, sample_video_frames
from tests.fakes import make_image


def make_video(tag: int = 1, *, frames: int = 10, fps: int = 10) -> bytes:
    with tempfile.NamedTemporaryFile(suffix=".avi", delete=False) as tmp:
        path = Path(tmp.name)
    writer = cv2.VideoWriter(
        str(path), cv2.VideoWriter_fourcc(*"MJPG"), fps, (240, 240)
    )
    assert writer.isOpened()
    for _ in range(frames):
        writer.write(make_image(tag))
    writer.release()
    data = path.read_bytes()
    path.unlink(missing_ok=True)
    return data


def test_sample_video_frames_returns_up_to_max_frames_as_jpeg() -> None:
    frames = sample_video_frames(make_video(frames=10), max_frames=4, max_duration_sec=30)
    assert len(frames) == 4
    for frame in frames:
        assert frame.startswith(b"\xff\xd8")
        decoded = cv2.imdecode(np.frombuffer(frame, dtype=np.uint8), cv2.IMREAD_COLOR)
        assert decoded is not None
        assert decoded.shape[:2] == (240, 240)


def test_sample_video_frames_short_video_returns_available_frames() -> None:
    frames = sample_video_frames(make_video(frames=3), max_frames=8, max_duration_sec=30)
    assert len(frames) == 3
    single = sample_video_frames(make_video(frames=1), max_frames=8, max_duration_sec=30)
    assert len(single) == 1


def test_sample_video_frames_rejects_corrupt_video() -> None:
    with pytest.raises(ApiError) as exc:
        sample_video_frames(b"not a video", max_frames=8, max_duration_sec=30)
    assert exc.value.status_code == 400
    assert exc.value.code == "INVALID_VIDEO"


def test_sample_video_frames_rejects_too_long_video() -> None:
    with pytest.raises(ApiError) as exc:
        sample_video_frames(make_video(frames=30, fps=10), max_frames=8, max_duration_sec=2)
    assert exc.value.status_code == 413
    assert exc.value.code == "VIDEO_TOO_LONG"


def make_video_from_frames(frames: list[np.ndarray], *, fps: int = 10) -> bytes:
    with tempfile.NamedTemporaryFile(suffix=".avi", delete=False) as tmp:
        path = Path(tmp.name)
    height, width = frames[0].shape[:2]
    writer = cv2.VideoWriter(
        str(path), cv2.VideoWriter_fourcc(*"MJPG"), fps, (width, height)
    )
    assert writer.isOpened()
    for frame in frames:
        writer.write(frame)
    writer.release()
    data = path.read_bytes()
    path.unlink(missing_ok=True)
    return data


def _patch_capture_metadata(monkeypatch, fps_value, frame_count_value) -> None:
    real_capture = cv2.VideoCapture

    class FakeCapture:
        def __init__(self, path: str) -> None:
            self._cap = real_capture(path)

        def isOpened(self) -> bool:
            return self._cap.isOpened()

        def get(self, prop: int):
            if prop == cv2.CAP_PROP_FPS:
                return fps_value
            if prop == cv2.CAP_PROP_FRAME_COUNT:
                return frame_count_value
            return self._cap.get(prop)

        def read(self):
            return self._cap.read()

        def release(self) -> None:
            self._cap.release()

    monkeypatch.setattr(video_module.cv2, "VideoCapture", FakeCapture)


def test_evenly_spaced_indexes() -> None:
    assert _evenly_spaced_indexes(10, 4) == [0, 3, 6, 9]
    assert _evenly_spaced_indexes(20, 8) == [0, 3, 5, 8, 11, 14, 16, 19]
    assert _evenly_spaced_indexes(1, 1) == [0]


def test_sample_video_frames_picks_evenly_spaced_frames() -> None:
    values = [20, 45, 70, 95, 120, 145, 170, 195, 220, 245]
    frames_in = [np.full((240, 240, 3), value, dtype=np.uint8) for value in values]
    sampled = sample_video_frames(
        make_video_from_frames(frames_in), max_frames=4, max_duration_sec=30
    )
    assert len(sampled) == 4
    means = []
    for frame in sampled:
        decoded = cv2.imdecode(
            np.frombuffer(frame, dtype=np.uint8), cv2.IMREAD_COLOR
        )
        means.append(float(decoded.mean()))
    for mean, expected in zip(means, [20, 95, 170, 245]):
        assert abs(mean - expected) < 12


def test_sample_video_frames_deletes_temp_file(tmp_path: Path, monkeypatch) -> None:
    monkeypatch.setattr(tempfile, "tempdir", str(tmp_path))
    sample_video_frames(make_video(frames=3), max_frames=2, max_duration_sec=30)
    assert list(tmp_path.iterdir()) == []
    with pytest.raises(ApiError):
        sample_video_frames(b"not a video", max_frames=2, max_duration_sec=30)
    assert list(tmp_path.iterdir()) == []


def test_sample_video_frames_without_metadata_samples_frames(monkeypatch) -> None:
    video = make_video(frames=10, fps=10)
    _patch_capture_metadata(monkeypatch, 0, 0)
    frames = sample_video_frames(video, max_frames=4, max_duration_sec=30)
    assert len(frames) == 4


def test_sample_video_frames_without_metadata_enforces_duration(monkeypatch) -> None:
    video = make_video(frames=30, fps=10)
    _patch_capture_metadata(monkeypatch, 0, 0)
    with pytest.raises(ApiError) as exc:
        sample_video_frames(video, max_frames=8, max_duration_sec=2)
    assert exc.value.status_code == 413
    assert exc.value.code == "VIDEO_TOO_LONG"


def test_sample_video_frames_handles_non_finite_metadata(monkeypatch) -> None:
    video = make_video(frames=10, fps=10)
    _patch_capture_metadata(monkeypatch, float("nan"), float("nan"))
    frames = sample_video_frames(video, max_frames=4, max_duration_sec=30)
    assert len(frames) == 4
