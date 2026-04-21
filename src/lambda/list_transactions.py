"""GET /transactions — list recent transactions.

If ?user_id=<id> is supplied, uses the GSI to return that user's transactions
in reverse chronological order (newest first). Otherwise returns a scan
capped at `limit` items (dev-friendly; swap for pagination in prod).
"""

from __future__ import annotations

import boto3
from boto3.dynamodb.conditions import Key

from common import bad_request, gsi_user_index, logger, response, server_error, table_name

_ddb = boto3.resource("dynamodb")
_MAX_LIMIT = 100


def _parse_limit(qs: dict) -> int:
    raw = qs.get("limit", "25") if qs else "25"
    try:
        val = int(raw)
    except (TypeError, ValueError):
        raise ValueError("limit must be an integer")
    if val <= 0 or val > _MAX_LIMIT:
        raise ValueError(f"limit must be between 1 and {_MAX_LIMIT}")
    return val


def handler(event: dict, _context) -> dict:
    qs = event.get("queryStringParameters") or {}
    logger.info("list_transactions invoked", extra={"qs": qs})

    try:
        limit = _parse_limit(qs)
    except ValueError as e:
        return bad_request(str(e))

    table = _ddb.Table(table_name())
    user_id = qs.get("user_id")

    try:
        if user_id:
            res = table.query(
                IndexName=gsi_user_index(),
                KeyConditionExpression=Key("user_id").eq(user_id),
                ScanIndexForward=False,  # newest first
                Limit=limit,
            )
        else:
            # Dev-friendly fallback. In prod: require user_id or add a
            # pagination token and enforce it.
            res = table.scan(Limit=limit)
    except Exception:
        logger.exception("DynamoDB query/scan failed")
        return server_error()

    return response(
        200,
        {
            "items": res.get("Items", []),
            "count": res.get("Count", 0),
        },
    )
