#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENGINE_DIR="$ROOT_DIR/engine"
OUT_DIR="$ROOT_DIR/out"
DATA_DIR="$ROOT_DIR/data"
LOG_FILE="$OUT_DIR/run.log"
GIT_COMMIT=$(git -C "$ROOT_DIR" rev-parse --short HEAD 2>/dev/null || echo "unknown")
export GIT_COMMIT
mkdir -p "$OUT_DIR"
cd "$ENGINE_DIR"
make -s
./bankday_batch --positions "$DATA_DIR/positions.csv" --scenarios "$DATA_DIR/scenarios.csv" --out "$OUT_DIR" --alpha95 0.95 --alpha99 0.99 || exit $? 
