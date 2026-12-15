from __future__ import annotations

import json
from typing import Any

import numpy as np
from fastapi.testclient import TestClient

from tests.fakes import (
    TAG_MULTI_FACE,
    TAG_NO_FACE,
    make_flat_image,
    make_image,
    png_bytes,
)


def enroll(
    client: TestClient,
    tags: tuple[int, ...] = (1, 1, 1),
    student_id: str = "u1",
    consent: str = "v1",
):
    files = [
        ("images", (f"img{index}.png", png_bytes(make_image(tag)), "image/png"))
        for index, tag in enumerate(tags)
    ]
    return client.post(
        "/face/enroll",
        data={"studentId": student_id, "consentVersion": consent},
        files=files,
    )


def scan(
    client: TestClient,
    tags: tuple[int, ...] = (1, 1, 1),
    roster: tuple[str, ...] = ("u1",),
    *,
    student_ids: str | None = None,
):
    files = [
        ("frames", (f"frame{index}.png", png_bytes(make_image(tag)), "image/png"))
        for index, tag in enumerate(tags)
    ]
    return client.post(
        "/face/scan",
        data={
            "sessionId": "s1",
            "classId": "c1",
            "studentIds": student_ids or json.dumps(list(roster)),
        },
        files=files,
    )


def body(response) -> dict[str, Any]:
    return response.json()


def test_health_reports_model_and_counts(client: TestClient) -> None:
    response = client.get("/health")
    assert response.status_code == 200
    payload = body(response)
    assert payload["status"] == "ok"
    assert payload["serviceVersion"] == "0.1.0"
    assert payload["modelVersion"].startswith("face_recognition")
    assert payload["templatesLoaded"] == 0
    assert payload["uptimeSeconds"] >= 0
    assert response.headers["x-request-id"].startswith("req_")


def test_enroll_accepts_three_photos(client: TestClient) -> None:
    response = enroll(client, (1, 1, 1))
    assert response.status_code == 200
    payload = body(response)
    assert payload["studentId"] == "u1"
    assert payload["accepted"] == 3
    assert payload["rejected"] == 0
    assert payload["templateCount"] == 3
    assert payload["consentVersion"] == "v1"
    assert len(payload["items"]) == 3
    assert all(item["ok"] for item in payload["items"])
    assert "embedding" not in response.text
    assert "images" not in payload


def test_status_reflects_enrollment(client: TestClient) -> None:
    enroll(client, (1, 2, 1))
    response = client.get("/face/u1")
    assert response.status_code == 200
    payload = body(response)
    assert payload["enrolled"] is True
    assert payload["templateCount"] == 3
    assert payload["consentVersion"] == "v1"
    assert payload["updatedAt"]


def test_status_for_unknown_student(client: TestClient) -> None:
    response = client.get("/face/nobody")
    assert response.status_code == 200
    payload = body(response)
    assert payload["enrolled"] is False
    assert payload["templateCount"] == 0
    assert "consentVersion" not in payload
    assert "updatedAt" not in payload


def test_enroll_requires_two_usable_photos(client: TestClient) -> None:
    response = enroll(client, (1, TAG_NO_FACE))
    assert response.status_code == 422
    payload = body(response)
    assert payload["code"] == "INSUFFICIENT_USABLE_IMAGES"
    assert [item["ok"] for item in payload["items"]] == [True, False]
    assert payload["items"][1]["reasons"] == ["no_face"]
    assert client.get("/face/u1").json()["enrolled"] is False


def test_enroll_rejects_group_photo(client: TestClient) -> None:
    response = enroll(client, (TAG_MULTI_FACE, 1))
    assert response.status_code == 422
    payload = body(response)
    assert payload["items"][0]["reasons"] == ["multiple_faces"]


def test_enroll_replaces_previous_templates(client: TestClient) -> None:
    enroll(client, (1, 1, 1))
    enroll(client, (1, 2), consent="v2")
    status = client.get("/face/u1").json()
    assert status["templateCount"] == 2
    assert status["consentVersion"] == "v2"


def test_failed_enrollment_keeps_previous_templates(client: TestClient) -> None:
    enroll(client, (1, 1, 1))
    response = enroll(client, (1, TAG_NO_FACE))
    assert response.status_code == 422
    status = client.get("/face/u1").json()
    assert status["templateCount"] == 3


