from __future__ import annotations

from typing import Any
from uuid import uuid4

from fastapi import Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from pydantic import BaseModel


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
        items: list[BaseModel] | None = None,
    ) -> None:
        super().__init__(detail)
        self.status_code = status_code
        self.code = code
        self.detail = detail
        self.items = items


async def api_error_handler(request: Request, exc: ApiError) -> JSONResponse:
    payload: dict[str, Any] = {
        "detail": exc.detail,
        "code": exc.code,
        "requestId": _request_id(request),
    }
    if exc.items:
        payload["items"] = [
            item.model_dump(by_alias=True, exclude_none=True) for item in exc.items
        ]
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
