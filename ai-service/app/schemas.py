from __future__ import annotations

from pydantic import BaseModel, ConfigDict, Field
from pydantic.alias_generators import to_camel


class ApiModel(BaseModel):
    """Base model: camelCase on the wire, snake_case in Python."""

    model_config = ConfigDict(
        alias_generator=to_camel,
        populate_by_name=True,
        from_attributes=True,
        extra="forbid",
    )


class HealthResponse(ApiModel):
    status: str
    service_version: str
    model_version: str
    templates_loaded: int = Field(ge=0)
    uptime_seconds: float = Field(ge=0)


class Box(ApiModel):
    top: int = Field(ge=0)
    right: int = Field(ge=0)
    bottom: int = Field(ge=0)
    left: int = Field(ge=0)


class Candidate(ApiModel):
    student_id: str
    distance: float = Field(ge=0)
    score: float = Field(ge=0, le=1)


class Detection(ApiModel):
    frame_index: int = Field(ge=0)
    box: Box
    candidates: list[Candidate]


class Proposal(ApiModel):
    student_id: str
    best_distance: float = Field(ge=0)
    best_score: float = Field(ge=0, le=1)
    hits: int = Field(ge=0)
    frames_processed: int = Field(ge=0)
    margin: float = Field(ge=0)
    accepted: bool


class FrameRejection(ApiModel):
    index: int = Field(ge=0)
    reason: str


class EnrollItem(ApiModel):
    index: int = Field(ge=0)
    ok: bool
    face_px: int | None = Field(default=None, ge=0)
    blur_score: float | None = Field(default=None, ge=0)
    brightness: float | None = Field(default=None, ge=0, le=1)
    reasons: list[str] = Field(default_factory=list)


class EnrollResponse(ApiModel):
    student_id: str
    accepted: int = Field(ge=0)
    rejected: int = Field(ge=0)
    template_count: int = Field(ge=0)
    model_version: str
    consent_version: str
    items: list[EnrollItem]


class FaceStatusResponse(ApiModel):
    student_id: str
    enrolled: bool
    template_count: int = Field(ge=0)
    model_version: str
    consent_version: str | None = None
    updated_at: str | None = None


class DeleteResponse(ApiModel):
    student_id: str
    deleted: int = Field(ge=0)
    audit_id: str


class ScanResponse(ApiModel):
    request_id: str
    model_version: str
    frames_received: int = Field(ge=0)
    frames_processed: int = Field(ge=0)
    frames_rejected: list[FrameRejection]
    detections: list[Detection]
    proposals: list[Proposal]


class EmbeddingEnrollRequest(ApiModel):
    student_id: str = Field(min_length=1, max_length=128)
    consent_version: str = Field(min_length=1, max_length=64)
    model_version: str = Field(min_length=1, max_length=64)
    embeddings: list[list[float]]


class ScanEmbeddingFace(ApiModel):
    box: Box
    embedding: list[float]


class ScanEmbeddingFrame(ApiModel):
    frame_index: int = Field(ge=0)
    faces: list[ScanEmbeddingFace]


class EmbeddingScanRequest(ApiModel):
    session_id: str = Field(min_length=1, max_length=128)
    class_id: str = Field(min_length=1, max_length=128)
    student_ids: list[str]
    model_version: str = Field(min_length=1, max_length=64)
    frames: list[ScanEmbeddingFrame]


class ErrorResponse(ApiModel):
    detail: str
    code: str
    request_id: str | None = None
    items: list[EnrollItem] | None = None


class VoiceTranscribeResponse(ApiModel):
    transcript: str
    language: str
    model: str
    duration_seconds: float = Field(ge=0)
