#!/usr/bin/env bash
# Packages each Lambda handler + the shared common.py into its own zip.
# Output goes to ./build/<name>.zip (referenced by terraform/lambda.tf).

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC_DIR="$ROOT_DIR/src/lambda"
BUILD_DIR="$ROOT_DIR/build"

mkdir -p "$BUILD_DIR"
rm -f "$BUILD_DIR"/*.zip

# We don't bundle external pip deps — boto3 is in the Lambda runtime.
# If you add deps, extend this script to pip install into a layer or vendor dir.

FUNCTIONS=(
  "create_transaction"
  "get_transaction"
  "list_transactions"
)

for fn in "${FUNCTIONS[@]}"; do
  echo "Packaging $fn..."
  STAGE_DIR="$(mktemp -d)"
  cp "$SRC_DIR/${fn}.py" "$STAGE_DIR/"
  cp "$SRC_DIR/common.py"  "$STAGE_DIR/"
  (
    cd "$STAGE_DIR"
    zip -q -r "$BUILD_DIR/${fn}.zip" .
  )
  rm -rf "$STAGE_DIR"
  echo "  -> $BUILD_DIR/${fn}.zip"
done

echo "Done. Zips in $BUILD_DIR:"
ls -lh "$BUILD_DIR"
