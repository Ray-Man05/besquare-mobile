from __future__ import annotations

from pathlib import Path

import numpy as np

from app.store.sqlite_store import SqliteTemplateStore


def make_store(tmp_path: Path) -> SqliteTemplateStore:
    store = SqliteTemplateStore(tmp_path / "templates.sqlite3")
    store.initialize()
    return store


def embedding(seed: float) -> np.ndarray:
    return np.full(128, seed, dtype=np.float32)


def test_replace_and_read_embeddings(tmp_path: Path) -> None:
    store = make_store(tmp_path)
    count = store.replace_templates(
        "u1", [embedding(0.1), embedding(0.2)], "v1", "model-1"
    )
    assert count == 2

    templates = store.get_templates(["u1"], "model-1")
    assert list(templates) == ["u1"]
    assert len(templates["u1"]) == 2
    assert np.allclose(templates["u1"][0], embedding(0.1))
    assert np.allclose(templates["u1"][1], embedding(0.2))


def test_replace_is_atomic_per_student(tmp_path: Path) -> None:
    store = make_store(tmp_path)
    store.replace_templates("u1", [embedding(0.1), embedding(0.2)], "v1", "model-1")
    store.replace_templates("u1", [embedding(0.3)], "v2", "model-2")

    templates = store.get_templates(["u1"], "model-2")
    assert len(templates["u1"]) == 1
    assert np.allclose(templates["u1"][0], embedding(0.3))


def test_get_templates_filters_roster_and_dedupes(tmp_path: Path) -> None:
    store = make_store(tmp_path)
    store.replace_templates("u1", [embedding(0.1)], "v1", "model-1")
    store.replace_templates("u2", [embedding(0.2)], "v1", "model-1")

    templates = store.get_templates(["u1", "u1", "u3"], "model-1")
    assert list(templates) == ["u1"]


def test_get_templates_ignores_other_model_versions(tmp_path: Path) -> None:
    store = make_store(tmp_path)
    store.replace_templates("u1", [embedding(0.1)], "v1", "old-model")

    assert store.get_templates(["u1"], "new-model") == {}
    assert list(store.get_templates(["u1"], "old-model")) == ["u1"]


def test_get_templates_with_empty_roster(tmp_path: Path) -> None:
    store = make_store(tmp_path)
    assert store.get_templates([], "model-1") == {}


def test_status_for_unknown_student(tmp_path: Path) -> None:
    store = make_store(tmp_path)
    assert store.status("missing") is None
    assert store.count_templates("missing") == 0


def test_status_reports_latest_metadata(tmp_path: Path) -> None:
    store = make_store(tmp_path)
    store.replace_templates("u1", [embedding(0.1)], "v1", "model-1")
    store.replace_templates("u1", [embedding(0.2), embedding(0.3)], "v2", "model-2")

    status = store.status("u1")
    assert status is not None
    assert status["template_count"] == 2
    assert status["consent_version"] == "v2"
    assert status["model_version"] == "model-2"
    assert status["updated_at"]


def test_delete_is_idempotent(tmp_path: Path) -> None:
    store = make_store(tmp_path)
    store.replace_templates("u1", [embedding(0.1), embedding(0.2)], "v1", "model-1")

    deleted, audit_id = store.delete_templates("u1", "model-1")
    assert deleted == 2
    assert audit_id.startswith("evt_")
    assert store.count_templates("u1") == 0

    deleted_again, audit_again = store.delete_templates("u1", "model-1")
    assert deleted_again == 0
    assert audit_again.startswith("evt_")
    assert audit_again != audit_id


def test_delete_leaves_other_students_untouched(tmp_path: Path) -> None:
    store = make_store(tmp_path)
    store.replace_templates("u1", [embedding(0.1)], "v1", "model-1")
    store.replace_templates("u2", [embedding(0.2)], "v1", "model-1")

    store.delete_templates("u1", "model-1")
    assert store.count_templates("u1") == 0
    assert store.count_templates("u2") == 1


def test_count_templates_global(tmp_path: Path) -> None:
    store = make_store(tmp_path)
    assert store.count_templates() == 0
    store.replace_templates("u1", [embedding(0.1)], "v1", "model-1")
    store.replace_templates("u2", [embedding(0.2), embedding(0.3)], "v1", "model-1")
    assert store.count_templates() == 3


def test_replace_requires_embeddings(tmp_path: Path) -> None:
    store = make_store(tmp_path)
    try:
        store.replace_templates("u1", [], "v1", "model-1")
    except ValueError:
        pass
    else:  # pragma: no cover
        raise AssertionError("expected ValueError")
