from __future__ import annotations

import pytest
from fastapi.testclient import TestClient

from app.config import Settings
from app.errors import ApiError
from app.main import create_app
from tests.fakes import FakeEngine
from tests.test_api import enroll, scan

PROFILES = {
    "u1": {"role": "student", "biometricConsent": True},
    "u2": {"role": "student", "biometricConsent": False},
    "prof": {"role": "prof", "biometricConsent": False},
    "admin": {"role": "admin", "biometricConsent": False},
}


class FakeAuthenticator:
    """Tokens map to uids; profiles are in-memory dicts."""

    def verify(self, token: str) -> str:
        if token not in PROFILES:
            raise ApiError(401, "UNAUTHORIZED", "invalid token")
        return token

    def profile(self, token: str, uid: str) -> dict:
        return PROFILES[uid]


@pytest.fixture
def secured(settings: Settings) -> TestClient:
    app = create_app(
        settings=settings, engine=FakeEngine(), authenticator=FakeAuthenticator()
    )
    with TestClient(app) as test_client:
        yield test_client


def as_user(client: TestClient, uid: str) -> TestClient:
    client.headers["Authorization"] = f"Bearer {uid}"
    return client


def test_health_stays_open(secured: TestClient) -> None:
    assert secured.get("/health").status_code == 200


def test_missing_token_is_401(secured: TestClient) -> None:
    response = enroll(secured)
    assert response.status_code == 401
    assert response.json()["code"] == "UNAUTHORIZED"


def test_bad_token_is_401(secured: TestClient) -> None:
    response = enroll(as_user(secured, "nobody"))
    assert response.status_code == 401
    assert response.json()["code"] == "UNAUTHORIZED"


def test_enroll_for_another_uid_is_403(secured: TestClient) -> None:
    response = enroll(as_user(secured, "u1"), student_id="u2")
    assert response.status_code == 403
    assert response.json()["code"] == "FORBIDDEN"


def test_enroll_without_consent_is_403(secured: TestClient) -> None:
    response = enroll(as_user(secured, "u2"), student_id="u2")
    assert response.status_code == 403
    assert response.json()["code"] == "CONSENT_REQUIRED"


def test_enroll_with_consent_succeeds(secured: TestClient) -> None:
    assert enroll(as_user(secured, "u1")).status_code == 200


def test_student_cannot_scan(secured: TestClient) -> None:
    response = scan(as_user(secured, "u1"))
    assert response.status_code == 403
    assert response.json()["code"] == "FORBIDDEN"


def test_prof_can_scan(secured: TestClient) -> None:
    assert scan(as_user(secured, "prof")).status_code == 200


def test_student_cannot_read_another_student(secured: TestClient) -> None:
    assert as_user(secured, "u1").get("/face/u2").status_code == 403


def test_admin_can_delete_another_student(secured: TestClient) -> None:
    assert enroll(as_user(secured, "u1")).status_code == 200
    response = as_user(secured, "admin").delete("/face/u1")
    assert response.status_code == 200
    assert response.json()["deleted"] == 3


def test_student_can_delete_self(secured: TestClient) -> None:
    assert as_user(secured, "u1").delete("/face/u1").status_code == 200


def test_disabled_authenticator_keeps_existing_behaviour(client: TestClient) -> None:
    assert enroll(client).status_code == 200
    assert scan(client).status_code == 200
    assert client.delete("/face/u1").status_code == 200
