from __future__ import annotations

from typing import Any
from uuid import uuid4

from fastapi import Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse


def new_request_id() -> str:
    return f"req_{uuid4().hex}"


def _request_id(request: Request | None) -> str:
    if request is not None:
        existing = getattr(request.state, "request_id", None)
        if existing:
            return existing
    return new_request_id()


class ApiError(Exception):
    """An error with a stable machine code and an optional per-image payload."""

    def __init__(
        self,
        status_code: int,
        code: str,
        detail: str,
        *,
        items: list[Any] | None = None,
    ) -> None:
        super().__init__(detail)
        self.status_code = status_code
        self.code = code
        self.detail = detail
        self.items = items


def _items_to_json(items: list[Any] | None) -> list[dict[str, Any]] | None:
    if not items:
        return None
    result: list[dict[str, Any]] = []
    for item in items:
        if hasattr(item, "model_dump"):
            result.append(item.model_dump(by_alias=True, exclude_none=True))
        elif hasattr(item, "__dict__"):
            result.append(
                {
                    key: value
                    for key, value in item.__dict__.items()
                    if value is not None
                }
            )
        else:
            result.append(dict(item))
    return result


async def api_error_handler(request: Request, exc: ApiError) -> JSONResponse:
    payload: dict[str, Any] = {
        "detail": exc.detail,
        "code": exc.code,
        "requestId": _request_id(request),
    }
    items = _items_to_json(exc.items)
    if items is not None:
        payload["items"] = items
    return JSONResponse(status_code=exc.status_code, content=payload)


async def validation_error_handler(
    request: Request, exc: RequestValidationError
) -> JSONResponse:
    first = exc.errors()[0] if exc.errors() else {}
    location = ".".join(str(part) for part in first.get("loc", ()))
    message = first.get("msg", "Invalid request")
    detail = f"{location}: {message}" if location else str(message)
    return JSONResponse(
        status_code=422,
        content={
            "detail": detail,
            "code": "VALIDATION_ERROR",
            "requestId": _request_id(request),
        },
    )
