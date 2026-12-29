from __future__ import annotations

from fastapi.testclient import TestClient

from tests.fakes import make_image, png_bytes


def vector(first: float = 1.0, second: float = 0.0) -> list[float]:
    values = [0.0] * 128
    values[0] = first
    values[1] = second
    return values


def face(embedding: list[float], *, top: int = 10) -> dict:
    return {
        "box": {"top": top, "right": top + 80, "bottom": top + 80, "left": top},
        "embedding": embedding,
    }


def enroll_embeddings(
    client: TestClient,
    embeddings: list[list[float]],
    *,
    student_id: str = "u1",
    model_version: str = "sface-test-v1",
    consent: str = "v1",
):
    return client.post(
        "/face/enroll-embeddings",
        json={
            "studentId": student_id,
            "consentVersion": consent,
            "modelVersion": model_version,
            "embeddings": embeddings,
        },
    )


def scan_embeddings(
    client: TestClient,
    frames: list[dict],
    *,
    roster: tuple[str, ...] = ("u1",),
    model_version: str = "sface-test-v1",
):
    return client.post(
        "/face/scan-embeddings",
        json={
            "sessionId": "s1",
            "classId": "c1",
            "studentIds": list(roster),
            "modelVersion": model_version,
            "frames": frames,
        },
    )


def test_enroll_embeddings_stores_templates(client: TestClient) -> None:
    response = enroll_embeddings(client, [vector(1.0), vector(0.9, 0.1)])
    assert response.status_code == 200
    payload = response.json()
    assert payload["studentId"] == "u1"
    assert payload["accepted"] == 2
    assert payload["templateCount"] == 2
    assert payload["modelVersion"] == "sface-test-v1"
    assert "embedding" not in response.text
    status = client.get("/face/u1").json()
    assert status["enrolled"] is True
    assert status["templateCount"] == 2


def test_enroll_embeddings_requires_two(client: TestClient) -> None:
    response = enroll_embeddings(client, [vector()])
    assert response.status_code == 422
    assert response.json()["code"] == "INSUFFICIENT_EMBEDDINGS"


def test_enroll_embeddings_rejects_wrong_dimension(client: TestClient) -> None:
    response = enroll_embeddings(client, [[0.1] * 64, [0.1] * 64])
    assert response.status_code == 400
    assert response.json()["code"] == "INVALID_EMBEDDING"


def test_enroll_embeddings_rejects_too_many(client: TestClient) -> None:
    response = enroll_embeddings(client, [vector()] * 6)
    assert response.status_code == 413
    assert response.json()["code"] == "TOO_MANY_EMBEDDINGS"


def test_scan_embeddings_accepts_matching_embedding(client: TestClient) -> None:
    enroll_embeddings(client, [vector(1.0), vector(0.9, 0.1)])
    frames = [
        {"frameIndex": 0, "faces": [face(vector(1.0))]},
        {"frameIndex": 1, "faces": [face(vector(1.0))]},
    ]
    response = scan_embeddings(client, frames)
    assert response.status_code == 200
    payload = response.json()
    assert payload["framesReceived"] == 2
    assert payload["framesProcessed"] == 2
    assert payload["detections"][0]["candidates"][0]["studentId"] == "u1"
    proposal = payload["proposals"][0]
    assert proposal["studentId"] == "u1"
    assert proposal["hits"] == 2
    assert proposal["accepted"] is True
    assert proposal["bestScore"] == 1.0
    assert proposal["bestDistance"] == 0.0
    assert "embedding" not in response.text


def test_scan_embeddings_requires_two_hits(client: TestClient) -> None:
    enroll_embeddings(client, [vector(1.0), vector(0.9, 0.1)])
    response = scan_embeddings(
        client, [{"frameIndex": 0, "faces": [face(vector(1.0))]}]
    )
    assert response.status_code == 200
    proposal = response.json()["proposals"][0]
    assert proposal["hits"] == 1
    assert proposal["accepted"] is False


def test_scan_embeddings_rejects_dissimilar_embedding(client: TestClient) -> None:
    enroll_embeddings(client, [vector(1.0), vector(0.9, 0.1)])
    frames = [
        {"frameIndex": 0, "faces": [face(vector(0.0, 1.0))]},
        {"frameIndex": 1, "faces": [face(vector(0.0, 1.0))]},
    ]
    payload = scan_embeddings(client, frames).json()
    assert payload["detections"][0]["candidates"][0]["studentId"] == "u1"
    assert payload["detections"][0]["candidates"][0]["distance"] > 0.637
    assert payload["proposals"] == []


def test_scan_embeddings_isolates_model_version(client: TestClient) -> None:
    enroll_embeddings(client, [vector()], model_version="sface-v1")
    frames = [{"frameIndex": 0, "faces": [face(vector())]}]
    payload = scan_embeddings(client, frames, model_version="sface-v2").json()
    assert payload["detections"][0]["candidates"] == []
    assert payload["proposals"] == []


def test_scan_embeddings_isolates_roster(client: TestClient) -> None:
    enroll_embeddings(client, [vector()])
    frames = [{"frameIndex": 0, "faces": [face(vector())]}]
    payload = scan_embeddings(client, frames, roster=("u2",)).json()
    assert payload["detections"][0]["candidates"] == []
    assert payload["proposals"] == []


def test_scan_embeddings_validates_frame_count(client: TestClient) -> None:
    arrange = [{"frameIndex": 0, "faces": []}] * 9
    response = scan_embeddings(client, arrange)
    assert response.status_code == 413
    assert response.json()["code"] == "TOO_MANY_FRAMES"


def test_scan_embeddings_validates_roster(client: TestClient) -> None:
    response = scan_embeddings(
        client, [{"frameIndex": 0, "faces": []}], roster=()
    )
    assert response.status_code == 400
    assert response.json()["code"] == "INVALID_ROSTER"


def test_scan_embeddings_rejects_invalid_embedding(client: TestClient) -> None:
    frames = [{"frameIndex": 0, "faces": [face([0.1] * 10)]}]
    response = scan_embeddings(client, frames)
    assert response.status_code == 400
    assert response.json()["code"] == "INVALID_EMBEDDING"


def test_enroll_embeddings_keeps_templates_when_a_value_overflows(
    client: TestClient,
) -> None:
    enroll_embeddings(client, [vector(1.0), vector(0.9, 0.1)])
    # 1e39 is a valid JSON number and a finite float64, but infinity as float32.
    for bad in (vector(1e39), vector(0.0)):
        response = enroll_embeddings(client, [bad, bad])
        assert response.status_code == 400
        assert response.json()["code"] == "INVALID_EMBEDDING"
    assert client.get("/face/u1").json()["templateCount"] == 2


def test_photo_scan_ignores_templates_of_the_phone_model(client: TestClient) -> None:
    # Same vector as the fake engine gives this image, but enrolled by the phone.
    enroll_embeddings(client, [vector(1.0), vector(1.0)])
    frame = ("frame.png", png_bytes(make_image(0)), "image/png")
    response = client.post(
        "/face/scan",
        data={"sessionId": "s1", "classId": "c1", "studentIds": '["u1"]'},
        files=[("frames", frame), ("frames", frame)],
    )
    assert response.status_code == 200
    assert len(response.json()["detections"]) == 2
    assert response.json()["proposals"] == []
