#!/usr/bin/env bash
# Restaura a versão baseline v0.1.0 do app (a que rodava o The Dig no iPad 4).
# Uso: ./tools/restore-baseline.sh [--deploy]
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TAR="$ROOT/baseline/ScummVM-app-v0.1.0-baseline.tar.gz"
[ -f "$TAR" ] || { echo "erro: baseline não encontrado em $TAR" >&2; exit 1; }
rm -rf "$ROOT/out/ScummVM.app"
tar -C "$ROOT/out" -xzf "$TAR"
echo "Baseline restaurada em $ROOT/out/ScummVM.app (sha256 do binário: $(sha256sum "$ROOT/out/ScummVM.app/ScummVM" | cut -d' ' -f1))"
if [ "${1:-}" = "--deploy" ]; then
  exec "$ROOT/tools/ipad-deploy.sh" app
fi
