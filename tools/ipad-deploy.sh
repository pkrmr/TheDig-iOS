#!/usr/bin/env bash
# Instala o ScummVM.app compilado + dados do The Dig no iPad 4 (iOS 8.4.1)
# via USB (iproxy/usbmuxd) e SSH. Assinatura (ldid -S) feita no iPad.
#
# Uso: ./tools/ipad-deploy.sh [app|data|all]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WHAT="${1:-all}"
IPAD_HOST="${IPAD_HOST:-localhost}"
IPAD_PORT="${IPAD_PORT:-2222}"
IPAD_USER="${IPAD_USER:-root}"
IPAD_PASS="${IPAD_PASS:-alpine}"
APP_DIR="/var/mobile/Applications/ScummVM.app"
SCVM_DIR="/var/mobile/Library/ScummVM"
GAME_DIR="$SCVM_DIR/Games/TheDig/DIG"

SSH_OPTS=(
  -o StrictHostKeyChecking=no
  -o UserKnownHostsFile=/dev/null
  -o HostKeyAlgorithms=+ssh-rsa
  -o PubkeyAcceptedAlgorithms=+ssh-rsa
  -o LogLevel=ERROR
)

[ -d "$ROOT/out/ScummVM.app" ] || { echo "erro: $ROOT/out/ScummVM.app não existe" >&2; exit 1; }
[ -f "$ROOT/gamedata/DIG/DIG.LA0" ] || { echo "erro: dados do The Dig não extraídos em $ROOT/gamedata/DIG" >&2; exit 1; }

command -v iproxy >/dev/null || { echo "erro: iproxy não instalado (libimobiledevice)" >&2; exit 1; }
command -v setsid >/dev/null || { echo "erro: setsid não encontrado" >&2; exit 1; }

if ! pgrep -f "iproxy $IPAD_PORT" >/dev/null 2>&1; then
  setsid iproxy "$IPAD_PORT" 22 >/dev/null 2>&1 &
  sleep 1
fi

ASKPASS_DIR="$(mktemp -d)"
cleanup() { rm -rf "$ASKPASS_DIR"; }
trap cleanup EXIT
printf '#!/bin/sh\nprintf "%%s\\n" %q\n' "$IPAD_PASS" > "$ASKPASS_DIR/askpass.sh"
chmod +x "$ASKPASS_DIR/askpass.sh"
export SSH_ASKPASS="$ASKPASS_DIR/askpass.sh" SSH_ASKPASS_REQUIRE=force
ssh_ipad() { setsid -w ssh "${SSH_OPTS[@]}" -p "$IPAD_PORT" "$IPAD_USER@$IPAD_HOST" "$@" </dev/null; }

echo "[ipad] conferindo conexão..."
ssh_ipad 'uname -a; echo OK' >/dev/null

if [ "$WHAT" = app ] || [ "$WHAT" = all ]; then
  echo "[ipad] enviando e instalando ScummVM.app..."
  tar -C "$ROOT/out" -czf - ScummVM.app | setsid -w ssh "${SSH_OPTS[@]}" -p "$IPAD_PORT" "$IPAD_USER@$IPAD_HOST" \
    'set -e; rm -rf /var/mobile/Applications/ScummVM.app; tar -xzf - -C /var/mobile/Applications; chown -R root:wheel /var/mobile/Applications/ScummVM.app; chmod 755 /var/mobile/Applications/ScummVM.app/ScummVM; mkdir -p /var/mobile/Library/Logs/CrashReporter'

  echo "[ipad] criando diretórios e config inicial..."
  setsid -w ssh "${SSH_OPTS[@]}" -p "$IPAD_PORT" "$IPAD_USER@$IPAD_HOST" \
    "mkdir -p '$SCVM_DIR/Games/TheDig/DIG' '$SCVM_DIR/Savegames' /var/mobile/Library/Logs/CrashReporter; chown -R mobile:mobile '$SCVM_DIR'" </dev/null

  echo "[ipad] assinando on-device (ldid -S)..."
  cat "$ROOT/out/entitlements.plist" | setsid -w ssh "${SSH_OPTS[@]}" -p "$IPAD_PORT" "$IPAD_USER@$IPAD_HOST" \
    "cat > /var/tmp/TheDig-entitlements.plist && ldid -S/var/tmp/TheDig-entitlements.plist '$APP_DIR/ScummVM' && ln -sfn /var/mobile/Applications/ScummVM.app /Applications/ScummVM.app && echo assinado"

  echo "[ipad] config Preferences inicial (se ainda não existir)..."
  cat "$ROOT/out/Preferences" | setsid -w ssh "${SSH_OPTS[@]}" -p "$IPAD_PORT" "$IPAD_USER@$IPAD_HOST" \
    "if [ ! -f '$SCVM_DIR/Preferences' ]; then cat > '$SCVM_DIR/Preferences'; chown mobile:mobile '$SCVM_DIR/Preferences'; echo criado; else echo 'Preferences existente preservado'; fi"
fi

if [ "$WHAT" = data ] || [ "$WHAT" = all ]; then
  echo "[ipad] enviando dados do The Dig (631 MB)..."
  tar -C "$ROOT/gamedata" -cf - DIG | setsid -w ssh "${SSH_OPTS[@]}" -p "$IPAD_PORT" "$IPAD_USER@$IPAD_HOST" \
    "set -e; mkdir -p /var/mobile/Library/ScummVM/Games/TheDig; tar -xf - -C /var/mobile/Library/ScummVM/Games/TheDig; chown -R mobile:mobile /var/mobile/Library/ScummVM; echo dados_ok"
fi

echo "[ipad] atualizando ícone (uicache)..."
ssh_ipad 'uicache 2>&1 || uicache >/dev/null 2>&1 || true; ls -l /Applications/ScummVM.app /var/mobile/Applications/ScummVM.app/ScummVM' || true
echo "[ipad] pronto. Abra o ScummVM pelo ícone na tela inicial do iPad."
