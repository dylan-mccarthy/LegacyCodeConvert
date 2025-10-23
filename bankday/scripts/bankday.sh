#!/usr/bin/env bash
set -euo pipefail

# Wrapper to run bankday_batch with sensible defaults
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENGINE_DIR="${SCRIPT_DIR}/../engine"
DATA_DIR="${SCRIPT_DIR}/../data"
OUT_DIR="${SCRIPT_DIR}/../out"
BIN="${ENGINE_DIR}/bankday_batch"

if [[ ! -x "$BIN" ]]; then
  echo "Error: binary not built. Run: make -C ${ENGINE_DIR}" >&2
  exit 1
fi

# Default arguments
POS="${DATA_DIR}/positions.csv"
SCEN="${DATA_DIR}/scenarios.csv"
ALPHA95="0.95"
ALPHA99="0.99"

usage() {
  cat <<EOF
Usage: bankday.sh [options]
  --positions PATH   Positions CSV (default: ${POS})
  --scenarios PATH   Scenarios CSV (default: ${SCEN})
  --out DIR          Output directory (default: ${OUT_DIR})
  --alpha95 VALUE    Confidence level for VaR95 (default: ${ALPHA95})
  --alpha99 VALUE    Confidence level for VaR99 (default: ${ALPHA99})
  --version          Show application version
  -h, --help         Show this help
EOF
}

ARGS=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --positions) POS="$2"; shift 2;;
    --scenarios) SCEN="$2"; shift 2;;
    --out) OUT_DIR="$2"; shift 2;;
    --alpha95) ALPHA95="$2"; shift 2;;
    --alpha99) ALPHA99="$2"; shift 2;;
    --version) "$BIN" --version; exit 0;;
    -h|--help) usage; exit 0;;
    *) ARGS+=("$1"); shift;;
  esac
done

mkdir -p "$OUT_DIR"
exec "$BIN" --positions "$POS" --scenarios "$SCEN" --out "$OUT_DIR" --alpha95 "$ALPHA95" --alpha99 "$ALPHA99" "${ARGS[@]}"
