"""Shared helpers for Lambda handlers.

Kept intentionally tiny so we don't ship boto3 inside the zip (the Lambda
runtime already includes it).
"""

from __future__ import annotations

import decimal
import json
import logging
import os
from typing import Any

LOG_LEVEL = os.environ.get("LOG_LEVEL", "INFO").upper()

logger = logging.getLogger()
logger.setLevel(LOG_LEVEL)


class _DecimalEncoder(json.JSONEncoder):
    """DynamoDB returns numbers as Decimal; coerce to int/float for JSON."""

    def default(self, o: Any) -> Any:  # noqa: D401
        if isinstance(o, decimal.Decimal):
            if o == o.to_integral_value():
                return int(o)
            return float(o)
        return super().default(o)


def response(status_code: int, body: Any) -> dict:
    """Build an API Gateway proxy response."""
    return {
        "statusCode": status_code,
        "headers": {
            "Content-Type": "application/json",
            "Access-Control-Allow-Origin": "*",
        },
        "body": json.dumps(body, cls=_DecimalEncoder),
    }


def bad_request(message: str) -> dict:
    return response(400, {"error": "bad_request", "message": message})


def not_found(message: str = "Not found") -> dict:
    return response(404, {"error": "not_found", "message": message})


def server_error(message: str = "Internal server error") -> dict:
    return response(500, {"error": "internal_error", "message": message})


def parse_body(event: dict) -> dict:
    raw = event.get("body") or "{}"
    try:
        return json.loads(raw)
    except json.JSONDecodeError as e:
        raise ValueError(f"Invalid JSON: {e}") from e


def table_name() -> str:
    name = os.environ.get("TABLE_NAME")
    if not name:
        raise RuntimeError("TABLE_NAME env var is not set")
    return name


def gsi_user_index() -> str:
    return os.environ.get("GSI_USER_INDEX", "user_id-created_at-index")
