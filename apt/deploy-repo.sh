#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# Generic deployment helper for a signed CorBian APT repository.
# Site-specific connection details are supplied only through environment
# variables; nothing host-specific is stored in this repository.
#
# Required:
#   CORBIAN_DEPLOY_HOST        SSH destination (user@host or configured alias)
#   CORBIAN_DEPLOY_REMOTE_DIR  target directory on the web host, absolute path
# Optional:
#   CORBIAN_DEPLOY_SSH_CONFIG  SSH configuration file
#   CORBIAN_DEPLOY_OWNER       owner[:group] for deployed files (if permitted)
#   CORBIAN_REPO_DIR           local repository source (default apt/repo)
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="${CORBIAN_REPO_DIR:-$ROOT/apt/repo}"
HOST="${CORBIAN_DEPLOY_HOST:?set CORBIAN_DEPLOY_HOST}"
DST="${CORBIAN_DEPLOY_REMOTE_DIR:?set CORBIAN_DEPLOY_REMOTE_DIR}"
OWNER="${CORBIAN_DEPLOY_OWNER:-}"
die() { printf 'deploy-repo: ERROR: %s\n' "$*" >&2; exit 1; }
log() { printf '== %s\n' "$*" >&2; }

case "$HOST" in *[!A-Za-z0-9._@-]*) die "invalid CORBIAN_DEPLOY_HOST" ;; esac
case "$DST" in /*) ;; *) die "CORBIAN_DEPLOY_REMOTE_DIR must be absolute" ;; esac
case "$DST" in */..*|*'/../'*) die "invalid CORBIAN_DEPLOY_REMOTE_DIR" ;; esac
case "$DST" in *[!A-Za-z0-9._/-]*) die "invalid CORBIAN_DEPLOY_REMOTE_DIR" ;; esac
[ -f "$SRC/dists/trixie/InRelease" ] || die "missing $SRC/dists/trixie/InRelease"
[ -f "$SRC/dists/trixie/Release" ] || die "missing $SRC/dists/trixie/Release"
bad="$(find "$SRC" \( -type l -o -name '.*' \) -print -quit)"
[ -z "$bad" ] || die "local repository contains symlink or dot-file: $bad"
SSH_OPTS=(-o BatchMode=yes)
[ -n "${CORBIAN_DEPLOY_SSH_CONFIG:-}" ] && SSH_OPTS+=(-F "$CORBIAN_DEPLOY_SSH_CONFIG")
REMOTE="set -eu; umask 022; dst='$DST'; parent=\$(dirname \"\$dst\"); mkdir -p \"\$parent\"; stage=\$(mktemp -d \"\$parent/.apt-stage.XXXXXX\"); prev=\"\$dst.prev.\$(date -u +%Y%m%dT%H%M%SZ).\$\$\"; cleanup() { rm -rf -- \"\$stage\"; }; trap cleanup EXIT; tar -xf - -C \"\$stage\"; bad=\$(find \"\$stage\" -mindepth 1 \\( -type l -o -name '.*' \\) -print -quit); [ -z \"\$bad\" ] || { echo 'remote repository contains symlink or dot-file' >&2; exit 1; }; find \"\$stage\" -type d -exec chmod 0755 {} +; find \"\$stage\" -type f -exec chmod 0644 {} +;"
if [ -n "$OWNER" ]; then
  case "$OWNER" in *[!A-Za-z0-9._:-]*) die "invalid CORBIAN_DEPLOY_OWNER" ;; esac
  REMOTE="$REMOTE chown -R '$OWNER' \"\$stage\";"
fi
REMOTE="$REMOTE if [ -e \"\$dst\" ]; then mv \"\$dst\" \"\$prev\"; fi; if mv \"\$stage\" \"\$dst\"; then rm -rf -- \"\$prev\"; else [ -e \"\$prev\" ] && [ ! -e \"\$dst\" ] && mv \"\$prev\" \"\$dst\"; exit 1; fi; trap - EXIT; echo DEPLOY_OK"
log "deploying $SRC to remote target"
tar -C "$SRC" -cf - . | ssh "${SSH_OPTS[@]}" "$HOST" "$REMOTE" >/dev/null
log "deployment complete"
