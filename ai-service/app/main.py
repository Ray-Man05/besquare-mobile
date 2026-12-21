from __future__ import annotations

import json
import math
import secrets
import time
from typing import Annotated

import numpy as np
from fastapi import Depends, FastAPI, File, Form, Request, UploadFile
from fastapi.concurrency import run_in_threadpool
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.openapi.utils import get_openapi
from fastapi.responses import JSONResponse
from pydantic.alias_generators import to_camel

from app.config import Settings
from app.errors import (
    ApiError,
    api_error_handler,
    new_request_id,
    validation_error_handler,
)
from app.face.engine import DlibFaceEngine, FaceEngine
from app.face.matching import aggregate_proposals, match_embedding_cosine
from app.face.pipeline import build_detections, build_enrollments
from app.face.types import Box, Detection
from app.face.uploads import (
    check_image_bytes,
    check_video_bytes,
    parse_student_ids,
    validate_enroll_count,
    validate_frame_count,
    validate_roster_list,
    validate_student_id,
)
from app.face.video import sample_video_frames
from app.mappers import (
    detection_to_model,
    enroll_item_to_model,
    proposal_to_model,
    rejection_to_model,
)
from app.schemas import (
    DeleteResponse,
    EmbeddingEnrollRequest,
    EmbeddingScanRequest,
    EnrollItem,
    EnrollResponse,
    ErrorResponse,
    FaceStatusResponse,
    HealthResponse,
    ScanResponse,
    VoiceTranscribeResponse,
)
from app.store.sqlite_store import SqliteTemplateStore
from app.voice.transcriber import (
    VoiceTranscriber,
    VoiceTranscriptionError,
    WhisperTranscriber,
    decode_wav_pcm16,
)

TAGS_METADATA = [
    {"name": "system", "description": "Readiness and model information."},
    {"name": "face", "description": "Enrollment and classroom recognition."},
    {
        "name": "voice",
        "description": "Local speech-to-text for roll call (audio not stored).",
    },
]

API_KEY_HEADER = "X-API-Key"


def _validated_embedding(values: list[float], dimension: int) -> np.ndarray:
    if len(values) != dimension:
        raise ApiError(
            400,
            "INVALID_EMBEDDING",
            f"embedding must have {dimension} values, got {len(values)}",
        )
    if not all(math.isfinite(float(value)) for value in values):
        raise ApiError(
            400, "INVALID_EMBEDDING", "embedding values must be finite numbers"
        )
    return np.asarray(values, dtype=np.float32)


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


def _parse_roster_names(raw: str, max_names: int) -> list[str]:
    try:
        parsed = json.loads(raw)
    except (json.JSONDecodeError, TypeError) as exc:
        raise ApiError(
            400,
            "INVALID_ROSTER",
            "rosterNames must be a JSON array of non-empty strings",
        ) from exc
    if not isinstance(parsed, list):
        raise ApiError(
            400,
            "INVALID_ROSTER",
            "rosterNames must be a JSON array of non-empty strings",
        )
    names: list[str] = []
    for item in parsed:
        if not isinstance(item, str) or not item.strip():
            raise ApiError(
                400,
                "INVALID_ROSTER",
                "rosterNames must contain non-empty strings",
            )
        names.append(item.strip())
    if not names:
        raise ApiError(
            400,
            "INVALID_ROSTER",
            "at least one roster name is required",
        )
    if len(names) > max_names:
        raise ApiError(
            400,
            "INVALID_ROSTER",
            f"at most {max_names} roster names are allowed",
        )
    return names


