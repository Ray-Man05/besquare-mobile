from __future__ import annotations

from dataclasses import dataclass, field


@dataclass(frozen=True)
class Box:
    top: int
    right: int
    bottom: int
    left: int
    landmarks: tuple[float, ...] = ()

    @property
    def width(self) -> int:
        return max(0, self.right - self.left)

    @property
    def height(self) -> int:
        return max(0, self.bottom - self.top)

    @property
    def short_side(self) -> int:
        return min(self.width, self.height)

    def as_tuple(self) -> tuple[int, int, int, int]:
        return (self.top, self.right, self.bottom, self.left)


@dataclass(frozen=True)
class Candidate:
    student_id: str
    distance: float
    score: float


@dataclass(frozen=True)
class Detection:
    frame_index: int
    box: Box
    candidates: list[Candidate] = field(default_factory=list)


@dataclass(frozen=True)
class Proposal:
    student_id: str
    best_distance: float
    best_score: float
    hits: int
    frames_processed: int
    margin: float
    accepted: bool


@dataclass(frozen=True)
class QualityReport:
    ok: bool
    face_px: int
    blur_score: float
    brightness: float
    reasons: list[str] = field(default_factory=list)


@dataclass(frozen=True)
class EnrollItemResult:
    index: int
    ok: bool
    face_px: int | None = None
    blur_score: float | None = None
    brightness: float | None = None
    reasons: list[str] = field(default_factory=list)


@dataclass(frozen=True)
class FrameIssue:
    index: int
    reason: str