def test_enroll_rejects_too_many_images(client: TestClient) -> None:
    response = enroll(client, (1, 1, 1, 1, 1, 1))
    assert response.status_code == 413
    assert body(response)["code"] == "TOO_MANY_IMAGES"


def test_enroll_rejects_unsupported_media(client: TestClient) -> None:
    response = client.post(
        "/face/enroll",
        data={"studentId": "u1", "consentVersion": "v1"},
        files=[("images", ("face.gif", b"GIF89a" + b"\x00" * 32, "image/gif"))],
    )
    assert response.status_code == 415
    assert body(response)["code"] == "UNSUPPORTED_MEDIA"


def test_enroll_rejects_empty_payload(client: TestClient) -> None:
    response = client.post(
        "/face/enroll",
        data={"studentId": "u1", "consentVersion": "v1"},
        files=[("images", ("face.png", b"", "image/png"))],
    )
    assert response.status_code == 400
    assert body(response)["code"] == "EMPTY_IMAGE"


def test_enroll_reports_decode_failure(client: TestClient) -> None:
    response = client.post(
        "/face/enroll",
        data={"studentId": "u1", "consentVersion": "v1"},
        files=[
            ("images", ("bad.png", b"\x89PNG\r\n\x1a\nnot-really", "image/png")),
            ("images", ("good.png", png_bytes(make_image(1)), "image/png")),
        ],
    )
    assert response.status_code == 422
    payload = body(response)
    assert payload["items"][0]["reasons"] == ["decode_failed"]
    assert "facePx" not in payload["items"][0]
    assert "brightness" not in payload["items"][0]


def test_enroll_reports_quality_failure(client: TestClient) -> None:
    response = client.post(
        "/face/enroll",
        data={"studentId": "u1", "consentVersion": "v1"},
        files=[
            ("images", ("flat.png", png_bytes(make_flat_image(1)), "image/png")),
            ("images", ("good.png", png_bytes(make_image(1)), "image/png")),
        ],
    )
    assert response.status_code == 422
    item = body(response)["items"][0]
    assert item["ok"] is False
    assert item["reasons"] == ["too_blurry"]
    assert item["blurScore"] < 60


def test_enroll_reports_embedding_failure(
    client: TestClient, engine
) -> None:
    engine.fail_embed = True
    response = enroll(client, (1, 1))
    assert response.status_code == 422
    assert body(response)["items"][0]["reasons"] == ["embed_failed"]


def test_enroll_requires_consent_version(client: TestClient) -> None:
    response = client.post(
        "/face/enroll",
        data={"studentId": "u1"},
        files=[("images", ("face.png", png_bytes(make_image(1)), "image/png"))],
    )
    assert response.status_code == 422
    assert body(response)["code"] == "VALIDATION_ERROR"


def test_scan_returns_accepted_proposal(client: TestClient) -> None:
    enroll(client, (1, 1, 1))
    response = scan(client, (1, 1, 1))
    assert response.status_code == 200
    payload = body(response)
    assert payload["framesReceived"] == 3
    assert payload["framesProcessed"] == 3
    assert payload["framesRejected"] == []
    assert payload["requestId"] == response.headers["x-request-id"]
    assert len(payload["proposals"]) == 1

    proposal = payload["proposals"][0]
    assert proposal["studentId"] == "u1"
    assert proposal["hits"] == 3
    assert proposal["bestDistance"] == 0.0
    assert proposal["bestScore"] == 1.0
    assert proposal["accepted"] is True

    detection = payload["detections"][0]
    assert detection["frameIndex"] == 0
    assert detection["candidates"][0]["studentId"] == "u1"
    assert set(detection["box"]) == {"top", "right", "bottom", "left"}


def test_scan_requires_two_hits(client: TestClient) -> None:
    enroll(client, (1, 1))
    response = scan(client, (1,))
    assert response.status_code == 200
    proposal = body(response)["proposals"][0]
    assert proposal["hits"] == 1
    assert proposal["accepted"] is False


def test_scan_only_uses_requested_roster(client: TestClient) -> None:
    enroll(client, (1, 1))
    response = scan(client, (1, 1), roster=("u2",))
    payload = body(response)
    assert payload["detections"][0]["candidates"] == []
    assert payload["proposals"] == []


def test_scan_unknown_face_is_not_proposed(client: TestClient) -> None:
    enroll(client, (1, 1))
    response = scan(client, (2, 2))
    payload = body(response)
    assert payload["detections"][0]["candidates"][0]["studentId"] == "u1"
    assert payload["detections"][0]["candidates"][0]["distance"] > 1.0
    assert payload["proposals"] == []


