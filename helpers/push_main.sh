#!/usr/bin/env bash
# Push laptop main to origin, then sync the VPS checkout.
# Usage: bash helpers/push_main.sh [--sync-only]
set -euo pipefail

LAPTOP_DIR="/home/mikl/KurchatovCoop/autosaxs"
VPS_HOST="vps"
VPS_DIR="/home/mslifar/KurchatovCoop/autosaxs"
SSH_TIMEOUT_S=120

usage() {
  echo "Usage: bash helpers/push_main.sh [--sync-only]"
  echo "  (no option)  on main only: git push origin main, then sync the VPS checkout"
  echo "  --sync-only  only sync the VPS checkout"
}

sync_only=0
case "${1:-}" in
  "") ;;
  --sync-only) sync_only=1 ;;
  -h | --help) usage; exit 0 ;;
  *) usage >&2; exit 2 ;;
esac
if (($# > 1)); then
  usage >&2
  exit 2
fi

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
cwd_repo="$(git rev-parse --show-toplevel 2>/dev/null || true)"
laptop_dir="$(cd "${LAPTOP_DIR}" 2>/dev/null && pwd -P || true)"
if [[ -z "${laptop_dir}" || "${repo_dir}" != "${laptop_dir}" || "${cwd_repo}" != "${laptop_dir}" ]]; then
  echo "error: run this script from the laptop checkout ${LAPTOP_DIR}" >&2
  exit 1
fi
cd "${laptop_dir}"

# Runs on the VPS. Sent inline so it works even if the VPS checkout lacks this script.
vps_sync() {
  set -euo pipefail
  cd "$1"
  export GIT_TERMINAL_PROMPT=0
  git fetch origin
  local branch status
  branch="$(git symbolic-ref --quiet --short HEAD || true)"
  status="$(git status --porcelain --untracked-files=no)"
  if [[ "${branch}" == "main" && -z "${status}" ]]; then
    # git overwrites ignored files by default; refuse instead.
    git merge --ff-only --no-overwrite-ignore origin/main
  else
    echo "VPS: fetched origin; left the checkout on ${branch:-detached HEAD} unchanged (not main, or tracked files modified)."
  fi
}

sync_vps() {
  {
    declare -f vps_sync
    printf 'vps_sync %q </dev/null\n' "${VPS_DIR}"
  } | timeout "${SSH_TIMEOUT_S}" ssh -T \
    -o BatchMode=yes \
    -o ConnectTimeout=10 \
    -o ServerAliveInterval=10 \
    -o ServerAliveCountMax=3 \
    "${VPS_HOST}" bash -s
}

if ((sync_only)); then
  if ! sync_vps; then
    echo "error: VPS sync failed. Retry with: bash helpers/push_main.sh --sync-only" >&2
    exit 1
  fi
  exit 0
fi

branch="$(git symbolic-ref --quiet --short HEAD || true)"
if [[ "${branch}" != "main" ]]; then
  echo "error: not pushing: the checkout is on ${branch:-detached HEAD}, not main." >&2
  exit 1
fi
git push origin main

if ! sync_vps; then
  echo "error: push to origin main landed, but the VPS sync failed." >&2
  echo "Retry the sync with: bash helpers/push_main.sh --sync-only" >&2
  exit 1
fi
