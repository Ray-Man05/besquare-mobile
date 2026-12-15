from __future__ import annotations

import json
import os
from pathlib import Path

import cv2
import numpy as np
import pytest
from fastapi.testclient import TestClient

from app.config import Settings
from tests.fakes import png_bytes

# Defaults to the prototype asset tracked in the repository; override with
# AI_TEST_FACE to use any consented photo instead.
FIXTURE = Path(
    os.getenv(
        "AI_TEST_FACE",
        Path(__file__).resolve().parents[2]
        / "face_test"
        / "known_faces"
        / "the-dictator.png",
    )
)
SETTINGS = Settings()

pytestmark = [
    pytest.mark.slow,
    pytest.mark.skipif(
        not (
            FIXTURE.is_file()
            and SETTINGS.yunet_model_path.is_file()
            and SETTINGS.sface_model_path.is_file()
        ),
        reason="needs the ONNX models (scripts/fetch_models.py) and a face "
        f"fixture at {FIXTURE} (set AI_TEST_FACE)",
    ),
]


def resized(image: np.ndarray, width: int) -> np.ndarray:
    height = round(image.shape[0] * width / image.shape[1])
    return cv2.resize(image, (width, height), interpolation=cv2.INTER_AREA)


def classroom(face: np.ndarray, placements: list[tuple[int, int, int]]) -> bytes:
    """A large gray canvas with the face pasted at (width, x, y) placements."""
    canvas = np.full((2000, 3000, 3), 128, dtype=np.uint8)
    for width, x, y in placements:
        small = resized(face, width)
        canvas[y : y + small.shape[0], x : x + small.shape[1]] = small
    return png_bytes(canvas)


@pytest.fixture(scope="module")
def real_client(tmp_path_factory):
    from app.main import create_app

    settings = Settings(db_path=tmp_path_factory.mktemp("real") / "templates.sqlite3")
    with TestClient(create_app(settings=settings)) as client:
        yield client


def test_real_enroll_then_scan_classroom(real_client: TestClient) -> None:
    face = cv2.imread(str(FIXTURE))
    photos = [
        png_bytes(cv2.resize(face, None, fx=scale, fy=scale))
        for scale in (1.0, 0.75, 1.25)
    ]
    enroll = real_client.post(
        "/face/enroll",
        data={"studentId": "u_real", "consentVersion": "v1"},
        files=[("images", (f"p{i}.png", p, "image/png")) for i, p in enumerate(photos)],
    )
    assert enroll.status_code == 200, enroll.text
    assert enroll.json()["accepted"] >= 2

    frames = [
        classroom(face, [(280, 200, 300), (120, 1500, 900), (60, 2400, 1500)]),
        classroom(face, [(280, 2200, 1100), (120, 300, 1300), (60, 1200, 200)]),
    ]
    scan = real_client.post(
        "/face/scan",
        data={
            "sessionId": "s_real",
            "classId": "c_real",
            "studentIds": json.dumps(["u_real"]),
        },
        files=[("frames", (f"f{i}.png", f, "image/png")) for i, f in enumerate(frames)],
    )
    assert scan.status_code == 200, scan.text
    proposal = scan.json()["proposals"][0]
    assert proposal["studentId"] == "u_real"
    assert proposal["hits"] >= 2
    assert proposal["accepted"] is True


def test_real_blank_image_has_no_detections(real_client: TestClient) -> None:
    blank = png_bytes(np.full((480, 640, 3), 128, dtype=np.uint8))
    scan = real_client.post(
        "/face/scan",
        data={"sessionId": "s", "classId": "c", "studentIds": '["u_real"]'},
        files=[("frames", ("blank.png", blank, "image/png"))],
    )
    assert scan.status_code == 200, scan.text
    assert scan.json()["detections"] == []
