from __future__ import annotations

import logging
import secrets
import time
from typing import Annotated

from fastapi import Depends, FastAPI, File, Form, Request, UploadFile
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.openapi.utils import get_openapi
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from pydantic.alias_generators import to_camel

from app.auth import Authenticator, Caller, FirebaseAuthenticator
from app.config import Settings
from app.errors import (
    ApiError,
    api_error_handler,
    new_request_id,
    validation_error_handler,
)
from app.face.engine import FaceEngine, OpenCvFaceEngine
from app.face.matching import aggregate_proposals
from app.face.pipeline import build_detections, build_enrollments
from app.face.uploads import (
    check_image_bytes,
    parse_student_ids,
    validate_enroll_count,
    validate_frame_count,
    validate_student_id,
)
from app.mappers import (
    detection_to_model,
    enroll_item_to_model,
    proposal_to_model,
    rejection_to_model,
)
from app.schemas import (
    DeleteResponse,
    EnrollResponse,
    ErrorResponse,
    FaceStatusResponse,
    HealthResponse,
    ScanResponse,
)
from app.store.sqlite_store import SqliteTemplateStore

TAGS_METADATA = [
    {"name": "system", "description": "Readiness and model information."},
    {"name": "face", "description": "Enrollment and classroom recognition."},
]

API_KEY_HEADER = "X-API-Key"
STAFF_ROLES = {"prof", "admin"}

logger = logging.getLogger(__name__)
bearer_scheme = HTTPBearer(auto_error=False)


def _camelize_body_schemas(schema: dict) -> dict:
    """FastAPI names generated multipart bodies after Python parameters.

    The runtime accepts the camelCase aliases, so the published schema must say
    the same thing; otherwise generated clients would send snake_case fields.
    """
    components = schema.get("components", {}).get("schemas", {})
    for name, component in components.items():
        if not name.startswith("Body_"):
            continue
        properties = component.get("properties")
        if properties:
            component["properties"] = {
                to_camel(key): value for key, value in properties.items()
            }
        required = component.get("required")
        if required:
            component["required"] = [to_camel(key) for key in required]
    return schema


def require_api_key(request: Request) -> None:
    settings: Settings = request.app.state.settings
    if not settings.api_key:
        return

    provided = request.headers.get(API_KEY_HEADER.lower(), "")
    if not secrets.compare_digest(provided, settings.api_key):
        raise ApiError(401, "UNAUTHORIZED", "missing or invalid API key")


def require_caller(
    request: Request,
    credentials: Annotated[
        HTTPAuthorizationCredentials | None, Depends(bearer_scheme)
    ],
) -> Caller | None:
    authenticator: Authenticator | None = request.app.state.authenticator
    if authenticator is None:
        return None
    if credentials is None:
        raise ApiError(401, "UNAUTHORIZED", "missing bearer token")
    uid = authenticator.verify(credentials.credentials)
    return Caller(uid=uid, token=credentials.credentials)


def _profile(request: Request, caller: Caller) -> dict:
    return request.app.state.authenticator.profile(caller.token, caller.uid)


def _require_role(request: Request, caller: Caller | None, roles: set[str]) -> None:
    if caller is not None and _profile(request, caller)["role"] not in roles:
        raise ApiError(403, "FORBIDDEN", "your role cannot do this")


def _require_self_or_admin(
    request: Request, caller: Caller | None, student_id: str
) -> None:
    if caller is not None and caller.uid != student_id:
        _require_role(request, caller, {"admin"})


