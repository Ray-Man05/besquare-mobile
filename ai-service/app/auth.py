from __future__ import annotations

from dataclasses import dataclass
from typing import Protocol

import requests
from google.auth.exceptions import TransportError
from google.auth.transport import requests as google_requests
from google.oauth2 import id_token

from app.errors import ApiError

FIRESTORE_URL = (
    "https://firestore.googleapis.com/v1/projects/{project}"
    "/databases/(default)/documents/users/{uid}"
)
FIRESTORE_TIMEOUT_SECONDS = 5


@dataclass(frozen=True)
class Caller:
    uid: str
    token: str


class Authenticator(Protocol):
    def verify(self, token: str) -> str:
        ...

    def profile(self, token: str, uid: str) -> dict:
        ...


class FirebaseAuthenticator:
    """Verifies Firebase ID tokens and reads the caller's own user document."""

    def __init__(self, project_id: str) -> None:
        self.project_id = project_id

    def verify(self, token: str) -> str:
        try:
            claims = id_token.verify_firebase_token(
                token, google_requests.Request(), audience=self.project_id
            )
        except TransportError as exc:
            raise ApiError(
                503, "AUTH_UNAVAILABLE", "could not fetch Firebase signing keys"
            ) from exc
        except ValueError as exc:
            raise ApiError(401, "UNAUTHORIZED", "invalid Firebase ID token") from exc

        uid = claims.get("sub")
        issuer = f"https://securetoken.google.com/{self.project_id}"
        if claims.get("iss") != issuer or not uid:
            raise ApiError(401, "UNAUTHORIZED", "invalid Firebase ID token")
        return str(uid)

    def profile(self, token: str, uid: str) -> dict:
        # Reading with the caller's own token makes Firestore security rules
        # decide access, so no service account is needed.
        try:
            response = requests.get(
                FIRESTORE_URL.format(project=self.project_id, uid=uid),
                headers={"Authorization": f"Bearer {token}"},
                timeout=FIRESTORE_TIMEOUT_SECONDS,
            )
        except requests.RequestException as exc:
            raise ApiError(
                503, "AUTH_UNAVAILABLE", "user profile lookup failed"
            ) from exc

        if response.status_code in (403, 404):
            raise ApiError(403, "FORBIDDEN", "no readable user profile")
        if not response.ok:
            raise ApiError(503, "AUTH_UNAVAILABLE", "user profile lookup failed")

        fields = response.json().get("fields", {})
        return {
            "role": fields.get("role", {}).get("stringValue", ""),
            "biometricConsent": fields.get("biometricConsent", {}).get(
                "booleanValue", False
            ),
        }
