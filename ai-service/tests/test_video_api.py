from __future__ import annotations

import json
import tempfile
from pathlib import Path

import cv2
import httpx
import numpy as np
import pytest
from fastapi.testclient import TestClient

import app.main as main_module
from app.config import Settings
from app.main import create_app
from tests.fakes import make_image
from tests.test_api import enroll


@pytest.fixture
def anyio_backend() -> str:
    return "asyncio"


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


def make_dark_video(*, frames: int = 10, fps: int = 10) -> bytes:
    dark = np.full((240, 240, 3), 5, dtype=np.uint8)
    with tempfile.NamedTemporaryFile(suffix=".avi", delete=False) as tmp:
        path = Path(tmp.name)
    writer = cv2.VideoWriter(
        str(path), cv2.VideoWriter_fourcc(*"MJPG"), fps, (240, 240)
    )
    assert writer.isOpened()
    for _ in range(frames):
        writer.write(dark)
    writer.release()
    data = path.read_bytes()
    path.unlink(missing_ok=True)
    return data


def jpeg_tag_from_video(video: bytes, frame_index: int = 0) -> int:
    """Independently decode a video frame, JPEG round-trip it, return its tag."""
    with tempfile.NamedTemporaryFile(suffix=".avi", delete=False) as tmp:
        path = Path(tmp.name)
    path.write_bytes(video)
    cap = cv2.VideoCapture(str(path))
    try:
        frame = None
        for _ in range(frame_index + 1):
            ok, frame = cap.read()
            assert ok, "test video should decode requested frame"
    finally:
        cap.release()
        path.unlink(missing_ok=True)
    ok, buffer = cv2.imencode(".jpg", frame)
    assert ok
    image = cv2.imdecode(buffer, cv2.IMREAD_COLOR)
    assert image is not None
    return int(image[0, 0, 0])


def scan_video(
    client: TestClient,
    video: bytes,
    *,
    student_ids: str | None = None,
    filename: str = "class.avi",
):
    return client.post(
        "/face/scan-video",
        data={
            "sessionId": "s1",
            "classId": "c1",
            "studentIds": student_ids or json.dumps(["u1"]),
        },
        files=[("video", (filename, video, "video/x-msvideo"))],
    )


def test_scan_video_returns_accepted_proposal(client: TestClient) -> None:
    video = make_video(1, frames=10, fps=10)
    tag = jpeg_tag_from_video(video)
    enroll(client, (tag, tag, tag))

    response = scan_video(client, video)

    assert response.status_code == 200
    payload = response.json()
    assert 2 <= payload["framesReceived"] <= 8
    assert payload["framesProcessed"] >= 2
    assert payload["detections"]
    assert payload["proposals"][0]["studentId"] == "u1"
    assert payload["proposals"][0]["accepted"] is True
    assert "embedding" not in response.text


def test_scan_video_one_frame_video_follows_hits_rule(client: TestClient) -> None:
    video = make_video(1, frames=1, fps=10)
    tag = jpeg_tag_from_video(video)
    enroll(client, (tag, tag))

    response = scan_video(client, video)

    assert response.status_code == 200
    payload = response.json()
    assert payload["framesReceived"] == 1
    assert payload["framesProcessed"] == 1
    assert payload["proposals"][0]["hits"] == 1
    assert payload["proposals"][0]["accepted"] is False


def test_scan_video_three_frame_video_sampled_fully(client: TestClient) -> None:
    video = make_video(1, frames=3, fps=10)
    tag = jpeg_tag_from_video(video)
    enroll(client, (tag, tag))

    response = scan_video(client, video)

    assert response.status_code == 200
    payload = response.json()
    assert payload["framesReceived"] == 3
    assert payload["framesProcessed"] == 3
    assert payload["proposals"][0]["accepted"] is True


def test_scan_video_rejects_corrupt_video(client: TestClient) -> None:
    response = scan_video(client, b"not a video")
    assert response.status_code == 400
    assert response.json()["code"] == "INVALID_VIDEO"


def test_scan_video_rejects_empty_video(client: TestClient) -> None:
    response = scan_video(client, b"")
    assert response.status_code == 400
    assert response.json()["code"] == "EMPTY_VIDEO"


def test_scan_video_rejects_invalid_roster(client: TestClient) -> None:
    response = scan_video(client, make_video(), student_ids="not-json")
    assert response.status_code == 400
    assert response.json()["code"] == "INVALID_ROSTER"


def test_scan_video_rejects_too_large_video(tmp_path: Path, engine) -> None:
    settings = Settings(db_path=tmp_path / "big.sqlite3", max_video_bytes=1000)
    with TestClient(create_app(settings=settings, engine=engine)) as test_client:
        response = scan_video(test_client, make_video(frames=10))
    assert response.status_code == 413
    assert response.json()["code"] == "PAYLOAD_TOO_LARGE"


def test_scan_video_rejects_too_long_video(tmp_path: Path, engine) -> None:
    settings = Settings(
        db_path=tmp_path / "long.sqlite3", max_video_duration_sec=1.0
    )
    with TestClient(create_app(settings=settings, engine=engine)) as test_client:
        response = scan_video(test_client, make_video(frames=30, fps=10))
    assert response.status_code == 413
    assert response.json()["code"] == "VIDEO_TOO_LONG"


def test_scan_video_dark_video_returns_no_proposals(
    tmp_path: Path, engine
) -> None:
    settings = Settings(db_path=tmp_path / "dark.sqlite3")
    with TestClient(create_app(settings=settings, engine=engine)) as test_client:
        response = scan_video(test_client, make_dark_video())
    assert response.status_code == 200
    payload = response.json()
    assert payload["framesProcessed"] == 0
    assert payload["framesRejected"]
    assert all(item["reason"] == "too_dark" for item in payload["framesRejected"])
    assert payload["proposals"] == []


@pytest.mark.anyio
async def test_scan_video_processing_runs_off_event_loop(
    tmp_path: Path, engine, monkeypatch
) -> None:
    import threading

    real_sample = main_module.sample_video_frames
    seen_threads: list[threading.Thread] = []

    def recording_sample(*args, **kwargs):
        seen_threads.append(threading.current_thread())
        return real_sample(*args, **kwargs)

    monkeypatch.setattr(main_module, "sample_video_frames", recording_sample)
    app = create_app(
        settings=Settings(db_path=tmp_path / "concurrency.sqlite3"),
        engine=engine,
    )
    video = make_video(1, frames=3, fps=10)
    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.post(
            "/face/scan-video",
            data={
                "sessionId": "s1",
                "classId": "c1",
                "studentIds": json.dumps(["u1"]),
            },
            files=[("video", ("class.avi", video, "video/x-msvideo"))],
        )

    assert response.status_code == 200
    assert seen_threads
    assert seen_threads[0] is not threading.current_thread()
