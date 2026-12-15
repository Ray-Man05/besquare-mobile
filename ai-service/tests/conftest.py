from __future__ import annotations

from pathlib import Path

import pytest
from fastapi.testclient import TestClient

from app.config import Settings
from app.main import create_app
from tests.fakes import FakeEngine


@pytest.fixture
def settings(tmp_path: Path) -> Settings:
    return Settings(db_path=tmp_path / "templates.sqlite3", api_key=None)


@pytest.fixture
def engine() -> FakeEngine:
    return FakeEngine()


@pytest.fixture
def app(settings: Settings, engine: FakeEngine):
    return create_app(settings=settings, engine=engine)


@pytest.fixture
def client(app) -> TestClient:
    with TestClient(app) as test_client:
        yield test_client


@pytest.fixture
def auth_settings(tmp_path: Path) -> Settings:
    return Settings(db_path=tmp_path / "auth.sqlite3", api_key="secret-key")


@pytest.fixture
def auth_client(auth_settings: Settings, engine: FakeEngine) -> TestClient:
    app = create_app(settings=auth_settings, engine=engine)
    with TestClient(app) as test_client:
        yield test_client
