from __future__ import annotations

import re
from pathlib import Path

import pytest
import yaml

CONTRACT_PATH = Path(__file__).resolve().parent.parent / "contract" / "openapi.yaml"
HTTP_METHODS = {"get", "post", "put", "patch", "delete", "head", "options"}


def normalize_path(path: str) -> str:
    """FastAPI names path placeholders after Python params; compare shapes only."""
    return re.sub(r"\{[^}]+\}", "{}", path)


@pytest.fixture(scope="module")
def contract() -> dict:
    return yaml.safe_load(CONTRACT_PATH.read_text(encoding="utf-8"))


@pytest.fixture(scope="module")
def app_module(tmp_path_factory):
    from app.config import Settings
    from app.main import create_app
    from tests.fakes import FakeEngine

    db_path = tmp_path_factory.mktemp("contract") / "templates.sqlite3"
    return create_app(settings=Settings(db_path=db_path), engine=FakeEngine())


@pytest.fixture(scope="module")
def generated(app_module) -> dict:
    return app_module.openapi()


def test_every_contract_path_exists(generated: dict, contract: dict) -> None:
    expected = {normalize_path(path) for path in contract["paths"]}
    actual = {normalize_path(path) for path in generated["paths"]}
    missing = expected - actual
    assert not missing, f"paths missing from the service: {sorted(missing)}"


def test_every_contract_method_and_operation_id(
    generated: dict, contract: dict
) -> None:
    index = {normalize_path(path): path for path in generated["paths"]}
    for path, item in contract["paths"].items():
        actual_path = index[normalize_path(path)]
        for method, operation in item.items():
            if method not in HTTP_METHODS:
                continue
            assert (
                method in generated["paths"][actual_path]
            ), f"{method.upper()} {path} missing"
            actual = generated["paths"][actual_path][method].get("operationId")
            assert actual == operation["operationId"]


def test_contract_schemas_have_matching_properties(
    generated: dict, contract: dict
) -> None:
    components = generated["components"]["schemas"]
    for name, schema in contract["components"]["schemas"].items():
        assert name in components, f"schema {name} missing from the service"
        expected = set(schema.get("properties", {}))
        actual = set(components[name].get("properties", {}))
        assert actual == expected, f"{name} properties differ: {actual ^ expected}"


def test_contract_schemas_have_matching_required_fields(
    generated: dict, contract: dict
) -> None:
    components = generated["components"]["schemas"]
    for name, schema in contract["components"]["schemas"].items():
        expected = set(schema.get("required", []))
        actual = set(components[name].get("required", []))
        assert actual == expected, f"{name} required fields differ: {actual ^ expected}"


@pytest.mark.parametrize(
    "path", ["/face/enroll", "/face/scan", "/face/scan-video", "/voice/transcribe"]
)
def test_multipart_body_fields_match_contract(
    generated: dict, contract: dict, path: str
) -> None:
    media = "multipart/form-data"
    actual_schema_ref = generated["paths"][path]["post"]["requestBody"]["content"][
        media
    ]["schema"]["$ref"]
    actual_schema = generated["components"]["schemas"][
        actual_schema_ref.rsplit("/", 1)[-1]
    ]
    expected_schema = contract["paths"][path]["post"]["requestBody"]["content"][media][
        "schema"
    ]

    assert set(actual_schema["properties"]) == set(expected_schema["properties"])
    assert set(actual_schema.get("required", [])) == set(
        expected_schema.get("required", [])
    )


def test_wire_field_names_are_camel_case(generated: dict) -> None:
    properties = generated["components"]["schemas"]["ScanResponse"]["properties"]
    assert "requestId" in properties
    assert "framesProcessed" in properties
    assert "framesRejected" in properties
    assert (
        "studentId"
        in generated["components"]["schemas"]["Proposal"]["properties"]
    )


def test_enroll_and_scan_accept_multipart(generated: dict) -> None:
    for path in ("/face/enroll", "/face/scan", "/face/scan-video", "/voice/transcribe"):
        content = generated["paths"][path]["post"]["requestBody"]["content"]
        assert "multipart/form-data" in content


def test_embeddings_are_never_part_of_the_public_contract(contract: dict) -> None:
    text = CONTRACT_PATH.read_text(encoding="utf-8")
    for forbidden in ("imageBase64", "attendance:"):
        assert forbidden not in text
    schemas = contract["components"]["schemas"]
    for name in (
        "EnrollResponse",
        "FaceStatusResponse",
        "DeleteResponse",
        "ScanResponse",
        "HealthResponse",
    ):
        properties = schemas[name].get("properties", {})
        assert "embedding" not in properties
        assert "embeddings" not in properties