def create_app(
    settings: Settings | None = None,
    store: SqliteTemplateStore | None = None,
    engine: FaceEngine | None = None,
    authenticator: Authenticator | None = None,
) -> FastAPI:
    settings = settings or Settings.from_env()
    store = store or SqliteTemplateStore(settings.db_path)
    engine = engine or OpenCvFaceEngine(settings)
    if authenticator is None and settings.firebase_project_id:
        authenticator = FirebaseAuthenticator(settings.firebase_project_id)
    if authenticator is None:
        logger.warning(
            "AI_FIREBASE_PROJECT_ID is not set: Firebase auth is disabled "
            "(local development only)"
        )

    store.initialize()
    started_at = time.monotonic()

    app = FastAPI(
        title="Smart Absence AI Service",
        version=settings.service_version,
        description=(
            "Face enrollment and classroom recognition. Stores 128-D embeddings "
            "only, never raw images or names, and never writes attendance."
        ),
        openapi_tags=TAGS_METADATA,
        docs_url="/docs",
        redoc_url=None,
    )
    app.state.settings = settings
    app.state.store = store
    app.state.engine = engine
    app.state.authenticator = authenticator
    app.state.clock = lambda: time.monotonic() - started_at

    app.add_middleware(
        CORSMiddleware,
        allow_origins=list(settings.cors_origins),
        allow_methods=["GET", "POST", "DELETE"],
        allow_headers=["*"],
        expose_headers=["X-Request-Id"],
    )

    app.add_exception_handler(ApiError, api_error_handler)
    app.add_exception_handler(RequestValidationError, validation_error_handler)

    @app.middleware("http")
    async def request_id_middleware(request: Request, call_next):
        request_id = request.headers.get("x-request-id") or new_request_id()
        request.state.request_id = request_id
        response = await call_next(request)
        response.headers["X-Request-Id"] = request_id
        return response

    @app.get(
        "/health",
        tags=["system"],
        operation_id="getHealth",
        response_model=HealthResponse,
        responses={503: {"model": ErrorResponse}},
    )
    async def health(request: Request) -> HealthResponse:
        state = request.app.state
        try:
            templates = state.store.count_templates()
        except Exception as exc:  # pragma: no cover - defensive
            raise ApiError(
                503, "STORE_UNAVAILABLE", f"template store unavailable: {exc}"
            )

        return HealthResponse(
            status="ok",
            service_version=settings.service_version,
            model_version=settings.model_version,
            templates_loaded=templates,
            uptime_seconds=round(max(0.0, state.clock()), 3),
        )

    @app.post(
        "/face/enroll",
        tags=["face"],
        operation_id="enrollFace",
        response_model=EnrollResponse,
        response_model_exclude_none=True,
        responses={
            400: {"model": ErrorResponse},
            401: {"model": ErrorResponse},
            403: {"model": ErrorResponse},
            413: {"model": ErrorResponse},
            415: {"model": ErrorResponse},
            422: {"model": ErrorResponse},
            503: {"model": ErrorResponse},
        },
    )
    async def enroll_face(
        request: Request,
        student_id: Annotated[
            str, Form(alias="studentId", min_length=1, max_length=128)
        ],
        consent_version: Annotated[
            str, Form(alias="consentVersion", min_length=1, max_length=64)
        ],
        images: Annotated[list[UploadFile], File()],
        _: Annotated[None, Depends(require_api_key)],
        caller: Annotated[Caller | None, Depends(require_caller)],
    ) -> EnrollResponse:
        state = request.app.state
        student_id = validate_student_id(student_id)
        if caller is not None:
            if caller.uid != student_id:
                raise ApiError(403, "FORBIDDEN", "you can only enroll yourself")
            if not _profile(request, caller)["biometricConsent"]:
                raise ApiError(
                    403, "CONSENT_REQUIRED", "biometric consent is not given"
                )
        validate_enroll_count(len(images), settings)

        payloads: list[bytes] = []
        for index, upload in enumerate(images):
            data = await upload.read(settings.max_enroll_image_bytes + 1)
            check_image_bytes(data, settings.max_enroll_image_bytes, index)
            payloads.append(data)

        outcome = build_enrollments(payloads, state.engine, settings)
        items = [enroll_item_to_model(item) for item in outcome.items]

        if outcome.accepted < settings.min_enroll_accepted:
            raise ApiError(
                422,
                "INSUFFICIENT_USABLE_IMAGES",
                (
                    "at least "
                    f"{settings.min_enroll_accepted} usable photos are required, "
                    f"got {outcome.accepted}"
                ),
                items=items,
            )

        template_count = state.store.replace_templates(
            student_id=student_id,
            embeddings=outcome.embeddings,
            consent_version=consent_version,
            model_version=settings.model_version,
        )

        return EnrollResponse(
            student_id=student_id,
            accepted=outcome.accepted,
            rejected=len(items) - outcome.accepted,
            template_count=template_count,
            model_version=settings.model_version,
            consent_version=consent_version,
            items=items,
        )

    @app.post(
        "/face/scan",
        tags=["face"],
        operation_id="scanClassroom",
        response_model=ScanResponse,
        response_model_exclude_none=True,
        responses={
            400: {"model": ErrorResponse},
            401: {"model": ErrorResponse},
            403: {"model": ErrorResponse},
            413: {"model": ErrorResponse},
            415: {"model": ErrorResponse},
            422: {"model": ErrorResponse},
            503: {"model": ErrorResponse},
        },
    )
    async def scan_classroom(
        request: Request,
        session_id: Annotated[
            str, Form(alias="sessionId", min_length=1, max_length=128)
        ],
        class_id: Annotated[str, Form(alias="classId", min_length=1, max_length=128)],
        student_ids: Annotated[str, Form(alias="studentIds", min_length=2)],
        frames: Annotated[list[UploadFile], File()],
        _: Annotated[None, Depends(require_api_key)],
        caller: Annotated[Caller | None, Depends(require_caller)],
    ) -> ScanResponse:
        state = request.app.state
        _require_role(request, caller, STAFF_ROLES)
        roster = parse_student_ids(student_ids, settings.max_roster)
        validate_frame_count(len(frames), settings)

        payloads: list[bytes] = []
        for index, upload in enumerate(frames):
            data = await upload.read(settings.max_frame_bytes + 1)
            check_image_bytes(data, settings.max_frame_bytes, index)
            payloads.append(data)

        templates = state.store.get_templates(roster, settings.model_version)
        outcome = build_detections(payloads, templates, state.engine, settings)
        proposals = aggregate_proposals(
            outcome.detections, outcome.frames_processed, settings
        )

        return ScanResponse(
            request_id=request.state.request_id,
            model_version=settings.model_version,
            frames_received=len(payloads),
            frames_processed=outcome.frames_processed,
            frames_rejected=[
                rejection_to_model(rejection) for rejection in outcome.rejections
            ],
            detections=[
                detection_to_model(detection) for detection in outcome.detections
            ],
            proposals=[proposal_to_model(proposal) for proposal in proposals],
        )

    @app.get(
        "/face/{student_id}",
        tags=["face"],
        operation_id="getFaceStatus",
        response_model=FaceStatusResponse,
        response_model_exclude_none=True,
        responses={
            401: {"model": ErrorResponse},
            403: {"model": ErrorResponse},
            503: {"model": ErrorResponse},
        },
    )
    async def get_face_status(
        request: Request,
        student_id: str,
        _: Annotated[None, Depends(require_api_key)],
        caller: Annotated[Caller | None, Depends(require_caller)],
    ) -> FaceStatusResponse:
        student_id = validate_student_id(student_id)
        _require_self_or_admin(request, caller, student_id)
        status = request.app.state.store.status(student_id)
        if status is None:
            return FaceStatusResponse(
                student_id=student_id,
                enrolled=False,
                template_count=0,
                model_version=settings.model_version,
            )
        return FaceStatusResponse(
            student_id=student_id,
            enrolled=True,
            template_count=status["template_count"],
            model_version=status["model_version"] or settings.model_version,
            consent_version=status["consent_version"],
            updated_at=status["updated_at"],
        )

    @app.delete(
        "/face/{student_id}",
        tags=["face"],
        operation_id="deleteFaceTemplates",
        response_model=DeleteResponse,
        responses={
            401: {"model": ErrorResponse},
            403: {"model": ErrorResponse},
            503: {"model": ErrorResponse},
        },
    )
    async def delete_face_templates(
        request: Request,
        student_id: str,
        _: Annotated[None, Depends(require_api_key)],
        caller: Annotated[Caller | None, Depends(require_caller)],
    ) -> DeleteResponse:
        student_id = validate_student_id(student_id)
        _require_self_or_admin(request, caller, student_id)
        deleted, audit_id = request.app.state.store.delete_templates(
            student_id, settings.model_version
        )
        return DeleteResponse(
            student_id=student_id, deleted=deleted, audit_id=audit_id
        )

    def custom_openapi() -> dict:
        if app.openapi_schema:
            return app.openapi_schema
        schema = get_openapi(
            title=app.title,
            version=app.version,
            description=app.description,
            routes=app.routes,
            tags=TAGS_METADATA,
        )
        app.openapi_schema = _camelize_body_schemas(schema)
        return app.openapi_schema

    app.openapi = custom_openapi

    return app
