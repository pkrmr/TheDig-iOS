#!/usr/bin/env bash
# Instala no iPad 4 (iOS 8.4.1) o app de um perfil + dados do jogo via USB
# (iproxy/usbmuxd) e SSH. A assinatura (ldid -S) e feita no proprio iPad.
#
# Uso: ./tools/ipad-deploy.sh [app|data|all] [perfil]
#   perfil padrao: profiles/thedig
#   atalho: ./tools/ipad-deploy.sh profiles/<slug>  (equivale a "all" com o perfil)
#
# Variaveis de ambiente:
#   IPAD_HOST         localhost (USB via iproxy) ou IP/hostname do iPad (Wi-Fi/SSH direto)
#   IPAD_PORT         2222 para localhost/USB; 22 para host remoto
#   IPAD_USER         root
#   IPAD_PASS         alpine
#   IPAD_USE_IPROXY   1 forca USB (iproxy); 0 forca SSH direto; vazio = automatico
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROFILE_TOOL="$ROOT/tools/profilelib.py"

WHAT="all"
PROFILE_ARG="profiles/thedig"
case "${1:-}" in
  app|data|all)
    WHAT="$1"
    PROFILE_ARG="${2:-profiles/thedig}"
    ;;
  "")
    ;;
  *)
    PROFILE_ARG="$1"
    ;;
esac

if [ -f "$ROOT/$PROFILE_ARG/profile.ini" ]; then
  PROFILE_DIR="$ROOT/$PROFILE_ARG"
elif [ -f "$ROOT/profiles/$PROFILE_ARG/profile.ini" ]; then
  PROFILE_DIR="$ROOT/profiles/$PROFILE_ARG"
else
  PROFILE_DIR="$PROFILE_ARG"
fi
[ -f "$PROFILE_DIR/profile.ini" ] || { echo "erro: perfil invalido/ausente: $PROFILE_ARG" >&2; exit 1; }
PROFILE_DIR="$(cd "$PROFILE_DIR" && pwd)"
python3 "$PROFILE_TOOL" "$PROFILE_DIR" validate

profile_get() { python3 "$PROFILE_TOOL" "$PROFILE_DIR" get "$1" "${2:-}"; }
BUNDLE_NAME="$(profile_get bundle_name)"
APP_BUNDLE="$(profile_get app_bundle ScummVM.app)"
GAME_PATH="$(profile_get game_path)"
LOCAL_GAME_DATA="$(profile_get local_game_data)"
EXECUTABLE="ScummVM"

if [ "${LOCAL_GAME_DATA#/}" != "$LOCAL_GAME_DATA" ]; then
  LOCAL_DATA="$LOCAL_GAME_DATA"
else
  LOCAL_DATA="$ROOT/$LOCAL_GAME_DATA"
fi

IPAD_HOST="${IPAD_HOST:-localhost}"
if [ "$IPAD_HOST" = localhost ] || [ "$IPAD_HOST" = 127.0.0.1 ]; then
  IPAD_PORT="${IPAD_PORT:-2222}"
  IPAD_USE_IPROXY="${IPAD_USE_IPROXY:-1}"
else
  IPAD_PORT="${IPAD_PORT:-22}"
  IPAD_USE_IPROXY="${IPAD_USE_IPROXY:-0}"
fi
IPAD_USER="${IPAD_USER:-root}"
IPAD_PASS="${IPAD_PASS:-alpine}"
SCVM_DIR="/var/mobile/Library/ScummVM"
APP_DIR="/var/mobile/Applications/$APP_BUNDLE"
APP_LINK="/Applications/$APP_BUNDLE"
GAME_PARENT="$(dirname "$GAME_PATH")"

SSH_OPTS=(
  -o StrictHostKeyChecking=no
  -o UserKnownHostsFile=/dev/null
  -o HostKeyAlgorithms=+ssh-rsa
  -o PubkeyAcceptedAlgorithms=+ssh-rsa
  -o LogLevel=ERROR
)

if [ "$WHAT" = app ] || [ "$WHAT" = all ]; then
  [ -d "$ROOT/out/$APP_BUNDLE" ] || { echo "erro: $ROOT/out/$APP_BUNDLE não existe (rode tools/build-ios.sh)" >&2; exit 1; }
fi
if [ "$WHAT" = data ] || [ "$WHAT" = all ]; then
  [ -d "$LOCAL_DATA" ] || { echo "erro: dados locais do jogo ausentes em $LOCAL_DATA (ajuste local_game_data no perfil)" >&2; exit 1; }
fi