def create_app(
    settings: Settings | None = None,
    store: SqliteTemplateStore | None = None,
    engine: FaceEngine | None = None,
    transcriber: VoiceTranscriber | None = None,
) -> FastAPI:
    settings = settings or Settings.from_env()
    store = store or SqliteTemplateStore(settings.db_path)
    engine = engine or DlibFaceEngine(settings.detector_model)
    transcriber = transcriber or WhisperTranscriber(
        model_name=settings.voice_model,
        compute_type=settings.voice_compute_type,
        cpu_threads=settings.voice_cpu_threads,
        language=settings.voice_language,
        download_root=settings.voice_download_root,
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
    app.state.transcriber = transcriber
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
        # Reject oversized voice uploads BEFORE Starlette parses/spools the
        # multipart body (keeps audio in memory only, never on temp disk).
        if request.url.path == "/voice/transcribe":
            max_body = settings.voice_max_bytes + 16 * 1024
            raw_length = request.headers.get("content-length")
            try:
                declared = int(raw_length) if raw_length is not None else None
            except ValueError:
                declared = None
            if declared is None or declared > max_body:
                return JSONResponse(
                    status_code=413,
                    content={
                        "detail": (
                            "audio must be at most "
                            f"{settings.voice_max_bytes} bytes "
                            "(Content-Length required)"
                        ),
                        "code": "AUDIO_TOO_LARGE",
                        "requestId": request_id,
                    },
                    headers={"X-Request-Id": request_id},
                )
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
        "/voice/transcribe",
        tags=["voice"],
        operation_id="transcribeVoice",
        response_model=VoiceTranscribeResponse,
        responses={
            400: {"model": ErrorResponse},
            401: {"model": ErrorResponse},
            413: {"model": ErrorResponse},
            422: {"model": ErrorResponse},
            503: {"model": ErrorResponse},
        },
    )
    async def transcribe_voice(
        request: Request,
        audio: Annotated[UploadFile, File()],
        roster_names: Annotated[str, Form(alias="rosterNames")],
        _: Annotated[None, Depends(require_api_key)],
    ) -> VoiceTranscribeResponse:
        state = request.app.state
        audio_bytes = await audio.read(settings.voice_max_bytes + 1)
        if not audio_bytes:
            raise ApiError(400, "MISSING_AUDIO", "audio file is required")
        if len(audio_bytes) > settings.voice_max_bytes:
            raise ApiError(
                413,
                "AUDIO_TOO_LARGE",
                f"audio must be at most {settings.voice_max_bytes} bytes",
            )
        names = _parse_roster_names(roster_names, settings.voice_max_roster)
        # Validate the WAV and enforce the duration limit BEFORE running the
        # CPU-heavy model so an overlong clip is rejected immediately.
        try:
            _samples, duration = decode_wav_pcm16(audio_bytes)
        except ValueError as exc:
            raise ApiError(400, "INVALID_AUDIO", str(exc)) from exc
        if duration > settings.voice_max_seconds:
            raise ApiError(
                413,
                "AUDIO_TOO_LONG",
                (
                    f"audio must be at most {settings.voice_max_seconds:g} seconds, "
                    f"got {duration:.2f}"
                ),
            )
        try:
            result = await run_in_threadpool(
                state.transcriber.transcribe, audio_bytes, names
            )
        except VoiceTranscriptionError as exc:
            raise ApiError(503, "VOICE_UNAVAILABLE", str(exc)) from exc
        except ValueError as exc:
            raise ApiError(400, "INVALID_AUDIO", str(exc)) from exc
        return VoiceTranscribeResponse(
            transcript=result.text,
            language=result.language,
            model=result.model,
            duration_seconds=result.duration_seconds,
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
            413: {"model": ErrorResponse},
            415: {"model": ErrorResponse},
            422: {"model": ErrorResponse},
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
    ) -> EnrollResponse:
        state = request.app.state
        student_id = validate_student_id(student_id)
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
            413: {"model": ErrorResponse},
            415: {"model": ErrorResponse},
            422: {"model": ErrorResponse},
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
    ) -> ScanResponse:
        state = request.app.state
        roster = parse_student_ids(student_ids, settings.max_roster)
        validate_frame_count(len(frames), settings)

        payloads: list[bytes] = []
        for index, upload in enumerate(frames):
            data = await upload.read(settings.max_frame_bytes + 1)
            check_image_bytes(data, settings.max_frame_bytes, index)
            payloads.append(data)

        templates = state.store.get_templates(roster)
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

    @app.post(
        "/face/scan-video",
        tags=["face"],
        operation_id="scanClassroomVideo",
        response_model=ScanResponse,
        response_model_exclude_none=True,
        responses={
            400: {"model": ErrorResponse},
            401: {"model": ErrorResponse},
            413: {"model": ErrorResponse},
            422: {"model": ErrorResponse},
        },
    )
    async def scan_classroom_video(
        request: Request,
        session_id: Annotated[
            str, Form(alias="sessionId", min_length=1, max_length=128)
        ],
        class_id: Annotated[str, Form(alias="classId", min_length=1, max_length=128)],
        student_ids: Annotated[str, Form(alias="studentIds", min_length=2)],
        video: Annotated[UploadFile, File()],
        _: Annotated[None, Depends(require_api_key)],
    ) -> ScanResponse:
        state = request.app.state
        roster = parse_student_ids(student_ids, settings.max_roster)
        data = await video.read(settings.max_video_bytes + 1)
        check_video_bytes(data, settings.max_video_bytes)
        payloads = await run_in_threadpool(
            sample_video_frames,
            data,
            max_frames=settings.video_sample_max,
            max_duration_sec=settings.max_video_duration_sec,
        )
        templates = state.store.get_templates(roster)
        outcome = await run_in_threadpool(
            build_detections, payloads, templates, state.engine, settings
        )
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

    @app.post(
        "/face/enroll-embeddings",
        tags=["face"],
        operation_id="enrollFaceEmbeddings",
        response_model=EnrollResponse,
        response_model_exclude_none=True,
        responses={
            400: {"model": ErrorResponse},
            401: {"model": ErrorResponse},
            413: {"model": ErrorResponse},
            422: {"model": ErrorResponse},
        },
    )
    async def enroll_face_embeddings(
        request: Request,
        payload: EmbeddingEnrollRequest,
        _: Annotated[None, Depends(require_api_key)],
    ) -> EnrollResponse:
        state = request.app.state
        student_id = validate_student_id(payload.student_id)
        consent_version = payload.consent_version.strip()
        model_version = payload.model_version.strip()
        if not consent_version or not model_version:
            raise ApiError(
                400, "INVALID_REQUEST", "consentVersion and modelVersion are required"
            )
        if len(payload.embeddings) < settings.min_enroll_accepted:
            raise ApiError(
                422,
                "INSUFFICIENT_EMBEDDINGS",
                f"at least {settings.min_enroll_accepted} usable embeddings are required, "
                f"got {len(payload.embeddings)}",
            )
        if len(payload.embeddings) > settings.max_enroll_images:
            raise ApiError(
                413,
                "TOO_MANY_EMBEDDINGS",
                f"at most {settings.max_enroll_images} embeddings are allowed",
            )
        embeddings = [
            _validated_embedding(values, settings.embedding_dim)
            for values in payload.embeddings
        ]
        template_count = state.store.replace_templates(
            student_id=student_id,
            embeddings=embeddings,
            consent_version=consent_version,
            model_version=model_version,
        )
        items = [
            EnrollItem(index=index, ok=True, reasons=[])
            for index in range(len(embeddings))
        ]
        return EnrollResponse(
            student_id=student_id,
            accepted=len(embeddings),
            rejected=0,
            template_count=template_count,
            model_version=model_version,
            consent_version=consent_version,
            items=items,
        )

    @app.post(
        "/face/scan-embeddings",
        tags=["face"],
        operation_id="scanClassroomEmbeddings",
        response_model=ScanResponse,
        response_model_exclude_none=True,
        responses={
            400: {"model": ErrorResponse},
            401: {"model": ErrorResponse},
            413: {"model": ErrorResponse},
            422: {"model": ErrorResponse},
        },
    )
    async def scan_classroom_embeddings(
        request: Request,
        payload: EmbeddingScanRequest,
        _: Annotated[None, Depends(require_api_key)],
    ) -> ScanResponse:
        state = request.app.state
        roster = validate_roster_list(payload.student_ids, settings.max_roster)
        model_version = payload.model_version.strip()
        if not model_version:
            raise ApiError(400, "INVALID_REQUEST", "modelVersion is required")
        if not payload.frames:
            raise ApiError(400, "MISSING_FRAMES", "at least one frame is required")
        if len(payload.frames) > settings.max_frames:
            raise ApiError(
                413,
                "TOO_MANY_FRAMES",
                f"at most {settings.max_frames} frames are allowed",
            )
        templates = state.store.get_templates(roster, model_version=model_version)
        detections: list[Detection] = []
        for frame in payload.frames:
            if len(frame.faces) > settings.max_faces_per_frame:
                raise ApiError(
                    413,
                    "TOO_MANY_FACES",
                    f"at most {settings.max_faces_per_frame} faces per frame are allowed",
                )
            for face in frame.faces:
                embedding = _validated_embedding(
                    face.embedding, settings.embedding_dim
                )
                candidates = (
                    match_embedding_cosine(embedding, templates, settings.top_k)
                    if templates
                    else []
                )
                detections.append(
                    Detection(
                        frame_index=frame.frame_index,
                        box=Box(
                            top=face.box.top,
                            right=face.box.right,
                            bottom=face.box.bottom,
                            left=face.box.left,
                        ),
                        candidates=candidates,
                    )
                )
        proposals = aggregate_proposals(
            detections,
            len(payload.frames),
            settings,
            match_distance=1.0 - settings.sface_cosine_min,
            min_margin=settings.min_margin,
        )
        return ScanResponse(
            request_id=request.state.request_id,
            model_version=model_version,
            frames_received=len(payload.frames),
            frames_processed=len(payload.frames),
            frames_rejected=[],
            detections=[detection_to_model(detection) for detection in detections],
            proposals=[proposal_to_model(proposal) for proposal in proposals],
        )

    @app.get(
        "/face/{student_id}",
        tags=["face"],
        operation_id="getFaceStatus",
        response_model=FaceStatusResponse,
        response_model_exclude_none=True,
        responses={401: {"model": ErrorResponse}},
    )
    async def get_face_status(
        request: Request,
        student_id: str,
        _: Annotated[None, Depends(require_api_key)],
    ) -> FaceStatusResponse:
        student_id = validate_student_id(student_id)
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
        responses={401: {"model": ErrorResponse}},
    )
    async def delete_face_templates(
        request: Request,
        student_id: str,
        _: Annotated[None, Depends(require_api_key)],
    ) -> DeleteResponse:
        student_id = validate_student_id(student_id)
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


app = create_app()
