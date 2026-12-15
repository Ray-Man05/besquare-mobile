from __future__ import annotations

import numpy as np

from app.config import Settings
from app.face.matching import (
    aggregate_proposals,
    distance_to_score,
    match_embedding,
)
from app.face.types import Box, Candidate, Detection

BOX = Box(top=0, right=100, bottom=100, left=0)


def detection(
    frame: int,
    student: str,
    distance: float,
    *,
    runner_up: str | None = None,
    runner_up_distance: float | None = None,
) -> Detection:
    candidates = [Candidate(student_id=student, distance=distance, score=1 - distance)]
    if runner_up is not None and runner_up_distance is not None:
        candidates.append(
            Candidate(
                student_id=runner_up,
                distance=runner_up_distance,
                score=max(0.0, 1 - runner_up_distance),
            )
        )
    return Detection(frame_index=frame, box=BOX, candidates=candidates)


def test_distance_to_score_is_bounded() -> None:
    assert distance_to_score(0.0) == 1.0
    assert distance_to_score(1.0) == 0.5
    assert distance_to_score(2.0) == 0.0
    assert distance_to_score(3.0) == 0.0
    assert abs(distance_to_score(1.05) - 0.44875) < 1e-9


def test_match_embedding_sorts_and_limits() -> None:
    query = np.zeros(128, dtype=np.float32)
    templates = {
        "far": [np.full(128, 0.9, dtype=np.float32)],
        "near": [np.full(128, 0.1, dtype=np.float32)],
        "middle": [np.full(128, 0.5, dtype=np.float32)],
    }
    candidates = match_embedding(query, templates, top_k=2)
    assert [candidate.student_id for candidate in candidates] == ["near", "middle"]
    assert candidates[0].distance < candidates[1].distance


def test_match_embedding_uses_best_template_per_student() -> None:
    query = np.zeros(128, dtype=np.float32)
    templates = {
        "a": [
            np.full(128, 0.9, dtype=np.float32),
            np.full(128, 0.2, dtype=np.float32),
        ]
    }
    candidates = match_embedding(query, templates, top_k=3)
    assert len(candidates) == 1
    assert candidates[0].distance == float(
        np.linalg.norm(np.full(128, 0.2, dtype=np.float32))
    )


def test_match_embedding_ignores_empty_students() -> None:
    assert match_embedding(np.zeros(128, dtype=np.float32), {"a": []}) == []


def test_aggregate_accepts_two_distinct_hits() -> None:
    settings = Settings()
    proposals = aggregate_proposals(
        [detection(0, "u1", 0.20), detection(1, "u1", 0.25)],
        frames_processed=2,
        settings=settings,
    )
    assert len(proposals) == 1
    proposal = proposals[0]
    assert proposal.student_id == "u1"
    assert proposal.hits == 2
    assert proposal.best_distance == 0.20
    assert proposal.frames_processed == 2
    assert proposal.accepted is True


def test_aggregate_counts_one_hit_per_frame() -> None:
    settings = Settings()
    proposals = aggregate_proposals(
        [detection(0, "u1", 0.20), detection(0, "u1", 0.22)],
        frames_processed=2,
        settings=settings,
    )
    assert proposals[0].hits == 1
    assert proposals[0].accepted is False


def test_aggregate_rejects_when_margin_is_too_small() -> None:
    settings = Settings(min_margin=0.08)
    proposals = aggregate_proposals(
        [
            detection(0, "u1", 0.40, runner_up="u2", runner_up_distance=0.45),
            detection(1, "u1", 0.40, runner_up="u2", runner_up_distance=0.45),
        ],
        frames_processed=2,
        settings=settings,
    )
    assert proposals[0].hits == 2
    assert round(proposals[0].margin, 4) == 0.05
    assert proposals[0].accepted is False


def test_aggregate_uses_worst_margin_across_hits() -> None:
    settings = Settings(min_margin=0.08)
    proposals = aggregate_proposals(
        [
            detection(0, "u1", 0.30, runner_up="u2", runner_up_distance=0.60),
            detection(1, "u1", 0.30, runner_up="u2", runner_up_distance=0.33),
        ],
        frames_processed=2,
        settings=settings,
    )
    assert round(proposals[0].margin, 4) == 0.03
    assert proposals[0].accepted is False


def test_aggregate_ignores_faces_above_distance() -> None:
    settings = Settings(match_distance=0.60)
    assert aggregate_proposals(
        [detection(0, "u1", 0.75), detection(1, "u1", 0.75)],
        frames_processed=2,
        settings=settings,
    ) == []


def test_aggregate_sorts_accepted_first() -> None:
    settings = Settings()
    proposals = aggregate_proposals(
        [
            detection(0, "rejected", 0.50),
            detection(0, "accepted", 0.40),
            detection(1, "accepted", 0.40),
        ],
        frames_processed=2,
        settings=settings,
    )
    assert [proposal.student_id for proposal in proposals] == ["accepted", "rejected"]
    assert proposals[0].accepted is True
    assert proposals[1].accepted is False


def test_aggregate_ignores_detections_without_candidates() -> None:
    empty = Detection(frame_index=0, box=BOX, candidates=[])
    assert aggregate_proposals([empty], 1, Settings()) == []


def test_aggregate_without_frames_returns_empty() -> None:
    assert aggregate_proposals([detection(0, "u1", 0.1)], 0, Settings()) == []
