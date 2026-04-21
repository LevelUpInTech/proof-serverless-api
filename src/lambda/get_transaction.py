"""GET /transactions/{id} — fetch one transaction by id."""

from __future__ import annotations

import boto3

from common import logger, not_found, response, server_error, table_name

_ddb = boto3.resource("dynamodb")


def handler(event: dict, _context) -> dict:
    path_params = event.get("pathParameters") or {}
    tx_id = path_params.get("id")

    logger.info("get_transaction invoked", extra={"id": tx_id})

    if not tx_id:
        return not_found("Missing id in path")

    try:
        res = _ddb.Table(table_name()).get_item(Key={"id": tx_id})
    except Exception:
        logger.exception("DynamoDB get_item failed")
        return server_error()

    item = res.get("Item")
    if not item:
        return not_found(f"No transaction with id {tx_id}")

    return response(200, item)
