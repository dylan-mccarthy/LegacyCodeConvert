#!/usr/bin/env bash
set -euo pipefail

echo "[setup] Verifying Fortran toolchain..."
command -v gfortran || { echo "gfortran missing"; exit 1; }
command -v lfortran && echo "lfortran installed (optional)" || echo "lfortran not present"

echo "[setup] Verifying Node.js runtime..."
command -v node && echo "Node version: $(node -v)" || echo "Node missing"
command -v npm && echo "npm version: $(npm -v)" || echo "npm missing"

echo "[setup] Creating Python virtual environment for auxiliary scripts..."
python3 -m venv .venv
source .venv/bin/activate
pip install --upgrade pip
# Add any helper Python packages here if desired

cat > .env.fortran <<'EOF'
# Environment variables for Fortran builds
export FC=gfortran
export FFLAGS="-O2 -Wall -fcheck=all -fbacktrace"
export OMPFLAGS="-fopenmp"
EOF

echo "[setup] Done. Source .env.fortran to load Fortran vars."
