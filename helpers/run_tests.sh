#!/usr/bin/env bash
# Full lab gate for the laptop and VPS dev_autosaxs checkouts.
# Sibling to helpers/run_portable_gate.sh (portable subset for Cloud Agents).
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

LAPTOP_PY="/home/mikl/.conda/envs/dev_autosaxs/bin/python"
VPS_PY="/home/mslifar/miniconda3/envs/dev_autosaxs/bin/python"
if [[ -n "${PYTHON:-}" ]]; then
  PY="${PYTHON}"
elif [[ -x "${LAPTOP_PY}" ]]; then
  PY="${LAPTOP_PY}"
else
  PY="${VPS_PY}"
fi
if ! PY="$(command -v "${PY}")"; then
  echo "error: Python not found (${PYTHON:-${VPS_PY}}); set PYTHON to the dev_autosaxs interpreter" >&2
  exit 1
fi
PY_DIR="$(cd "$(dirname "${PY}")" && pwd)"
PY="${PY_DIR}/$(basename "${PY}")"
LINT_IMPORTS="${PY_DIR}/lint-imports"

cd "${REPO_DIR}"

LOG_PATH="${REPO_DIR}/commit.log"
{
  echo
  echo "============================================================"
  echo "run_tests.sh started at $(date -Is)"
  echo "cwd: $(pwd)"
  echo "python: ${PY}"
  echo "============================================================"
} >> "${LOG_PATH}"

exec > >(tee -a "${LOG_PATH}") 2>&1

step() {
  echo
  echo "==> $*"
}

PYTEST_OPTS=(-q --tb=short --import-mode=importlib)

step "Commit gate: lint-imports"
if [[ ! -x "${LINT_IMPORTS}" ]]; then
  echo "error: lint-imports not found next to ${PY}; install import-linter (pip install '.[dev]')" >&2
  exit 1
fi
"${LINT_IMPORTS}"

step "Commit gate: skill contracts / CLI"
"${PY}" -m pytest "${REPO_DIR}/tests/must-run/skills" "${PYTEST_OPTS[@]}"

step "Commit gate: real-data light"
"${PY}" -m pytest "${REPO_DIR}/tests/must-run/real_data/light" "${PYTEST_OPTS[@]}"

step "Commit gate: real-data heavy (model_dam; only after light)"
"${PY}" -m pytest "${REPO_DIR}/tests/must-run/real_data/heavy" "${PYTEST_OPTS[@]}"

step "Install autosaxs with GUI extra (needed for guisaxs-liveview tests)"
# PyQt5 > 5.15.11 crashes under xvfb on the VPS.
CONSTRAINTS="$(mktemp)"
trap 'rm -f "${CONSTRAINTS}"' EXIT
echo "PyQt5<=5.15.11" > "${CONSTRAINTS}"
"${PY}" -m pip install -c "${CONSTRAINTS}" -e "${REPO_DIR}[gui]"

step "Commit gate: liveview light (headless)"
cd "${REPO_DIR}"
xvfb-run -a "${PY}" -m pytest tests/must-run/guisaxs_liveview/light -v --tb=short --import-mode=importlib

step "Commit gate: liveview pipeline (headless; no DAM)"
xvfb-run -a "${PY}" -m pytest tests/must-run/guisaxs_liveview/pipeline -v --tb=short --import-mode=importlib

step "Tests OK"
echo "run_tests.sh finished at $(date -Is)"
echo "Note: tests/optional/ and tests/development/ are NOT part of the commit gate."
