from __future__ import annotations

import sqlite3
import threading
from contextlib import contextmanager
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Iterator
from uuid import uuid4

import numpy as np

EMBEDDING_SIZE = 128


def _utcnow() -> str:
    return datetime.now(timezone.utc).isoformat()


class SqliteTemplateStore:
    """Private embedding store. No images, no names, no Firestore access."""

    def __init__(self, db_path: Path | str) -> None:
        self.db_path = Path(db_path)
        self._lock = threading.Lock()
        self._initialized = False

    @contextmanager
    def _connect(self) -> Iterator[sqlite3.Connection]:
        connection = sqlite3.connect(self.db_path, timeout=10)
        try:
            connection.row_factory = sqlite3.Row
            yield connection
        finally:
            connection.close()

    def initialize(self) -> None:
        self.db_path.parent.mkdir(parents=True, exist_ok=True)
        with self._lock, self._connect() as connection:
            connection.executescript(
                """
                PRAGMA journal_mode = WAL;
                CREATE TABLE IF NOT EXISTS face_templates (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    student_id TEXT NOT NULL,
                    embedding BLOB NOT NULL,
                    model_version TEXT NOT NULL,
                    consent_version TEXT NOT NULL,
                    created_at TEXT NOT NULL
                );
                CREATE INDEX IF NOT EXISTS idx_face_templates_student
                    ON face_templates(student_id);
                CREATE TABLE IF NOT EXISTS enrollment_events (
                    id TEXT PRIMARY KEY,
                    student_id TEXT NOT NULL,
                    action TEXT NOT NULL,
                    template_count INTEGER NOT NULL,
                    model_version TEXT NOT NULL,
                    consent_version TEXT,
                    created_at TEXT NOT NULL
                );
                """
            )
            connection.commit()
        self._initialized = True

    def _ensure_initialized(self) -> None:
        if not self._initialized:
            self.initialize()

    def replace_templates(
        self,
        student_id: str,
        embeddings: list[np.ndarray],
        consent_version: str,
        model_version: str,
    ) -> int:
        self._ensure_initialized()
        if not embeddings:
            raise ValueError("at least one embedding is required")

        created_at = _utcnow()
        audit_id = f"evt_{uuid4().hex}"
        with self._lock, self._connect() as connection:
            connection.execute("BEGIN IMMEDIATE")
            connection.execute(
                "DELETE FROM face_templates WHERE student_id = ?", (student_id,)
            )
            connection.executemany(
                """
                INSERT INTO face_templates
                    (student_id, embedding, model_version, consent_version, created_at)
                VALUES (?, ?, ?, ?, ?)
                """,
                [
                    (
                        student_id,
                        np.asarray(embedding, dtype=np.float32).tobytes(),
                        model_version,
                        consent_version,
                        created_at,
                    )
                    for embedding in embeddings
                ],
            )
            connection.execute(
                """
                INSERT INTO enrollment_events
                    (id, student_id, action, template_count,
                     model_version, consent_version, created_at)
                VALUES (?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    audit_id,
                    student_id,
                    "enroll",
                    len(embeddings),
                    model_version,
                    consent_version,
                    created_at,
                ),
            )
            connection.commit()
        return len(embeddings)

    def get_templates(
        self, student_ids: list[str], model_version: str | None = None
    ) -> dict[str, list[np.ndarray]]:
        self._ensure_initialized()
        unique_ids = [student_id for student_id in dict.fromkeys(student_ids) if student_id]
        if not unique_ids:
            return {}

        placeholders = ",".join("?" for _ in unique_ids)
        params: list[object] = list(unique_ids)
        model_clause = ""
        if model_version:
            model_clause = " AND model_version = ?"
            params.append(model_version)
        with self._lock, self._connect() as connection:
            rows = connection.execute(
                f"""
                SELECT student_id, embedding
                FROM face_templates
                WHERE student_id IN ({placeholders}){model_clause}
                ORDER BY student_id, id
                """,
                params,
            ).fetchall()

        templates: dict[str, list[np.ndarray]] = {}
        for row in rows:
            embedding = np.frombuffer(row["embedding"], dtype=np.float32)
            if embedding.size != EMBEDDING_SIZE:
                continue
            templates.setdefault(row["student_id"], []).append(embedding.copy())
        return templates

    def count_templates(self, student_id: str | None = None) -> int:
        self._ensure_initialized()
        with self._lock, self._connect() as connection:
            if student_id is None:
                row = connection.execute(
                    "SELECT COUNT(*) AS count FROM face_templates"
                ).fetchone()
            else:
                row = connection.execute(
                    "SELECT COUNT(*) AS count FROM face_templates WHERE student_id = ?",
                    (student_id,),
                ).fetchone()
        return int(row["count"]) if row else 0

    def status(self, student_id: str) -> dict[str, Any] | None:
        self._ensure_initialized()
        with self._lock, self._connect() as connection:
            count_row = connection.execute(
                "SELECT COUNT(*) AS count FROM face_templates WHERE student_id = ?",
                (student_id,),
            ).fetchone()
            count = int(count_row["count"]) if count_row else 0
            if count == 0:
                return None
            latest = connection.execute(
                """
                SELECT model_version, consent_version, created_at
                FROM face_templates
                WHERE student_id = ?
                ORDER BY id DESC
                LIMIT 1
                """,
                (student_id,),
            ).fetchone()
        return {
            "template_count": count,
            "model_version": latest["model_version"] if latest else None,
            "consent_version": latest["consent_version"] if latest else None,
            "updated_at": latest["created_at"] if latest else None,
        }

    def delete_templates(
        self, student_id: str, model_version: str = "unknown"
    ) -> tuple[int, str]:
        self._ensure_initialized()
        audit_id = f"evt_{uuid4().hex}"
        created_at = _utcnow()
        with self._lock, self._connect() as connection:
            connection.execute("BEGIN IMMEDIATE")
            count_row = connection.execute(
                "SELECT COUNT(*) AS count FROM face_templates WHERE student_id = ?",
                (student_id,),
            ).fetchone()
            deleted = int(count_row["count"]) if count_row else 0
            connection.execute(
                "DELETE FROM face_templates WHERE student_id = ?", (student_id,)
            )
            connection.execute(
                """
                INSERT INTO enrollment_events
                    (id, student_id, action, template_count,
                     model_version, consent_version, created_at)
                VALUES (?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    audit_id,
                    student_id,
                    "delete",
                    deleted,
                    model_version,
                    None,
                    created_at,
                ),
            )
            connection.commit()
        return deleted, audit_id
