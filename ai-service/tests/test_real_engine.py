from __future__ import annotations

import os
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

# A real face image is required to exercise dlib. The default points at the
# prototype asset already tracked in the repository; override with AI_TEST_FACE
# to use any consented photo instead.
FIXTURE = Path(
    os.getenv(
        "AI_TEST_FACE",
        Path(__file__).resolve().parents[2]
        / "face_test"
        / "known_faces"
        / "the-dictator.png",
    )
)

pytestmark = [
    pytest.mark.slow,
    pytest.mark.skipif(
        not FIXTURE.is_file(),
        reason=f"real face fixture not found at {FIXTURE} (set AI_TEST_FACE)",
    ),
]


@pytest.fixture(scope="module")
def real_client(tmp_path_factory):
    pytest.importorskip("face_recognition")

    from app.config import Settings
    from app.face.engine import DlibFaceEngine
    from app.main import create_app

    db_path = tmp_path_factory.mktemp("real") / "templates.sqlite3"
    app = create_app(
        settings=Settings(db_path=db_path), engine=DlibFaceEngine("hog")
    )
    with TestClient(app) as client:
        yield client


def test_real_enroll_then_scan(real_client: TestClient) -> None:
    image = FIXTURE.read_bytes()

    enroll = real_client.post(
        "/face/enroll",
        data={"studentId": "u_real", "consentVersion": "v1"},
        files=[
            ("images", (f"photo{index}.png", image, "image/png")) for index in range(3)
        ],
    )
    assert enroll.status_code == 200, enroll.text
    payload = enroll.json()
    assert payload["accepted"] >= 2
    assert payload["templateCount"] == payload["accepted"]

    scan = real_client.post(
        "/face/scan",
        data={
            "sessionId": "s_real",
            "classId": "c_real",
            "studentIds": '["u_real"]',
        },
        files=[
            ("frames", (f"frame{index}.png", image, "image/png")) for index in range(2)
        ],
    )
    assert scan.status_code == 200, scan.text
    result = scan.json()
    assert result["framesProcessed"] == 2
    assert result["detections"], "expected at least one face detection"
    assert result["proposals"], "expected a proposal for the enrolled student"

    proposal = result["proposals"][0]
    assert proposal["studentId"] == "u_real"
    assert proposal["hits"] == 2
    assert proposal["accepted"] is True
    assert proposal["bestDistance"] < 0.3


def test_real_health_counts_templates(real_client: TestClient) -> None:
    health = real_client.get("/health")
    assert health.status_code == 200
    assert health.json()["templatesLoaded"] >= 2
