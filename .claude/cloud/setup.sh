#!/bin/bash
# Setup script for the "watergun" Claude Code cloud environment.
#
# Paste this into the environment's "Setup script" box. It runs once as root on
# Ubuntu 24.04, and the resulting disk is cached, so it only installs things.
# Whatever has to be *running* is started per session by .claude/cloud/start.sh.
#
# Versions are not repeated here: Ruby and Node come from .tool-versions through
# mise, Docker images from docker-compose.yml, gems and packages from lockfiles.
#
# Keep it under ~5 minutes or the environment is not cached.
set -euo pipefail
export PATH="$PATH:/usr/sbin:/sbin"   # dockerd needs iptables

MISE_VERSION=2026.12.19
OVERMIND_VERSION=2.5.1

curl -fsSL --retry 3 -o /usr/local/bin/mise \
  "https://github.com/jdx/mise/releases/download/v${MISE_VERSION}/mise-v${MISE_VERSION}-linux-x64"
chmod +x /usr/local/bin/mise

cat > /etc/profile.d/watergun.sh <<'PROFILE'
export MISE_YES=1
export PATH="${MISE_DATA_DIR:-$HOME/.local/share/mise}/shims:$PATH"
PROFILE
. /etc/profile.d/watergun.sh
mise use --global "overmind@${OVERMIND_VERSION}"

apt-get update -qq || true
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
  libpq-dev libyaml-dev libffi-dev build-essential pkg-config tmux openssh-client

marker=$(find "$PWD" /home /workspace /root -maxdepth 5 -path '*/bin/local-dokku' 2>/dev/null | head -1 || true)
if [ -z "$marker" ]; then
  echo "Watergun checkout not found; start.sh will install the rest at session start"
  exit 0
fi
cd "$(dirname "$marker")/.."

install_dependencies() {
  mise install
  mise exec -- bundle install --jobs 4 --retry 3
  mise exec -- npm ci --no-audit --no-fund
}

pull_images() {
  if ! docker info >/dev/null 2>&1; then
    setsid dockerd >/var/log/dockerd.log 2>&1 &
    for _ in $(seq 30); do docker info >/dev/null 2>&1 && break; sleep 1; done
  fi
  docker compose -f docker-compose.yml pull -q
}

install_dependencies & deps=$!
pull_images & images=$!
wait "$deps"
wait "$images"

# Let dockerd write its state out cleanly before the disk is snapshotted.
if [ -f /var/run/docker.pid ]; then
  kill "$(cat /var/run/docker.pid)" || true
  for _ in $(seq 20); do [ -f /var/run/docker.pid ] || break; sleep 1; done
fi

echo "watergun environment ready"
