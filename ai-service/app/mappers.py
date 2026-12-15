from __future__ import annotations

from app.face.types import (
    Candidate,
    Detection,
    EnrollItemResult,
    FrameIssue,
    Proposal,
)
from app.schemas import (
    Box as BoxModel,
    Candidate as CandidateModel,
    Detection as DetectionModel,
    EnrollItem as EnrollItemModel,
    FrameRejection as FrameRejectionModel,
    Proposal as ProposalModel,
)


def box_to_model(box) -> BoxModel:
    return BoxModel(
        top=box.top,
        right=box.right,
        bottom=box.bottom,
        left=box.left,
    )


def candidate_to_model(candidate: Candidate) -> CandidateModel:
    return CandidateModel(
        student_id=candidate.student_id,
        distance=candidate.distance,
        score=candidate.score,
    )


def detection_to_model(detection: Detection) -> DetectionModel:
    return DetectionModel(
        frame_index=detection.frame_index,
        box=box_to_model(detection.box),
        candidates=[candidate_to_model(item) for item in detection.candidates],
    )


def proposal_to_model(proposal: Proposal) -> ProposalModel:
    return ProposalModel(
        student_id=proposal.student_id,
        best_distance=proposal.best_distance,
        best_score=proposal.best_score,
        hits=proposal.hits,
        frames_processed=proposal.frames_processed,
        margin=proposal.margin,
        accepted=proposal.accepted,
    )


def rejection_to_model(rejection: FrameIssue) -> FrameRejectionModel:
    return FrameRejectionModel(index=rejection.index, reason=rejection.reason)


def enroll_item_to_model(item: EnrollItemResult) -> EnrollItemModel:
    return EnrollItemModel(
        index=item.index,
        ok=item.ok,
        face_px=item.face_px,
        blur_score=item.blur_score,
        brightness=item.brightness,
        reasons=list(item.reasons),
    )
