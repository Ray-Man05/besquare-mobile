from __future__ import annotations

import numpy as np

from app.config import Settings
from app.face.types import Candidate, Detection, Proposal


def distance_to_score(distance: float) -> float:
    """Map distance to a 0..1 display helper.

    This is deliberately not a probability. The decision logic uses distance and
    margin; the score only gives the UI something monotonic to show.
    """
    return max(0.0, min(1.0, 1.0 - float(distance)))


def match_embedding(
    embedding: np.ndarray,
    templates: dict[str, list[np.ndarray]],
    top_k: int = 3,
) -> list[Candidate]:
    query = np.asarray(embedding, dtype=np.float32)
    candidates: list[Candidate] = []

    for student_id, vectors in templates.items():
        if not vectors:
            continue
        distances = [
            float(np.linalg.norm(np.asarray(vector, dtype=np.float32) - query))
            for vector in vectors
        ]
        best_distance = min(distances)
        candidates.append(
            Candidate(
                student_id=student_id,
                distance=best_distance,
                score=distance_to_score(best_distance),
            )
        )

    candidates.sort(key=lambda candidate: (candidate.distance, candidate.student_id))
    return candidates[: max(1, top_k)]


def match_embedding_cosine(
    embedding: np.ndarray,
    templates: dict[str, list[np.ndarray]],
    top_k: int = 3,
) -> list[Candidate]:
    """Match an SFace embedding using cosine similarity (threshold configurable)."""
    query = np.asarray(embedding, dtype=np.float32)
    q_norm = float(np.linalg.norm(query))
    if q_norm == 0.0:
        return []
    candidates: list[Candidate] = []
    for student_id, vectors in templates.items():
        if not vectors:
            continue
        best_cos = -1.0
        for vector in vectors:
            candidate = np.asarray(vector, dtype=np.float32)
            v_norm = float(np.linalg.norm(candidate))
            if v_norm == 0.0:
                continue
            cos = float(np.dot(query, candidate) / (q_norm * v_norm))
            if cos > best_cos:
                best_cos = cos
        if best_cos < -1.0:
            continue
        score = max(0.0, min(1.0, best_cos))
        distance = max(0.0, 1.0 - best_cos)
        candidates.append(
            Candidate(student_id=student_id, distance=distance, score=score)
        )
    candidates.sort(key=lambda candidate: (candidate.distance, candidate.student_id))
    return candidates[: max(1, top_k)]


def aggregate_proposals(
    detections: list[Detection],
    frames_processed: int,
    settings: Settings,
    *,
    match_distance: float | None = None,
    min_margin: float | None = None,
) -> list[Proposal]:
    """Combine per-frame, per-face evidence into one row per student.

    A student gets a hit in a frame only if they are the best candidate for a face
    and that best distance is under the match threshold. The margin is the smallest
    gap to a different student observed across those hits, which is conservative.
    """
    if frames_processed <= 0:
        return []

    distance_limit = settings.match_distance if match_distance is None else match_distance
    margin_min = settings.min_margin if min_margin is None else min_margin
    state: dict[str, dict[str, object]] = {}

    for detection in detections:
        if not detection.candidates:
            continue
        best = detection.candidates[0]
        if best.distance > distance_limit:
            continue

        if len(detection.candidates) > 1:
            margin = detection.candidates[1].distance - best.distance
        else:
            margin = 1.0
        margin = max(0.0, float(margin))

        entry = state.get(best.student_id)
        if entry is None:
            entry = {
                "frames": {detection.frame_index},
                "best_distance": best.distance,
                "best_score": best.score,
                "margin": margin,
            }
            state[best.student_id] = entry
            continue

        frames = entry["frames"]
        assert isinstance(frames, set)
        frames.add(detection.frame_index)
        if best.distance < float(entry["best_distance"]):
            entry["best_distance"] = best.distance
            entry["best_score"] = best.score
        entry["margin"] = min(float(entry["margin"]), margin)

    proposals: list[Proposal] = []
    for student_id, entry in state.items():
        frames = entry["frames"]
        assert isinstance(frames, set)
        hits = len(frames)
        best_distance = float(entry["best_distance"])
        margin = float(entry["margin"])
        accepted = (
            hits >= settings.min_hits
            and best_distance <= distance_limit
            and margin >= margin_min
        )
        proposals.append(
            Proposal(
                student_id=student_id,
                best_distance=best_distance,
                best_score=float(entry["best_score"]),
                hits=hits,
                frames_processed=frames_processed,
                margin=margin,
                accepted=accepted,
            )
        )

    proposals.sort(
        key=lambda proposal: (
            not proposal.accepted,
            proposal.best_distance,
            proposal.student_id,
        )
    )
    return proposals