def test_scan_rejects_dark_frames(client: TestClient) -> None:
    enroll(client, (1, 1))
    dark = np.full((240, 240, 3), 5, dtype=np.uint8)
    response = client.post(
        "/face/scan",
        data={
            "sessionId": "s1",
            "classId": "c1",
            "studentIds": json.dumps(["u1"]),
        },
        files=[
            ("frames", ("dark1.png", png_bytes(dark), "image/png")),
            ("frames", ("dark2.png", png_bytes(dark), "image/png")),
        ],
    )
    assert response.status_code == 200
    payload = body(response)
    assert payload["framesProcessed"] == 0
    assert [item["reason"] for item in payload["framesRejected"]] == [
        "too_dark",
        "too_dark",
    ]
    assert payload["proposals"] == []


def test_scan_rejects_invalid_roster_json(client: TestClient) -> None:
    response = scan(client, (1,), student_ids="not-json")
    assert response.status_code == 400
    assert body(response)["code"] == "INVALID_ROSTER"


def test_scan_rejects_non_string_roster(client: TestClient) -> None:
    response = scan(client, (1,), student_ids=json.dumps(["u1", 3]))
    assert response.status_code == 400
    assert body(response)["code"] == "INVALID_ROSTER"


def test_scan_rejects_too_many_frames(client: TestClient) -> None:
    response = scan(client, (1,) * 9)
    assert response.status_code == 413
    assert body(response)["code"] == "TOO_MANY_FRAMES"


def test_scan_skips_faces_that_fail_embedding(client: TestClient, engine) -> None:
    enroll(client, (1, 1))
    engine.fail_embed = True
    payload = body(scan(client, (1, 1)))
    assert payload["framesProcessed"] == 2
    assert payload["detections"] == []
    assert payload["proposals"] == []


def test_scan_reports_decode_failure(client: TestClient) -> None:
    enroll(client, (1, 1))
    response = client.post(
        "/face/scan",
        data={
            "sessionId": "s1",
            "classId": "c1",
            "studentIds": json.dumps(["u1"]),
        },
        files=[
            ("frames", ("good.png", png_bytes(make_image(1)), "image/png")),
            ("frames", ("bad.png", b"\x89PNG\r\n\x1a\nbroken", "image/png")),
        ],
    )
    assert response.status_code == 200
    payload = body(response)
    assert payload["framesReceived"] == 2
    assert payload["framesProcessed"] == 1
    assert payload["framesRejected"] == [{"index": 1, "reason": "decode_failed"}]


def test_scan_rejects_oversized_roster(client: TestClient) -> None:
    roster = [f"u{index}" for index in range(201)]
    response = scan(client, (1,), student_ids=json.dumps(roster))
    assert response.status_code == 413
    assert body(response)["code"] == "ROSTER_TOO_LARGE"


def test_scan_rejects_empty_roster(client: TestClient) -> None:
    response = scan(client, (1,), student_ids="[]")
    assert response.status_code == 400
    assert body(response)["code"] == "INVALID_ROSTER"


def test_scan_rejects_overlong_student_id(client: TestClient) -> None:
    response = scan(client, (1,), student_ids=json.dumps(["x" * 200]))
    assert response.status_code == 400
    assert body(response)["code"] == "INVALID_ROSTER"


def test_invalid_path_student_id(client: TestClient) -> None:
    response = client.get("/face/%20")
    assert response.status_code == 400
    assert body(response)["code"] == "INVALID_STUDENT_ID"


def test_delete_is_idempotent(client: TestClient) -> None:
    enroll(client, (1, 1, 1))
    first = client.delete("/face/u1")
    assert first.status_code == 200
    assert first.json()["deleted"] == 3
    assert first.json()["auditId"].startswith("evt_")

    second = client.delete("/face/u1")
    assert second.status_code == 200
    assert second.json()["deleted"] == 0
    assert client.get("/face/u1").json()["enrolled"] is False


def test_api_key_is_enforced_when_configured(auth_client: TestClient) -> None:
    assert auth_client.get("/health").status_code == 200
    assert auth_client.get("/face/u1").status_code == 401

    response = auth_client.get("/face/u1", headers={"X-API-Key": "secret-key"})
    assert response.status_code == 200
    assert response.json()["studentId"] == "u1"


def test_unknown_route_returns_404(client: TestClient) -> None:
    assert client.get("/nope").status_code == 404
