"""POST /transactions — create a transaction record."""

from __future__ import annotations

import datetime as dt
import uuid
from decimal import Decimal

import boto3

from common import (
    bad_request,
    logger,
    parse_body,
    response,
    server_error,
    table_name,
)

_ddb = boto3.resource("dynamodb")


def handler(event: dict, _context) -> dict:
    logger.info("create_transaction invoked", extra={"path": event.get("path")})

    try:
        body = parse_body(event)
    except ValueError as e:
        return bad_request(str(e))

    # API Gateway validator guarantees these are present, but defense-in-depth.
    user_id = body.get("user_id")
    amount = body.get("amount")
    currency = body.get("currency")
    merchant = body.get("merchant", "")

    if not user_id or amount is None or not currency:
        return bad_request("Missing required field (user_id, amount, currency).")

    try:
        amount_dec = Decimal(str(amount))
    except Exception:
        return bad_request("amount must be a number")

    if amount_dec <= 0:
        return bad_request("amount must be > 0")

    now = dt.datetime.now(dt.timezone.utc).isoformat()
    item = {
        "id": str(uuid.uuid4()),
        "user_id": user_id,
        "amount": amount_dec,
        "currency": currency,
        "merchant": merchant,
        "created_at": now,
    }

    try:
        _ddb.Table(table_name()).put_item(Item=item)
    except Exception:
        logger.exception("DynamoDB put_item failed")
        return server_error()

    return response(201, item)
