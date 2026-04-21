#!/usr/bin/env bash
# Simple end-to-end smoke test. Run after `terraform apply`.
# Usage:  API_URL=$(terraform output -raw api_invoke_url) ./tests/test_integration.sh

set -euo pipefail

: "${API_URL:?API_URL env var is required. Run: export API_URL=\$(cd terraform && terraform output -raw api_invoke_url)}"

echo "==> Using API_URL=$API_URL"

echo "==> 1. Happy-path CREATE"
CREATE_BODY=$(cat tests/sample_requests/create.json)
CREATE_RESP=$(curl -fsS -X POST "$API_URL/transactions" \
  -H "Content-Type: application/json" \
  -d "$CREATE_BODY")
echo "$CREATE_RESP"
TX_ID=$(echo "$CREATE_RESP" | python3 -c 'import json,sys;print(json.load(sys.stdin)["id"])')
echo "    Created id=$TX_ID"

echo "==> 2. GET that transaction"
curl -fsS "$API_URL/transactions/$TX_ID" | python3 -m json.tool

echo "==> 3. LIST by user_id"
curl -fsS "$API_URL/transactions?user_id=u_test_001&limit=5" | python3 -m json.tool

echo "==> 4. Validation — invalid body should 400"
INVALID_BODY=$(cat tests/sample_requests/create_invalid.json)
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" -X POST "$API_URL/transactions" \
  -H "Content-Type: application/json" \
  -d "$INVALID_BODY")
if [[ "$HTTP_CODE" != "400" ]]; then
  echo "    FAIL: expected 400, got $HTTP_CODE"
  exit 1
fi
echo "    OK (400)"

echo "==> 5. 404 on missing id"
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" "$API_URL/transactions/does-not-exist")
if [[ "$HTTP_CODE" != "404" ]]; then
  echo "    FAIL: expected 404, got $HTTP_CODE"
  exit 1
fi
echo "    OK (404)"

echo "==> All smoke tests passed."
