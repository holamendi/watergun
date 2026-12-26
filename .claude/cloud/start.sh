#!/bin/bash
# SessionStart hook: brings Watergun's dev stack up in a Claude Code cloud session.
#
# Does nothing on your own machine. Safe to re-run at any time:
#   CLAUDE_CODE_REMOTE=true .claude/cloud/start.sh
# Toolchains and images come from .claude/cloud/setup.sh.
[ "${CLAUDE_CODE_REMOTE:-}" = "true" ] || exit 0

set -uo pipefail
export PATH="$PATH:/usr/sbin:/sbin"   # dockerd needs iptables
cd "${CLAUDE_PROJECT_DIR:-$(dirname "$0")/../..}" || exit 0
LOG=/tmp/watergun-start.log
: > "$LOG"

fail() {
  echo "Watergun cloud setup: $1 FAILED. Last lines of $LOG:"
  tail -15 "$LOG"
  exit 0   # never block the session; the agent can read this and fix it
}

# ── Toolchain ──────────────────────────────────────────────
[ -f /etc/profile.d/watergun.sh ] || {
  echo "Watergun cloud setup: toolchain missing. Run: bash .claude/cloud/setup.sh, then .claude/cloud/start.sh"
  exit 0
}
. /etc/profile.d/watergun.sh
if [ -n "${CLAUDE_ENV_FILE:-}" ]; then
  cat /etc/profile.d/watergun.sh >> "$CLAUDE_ENV_FILE"
fi

# ── Docker ─────────────────────────────────────────────────
if ! docker info >/dev/null 2>&1; then
  rm -f /var/run/docker.pid
  # See .claude/cloud/runc-with-ca for why Docker gets a wrapped runc.
  mkdir -p /opt/watergun/libexec
  install -m 755 .claude/cloud/runc-with-ca /opt/watergun/libexec/runc
  PATH="/opt/watergun/libexec:$PATH" setsid dockerd >/var/log/dockerd.log 2>&1 < /dev/null &
  for _ in $(seq 30); do docker info >/dev/null 2>&1 && break; sleep 1; done
fi
docker info >>"$LOG" 2>&1 || fail "starting Docker (see /var/log/dockerd.log)"

# ── Dependencies ───────────────────────────────────────────
mise install >>"$LOG" 2>&1 || fail "mise install"
bundle check >>"$LOG" 2>&1 || bundle install --jobs 4 --retry 3 >>"$LOG" 2>&1 || fail "bundle install"
if [ ! -d node_modules ] || [ package-lock.json -nt node_modules/.package-lock.json ]; then
  npm ci --no-audit --no-fund >>"$LOG" 2>&1 || fail "npm ci"
fi
git config core.hooksPath .githooks

# ── Throwaway encryption keys, per machine ─────────────────
for file in .env.development.local .env.test; do
  [ -f "$file" ] && continue
  for key in PRIMARY_KEY DETERMINISTIC_KEY KEY_DERIVATION_SALT; do
    echo "ACTIVE_RECORD_ENCRYPTION_$key=$(openssl rand -hex 32)"
  done > "$file"
done

# ── Postgres and databases ─────────────────────────────────
docker compose -f docker-compose.yml -p watergun up -d postgres >>"$LOG" 2>&1 || fail "starting Postgres"
for _ in $(seq 60); do
  docker exec watergun-postgres pg_isready -h 127.0.0.1 -U watergun >/dev/null 2>&1 && break
  sleep 1
done
bin/rails db:prepare >>"$LOG" 2>&1 || fail "db:prepare"
bin/rails db:seed >>"$LOG" 2>&1 || fail "db:seed"

# ── Local Dokku ────────────────────────────────────────────
bin/local-dokku setup >>"$LOG" 2>&1 || fail "bin/local-dokku setup"

# Docker creates this folder as root when it mounts the storage volume, which
# stops Dokku from recording builds.
docker exec watergun-dokku chown dokku:dokku /mnt/dokku/var/lib/dokku/data >>"$LOG" 2>&1

# Cloud machines have no IPv6, and nginx refuses configs that listen on it.
if [ ! -e /proc/net/if_inet6 ]; then
  docker exec watergun-dokku bash -c '
    sed -i "/listen .*NGINX_BIND_ADDRESS_IP6/d" /var/lib/dokku/plugins/available/nginx-vhosts/templates/nginx.conf.sigil
    sed -i "/listen .*\[::\]/d" /var/lib/dokku/plugins/available/nginx-vhosts/templates/default-site*.conf /etc/nginx/conf.d/00-default-vhost.conf
    for conf in /home/dokku/*/nginx.conf; do [ -f "$conf" ] && sed -i "/listen .*\[::\]/d" "$conf"; done
    nginx -t || exit 1
    for _ in $(seq 20); do sv restart nginx && exit 0; sleep 1; done; exit 1
  ' >>"$LOG" 2>&1 || fail "configuring Dokku nginx for IPv4 only"
fi

cat <<MSG
Watergun dev stack is up: Postgres on 5432, local Dokku on 3022 (ssh) and 8080 (http), databases migrated and seeded.
See .claude/cloud/README.md for how to run, test and deploy in this environment.
MSG