for tool in ssh tar python3 setsid mktemp; do
  command -v "$tool" >/dev/null || { echo "erro: comando ausente: $tool" >&2; exit 1; }
done

if [ "$IPAD_USE_IPROXY" = 1 ]; then
  command -v iproxy >/dev/null || { echo "erro: iproxy não instalado (libimobiledevice)" >&2; exit 1; }
  if ! pgrep -f "iproxy $IPAD_PORT" >/dev/null 2>&1; then
    setsid iproxy "$IPAD_PORT" 22 >/dev/null 2>&1 &
    sleep 1
  fi
fi

ASKPASS_DIR="$(mktemp -d)"
cleanup() { rm -rf "$ASKPASS_DIR"; }
trap cleanup EXIT
printf '#!/bin/sh\nprintf "%%s\\n" %q\n' "$IPAD_PASS" > "$ASKPASS_DIR/askpass.sh"
chmod +x "$ASKPASS_DIR/askpass.sh"
export SSH_ASKPASS="$ASKPASS_DIR/askpass.sh" SSH_ASKPASS_REQUIRE=force
ssh_raw() { setsid -w ssh "${SSH_OPTS[@]}" -p "$IPAD_PORT" "$IPAD_USER@$IPAD_HOST" "$@"; }
ssh_ipad() { ssh_raw "$@" </dev/null; }

echo "[ipad] perfil $(basename "$PROFILE_DIR"): $APP_BUNDLE -> /var/mobile/Applications/$APP_BUNDLE"
echo "[ipad] dados: $LOCAL_DATA -> $GAME_PATH"
if [ "$IPAD_USE_IPROXY" = 1 ]; then
  echo "[ipad] conexão: USB ($IPAD_USER@$IPAD_HOST:$IPAD_PORT via iproxy)"
else
  echo "[ipad] conexão: SSH direto ($IPAD_USER@$IPAD_HOST:$IPAD_PORT)"
fi
echo "[ipad] conferindo conexão..."
ssh_ipad 'uname -a; echo OK' >/dev/null

if [ "$WHAT" = app ] || [ "$WHAT" = all ]; then
  echo "[ipad] enviando e instalando $APP_BUNDLE..."
  tar -C "$ROOT/out" -czf - "$APP_BUNDLE" | ssh_raw \
    "set -e; rm -rf '$APP_DIR'; tar -xzf - -C /var/mobile/Applications; chown -R root:wheel '$APP_DIR'; chmod 755 '$APP_DIR/$EXECUTABLE'; mkdir -p /var/mobile/Library/Logs/CrashReporter '$SCVM_DIR/Savegames' '$GAME_PARENT'"

  echo "[ipad] assinando on-device (ldid -S)..."
  python3 "$PROFILE_TOOL" "$PROFILE_DIR" entitlements > "$ASKPASS_DIR/entitlements.plist"
  cat "$ASKPASS_DIR/entitlements.plist" | ssh_raw \
    "set -e; cat > /var/tmp/${APP_BUNDLE}-entitlements.plist && ldid -S/var/tmp/${APP_BUNDLE}-entitlements.plist '$APP_DIR/$EXECUTABLE' && ln -sfn '$APP_DIR' '$APP_LINK' && echo assinado"

  echo "[ipad] config Preferences inicial (se ainda não existir)..."
  python3 "$PROFILE_TOOL" "$PROFILE_DIR" preferences > "$ASKPASS_DIR/Preferences"
  cat "$ASKPASS_DIR/Preferences" | ssh_raw \
    "if [ ! -f '$SCVM_DIR/Preferences' ]; then cat > '$SCVM_DIR/Preferences'; chown mobile:mobile '$SCVM_DIR/Preferences'; echo criado; else cat > /dev/null; echo 'Preferences existente preservado'; fi"
fi

if [ "$WHAT" = data ] || [ "$WHAT" = all ]; then
  echo "[ipad] enviando dados do jogo ($LOCAL_DATA) para $GAME_PATH..."
  tar -C "$LOCAL_DATA" -cf - . | ssh_raw \
    "set -e; mkdir -p '$GAME_PATH'; tar -xf - -C '$GAME_PATH'; chown -R mobile:mobile '$SCVM_DIR'; echo dados_ok"
fi

echo "[ipad] atualizando ícone (uicache)..."
ssh_ipad "uicache 2>&1 || uicache >/dev/null 2>&1 || true; ls -l '$APP_LINK' '$APP_DIR/$EXECUTABLE'" || true
echo "[ipad] pronto. Abra \"$BUNDLE_NAME\" pelo ícone na tela inicial do iPad."
