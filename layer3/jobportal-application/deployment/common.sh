#!/usr/bin/env bash
# Shared helper functions executed on private Layer-2 EC2 instances via SSM.
set -euo pipefail
export PATH="$PATH:/snap/bin:/usr/local/bin"

log() {
  echo "[$(date -u +%H:%M:%S)] $*"
}

wait_for_boot() {
  if command -v cloud-init >/dev/null 2>&1; then
    cloud-init status --wait >/dev/null 2>&1 || true
  fi
  while fuser /var/lib/dpkg/lock-frontend >/dev/null 2>&1; do
    sleep 2
  done
}

install_packages() {
  if command -v apt-get >/dev/null 2>&1; then
    local missing=()
    for pkg in "$@"; do
      dpkg -s "$pkg" >/dev/null 2>&1 || missing+=("$pkg")
    done
    if [ "${#missing[@]}" -gt 0 ]; then
      log "Installing packages: ${missing[*]}"
      export DEBIAN_FRONTEND=noninteractive
      apt-get -o DPkg::Lock::Timeout=300 update -y
      apt-get -o DPkg::Lock::Timeout=300 install -y "${missing[@]}"
    fi
  elif command -v dnf >/dev/null 2>&1 || command -v yum >/dev/null 2>&1; then
    local packages=()
    for pkg in "$@"; do
      case "$pkg" in
        python3-venv)
          continue
          ;;
        python3-pip)
          python3 -m pip --version >/dev/null 2>&1 && continue
          ;;
        *)
          command -v "$pkg" >/dev/null 2>&1 && continue
          ;;
      esac
      packages+=("$pkg")
    done
    if [ "${#packages[@]}" -gt 0 ]; then
      log "Installing packages: ${packages[*]}"
      if command -v dnf >/dev/null 2>&1; then
        dnf install -y "${packages[@]}"
      else
        yum install -y "${packages[@]}"
      fi
    fi
  else
    echo "ERROR: No supported package manager found (apt-get, dnf, or yum)" >&2
    return 1
  fi
}
