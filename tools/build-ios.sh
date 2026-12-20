#!/usr/bin/env bash
# Build de um app ScummVM 2.1.0 dedicado a um jogo (iPad 4 / iOS 8.4.1, armv7)
# usando o toolchain Linux validado no Balatro (clang 23 + cctools ld64 + libtapi
# + SDK 9.3). O jogo e a identidade do app vem de um perfil em profiles/<slug>/.
#
# Uso: ./tools/build-ios.sh [perfil]
#   perfil = pasta com profile.ini, background.png e (opcional) icon.png/credits.txt
#   padrao: profiles/thedig
#
# Variaveis de ambiente (para usar toolchain fora dos caminhos padrao):
#   IOS_SDK      SDK iPhoneOS9.3.sdk
#   CCTOOLS_LD   binario ld64 do cctools-port
#   TAPI_LIBDIR  pasta com libtapi.so.17 (apple-libtapi)
#   IOS_CLANG / IOS_CLANGXX  binarios clang/clang++ (padrao /usr/bin/clang++)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$ROOT/src/scummvm-2.1.0"
BUILD="$ROOT/build"
OUT="$ROOT/out"
SDK="${IOS_SDK:-$HOME/Projetos/Balatro-iOS/native/toolchain/theos-sdks/iPhoneOS9.3.sdk}"
TARBALL="$ROOT/src/scummvm-2.1.0.tar.gz"
TARBALL_SHA="e5bd10b19d048fbaee17c58fef261528b1a910039583d3705c5ac7ef3164c1f8"
PROFILE_TOOL="$ROOT/tools/profilelib.py"

# 0) Perfil do jogo (padrao: The Dig)
PROFILE_ARG="${1:-profiles/thedig}"
if [ -f "$ROOT/$PROFILE_ARG/profile.ini" ]; then
  PROFILE_DIR="$ROOT/$PROFILE_ARG"
elif [ -f "$ROOT/profiles/$PROFILE_ARG/profile.ini" ]; then
  PROFILE_DIR="$ROOT/profiles/$PROFILE_ARG"
else
  PROFILE_DIR="$PROFILE_ARG"
fi
[ -f "$PROFILE_DIR/profile.ini" ] || { echo "erro: perfil invalido/ausente: $PROFILE_ARG (esperado <pasta>/profile.ini)" >&2; exit 1; }
PROFILE_DIR="$(cd "$PROFILE_DIR" && pwd)"
python3 "$PROFILE_TOOL" "$PROFILE_DIR" validate

profile_get() { python3 "$PROFILE_TOOL" "$PROFILE_DIR" get "$1" "${2:-}"; }
BUNDLE_NAME="$(profile_get bundle_name)"
BUNDLE_ID="$(profile_get bundle_id)"
APP_BUNDLE="$(profile_get app_bundle ScummVM.app)"
BACKGROUND="$(profile_get background background.png)"
SPLASH="$(profile_get splash "")"
if [ -z "$SPLASH" ]; then
  SPLASH="$BACKGROUND"
fi
ICON="$(profile_get icon icon.png)"
BACKGROUND_PATH="$PROFILE_DIR/$BACKGROUND"
SPLASH_PATH="$PROFILE_DIR/$SPLASH"
ICON_PATH=""
if [ -n "$ICON" ] && [ -f "$PROFILE_DIR/$ICON" ]; then
  ICON_PATH="$PROFILE_DIR/$ICON"
fi
[ -f "$SPLASH_PATH" ] || { echo "erro: imagem de splash ausente: $SPLASH_PATH" >&2; exit 1; }

echo "Perfil: $(basename "$PROFILE_DIR") -> $APP_BUNDLE (CFBundleName=$BUNDLE_NAME, id=$BUNDLE_ID)"

# 1) Fonte: extrai o tarball pristino se a árvore não existir
if [ ! -d "$SRC" ]; then
  [ -f "$TARBALL" ] || { echo "tarball ausente: $TARBALL" >&2; exit 1; }
  echo "$TARBALL_SHA  $TARBALL" | sha256sum -c -
  echo "Extraindo fonte ScummVM 2.1.0 em $ROOT/src ..."
  tar -xzf "$TARBALL" -C "$ROOT/src"
fi
[ -d "$SRC" ] || { echo "fonte ScummVM 2.1.0 ausente em $SRC" >&2; exit 1; }
[ -d "$SDK" ] || { echo "SDK 9.3 ausente: $SDK (defina IOS_SDK)" >&2; exit 1; }

for tool in python3 make tar patch; do
  command -v "$tool" >/dev/null || { echo "erro: comando ausente: $tool" >&2; exit 1; }
done
python3 -c 'import PIL' 2>/dev/null || { echo "erro: Python Pillow (PIL) ausente; instale python-pillow" >&2; exit 1; }

# Libs estaticas armv7 do ScummVM (nao versionadas): confere o conjunto usado no link.
missing_libs=""
for f in \
  include/ft2build.h include/freetype/freetype.h include/png.h include/jpeglib.h include/mad.h \
  include/FLAC/all.h include/ogg/ogg.h include/vorbis/vorbisfile.h \
  lib/libfreetype.a lib/libpng.a lib/libjpeg.a lib/libmad.a lib/libFLAC.a lib/libogg.a \
  lib/libvorbis.a lib/libvorbisfile.a; do
  [ -f "$ROOT/libs/$f" ] || missing_libs="$missing_libs $f"
done
if [ -n "$missing_libs" ]; then
  echo "erro: libs ios7 ausentes em $ROOT/libs:$missing_libs" >&2
  echo "      veja a secao 'Opcao B' do README.md" >&2
  exit 1
fi

# 2) Patches locais (aplicados uma única vez; já aplicados são ignorados)
for p in "$ROOT"/patches/*.patch; do
  [ -e "$p" ] || continue
  if (cd "$SRC" && patch -p1 --dry-run -s < "$p" >/dev/null 2>&1); then
    echo "Aplicando patch: $(basename "$p")"
    (cd "$SRC" && patch -p1 -s < "$p")
  elif (cd "$SRC" && patch -p1 --dry-run -R -s < "$p" >/dev/null 2>&1); then
    echo "Patch já aplicado (ignorado): $(basename "$p")"
  else
    echo "ERRO: patch não se aplica mais: $(basename "$p")" >&2
    exit 1
  fi
done

# 3) Assets do perfil (fundo 1024x768, perfil/creditos) + fontes TTF nos 3 temas
echo "Aplicando assets do perfil $(basename "$PROFILE_DIR") nos temas..."
for theme in scummremastered scummmodern scummclassic; do
  theme_dir="$SRC/gui/themes/$theme"
  rm -f "$theme_dir/game_profile.ini" "$theme_dir/game_credits.txt" "$theme_dir/thedig_bg.png"
  cp "$PROFILE_DIR/profile.ini" "$theme_dir/game_profile.ini"
  if [ -f "$PROFILE_DIR/credits.txt" ]; then
    cp "$PROFILE_DIR/credits.txt" "$theme_dir/game_credits.txt"
  fi
  # Nome interno do bitmap no tema (referenciado pelos .stx e pelo launcher).
  cp "$BACKGROUND_PATH" "$theme_dir/thedig_bg.png"
  cp "$ROOT/assets/FreeSansBold.ttf" "$theme_dir/FreeSansBold.ttf"
  cp "$ROOT/assets/FreeSans.ttf" "$theme_dir/FreeSans.ttf"
done
echo "Regenerando zips de tema..."
(cd "$SRC/gui/themes" && \
  python3 scummtheme.py make scummremastered >/dev/null && \
  python3 scummtheme.py make scummmodern >/dev/null && \
  python3 scummtheme.py make scummclassic >/dev/null)

mkdir -p "$BUILD" "$OUT"
cd "$BUILD"
if [ ! -f config.mk ]; then
  unset SDKROOT
  export PKG_CONFIG_PATH=
  export PKG_CONFIG_LIBDIR="$ROOT/pkgconfig"
  CXX="$ROOT/tools/clang++-ios" AR=llvm-ar RANLIB=llvm-ranlib STRIP=llvm-strip \
  CXXFLAGS="-DTHE_DIG_APP=1" \
  "$SRC/configure" \
    --host=ios7 \
    --enable-release --disable-debug \
    --enable-c++11 \
    --disable-all-engines --enable-engine=scumm,scumm_7_8 \
    --disable-bink --disable-fluidsynth --disable-mt32emu --disable-lua \
    --disable-libcurl --disable-sdlnet --disable-cloud --disable-libunity \
    --disable-theoradec --disable-faad --disable-mpeg2 --disable-a52 \
    --disable-updates --disable-tts --disable-readline --disable-nasm \
    --disable-taskbar --disable-system-dialogs --disable-osx-dock-plugin \
    --with-staticlib-prefix="$ROOT/libs" \
    --with-ogg-prefix="$ROOT/libs" \
    --with-vorbis-prefix="$ROOT/libs" \
    --with-flac-prefix="$ROOT/libs" \
    --with-mad-prefix="$ROOT/libs" \
    --with-png-prefix="$ROOT/libs" \
    --with-jpeg-prefix="$ROOT/libs"
fi

make -j"$(nproc)" iphone
rm -rf ScummVM.app
PATH="$ROOT/tools/toolbin:$PATH" make ios7bundle

# O ios7bundle do upstream não substitui $(EXECUTABLE_NAME) (o Xcode faria isso).
sed -i 's|\$(EXECUTABLE_NAME)|ScummVM|g' ScummVM.app/Info.plist

# 3.1) Launch/splash: substitui as imagens do splash do ScummVM pela arte
# do perfil (splash ou, na falta dele, o fundo 1024x768 do perfil).
echo "Aplicando imagem de launch/splash do perfil..."
python3 "$ROOT/tools/make-launch-images.py" "$SPLASH_PATH" "$BUILD/ScummVM.app"

# 4) Personalização do bundle: nome, bundle id, ícone e versão mínima
echo "Aplicando identidade do perfil ao bundle..."
python3 - "$BUILD/ScummVM.app" "$OUT/$APP_BUNDLE" "$BUNDLE_NAME" "$BUNDLE_ID" "$ICON_PATH" <<'PY'
import os
import plistlib
import shutil
import sys

src_bundle, dst_bundle, bundle_name, bundle_id, icon_path = sys.argv[1:6]

if icon_path and os.path.isfile(icon_path):
    from PIL import Image

    icon_paths = [
        # iPhone/iPad universal
        ("AppIcon29x29.png", 29, 1),
        ("AppIcon29x29@2x.png", 29, 2),
        ("AppIcon29x29@3x.png", 29, 3),
        ("AppIcon40x40.png", 40, 1),
        ("AppIcon40x40@2x.png", 40, 2),
        ("AppIcon40x40@3x.png", 40, 3),
        ("AppIcon60x60.png", 60, 1),
        ("AppIcon60x60@2x.png", 60, 2),
        ("AppIcon60x60@3x.png", 60, 3),
        # iPad specific
        ("AppIcon29x29~ipad.png", 29, 1),
        ("AppIcon29x29@2x~ipad.png", 29, 2),
        ("AppIcon40x40~ipad.png", 40, 1),
        ("AppIcon40x40@2x~ipad.png", 40, 2),
        ("AppIcon76x76~ipad.png", 76, 1),
        ("AppIcon76x76@2x~ipad.png", 76, 2),
        ("AppIcon83.5x83.5@2x~ipad.png", 83.5, 2),
    ]
    src_img = Image.open(icon_path).convert("RGBA")
    for name, base, scale in icon_paths:
        size = int(base * scale)
        img = src_img.resize((size, size), Image.LANCZOS)
        img.save(os.path.join(src_bundle, name), "PNG")
        print("  %s (%dx%d)" % (name, size, size))
else:
    print("  sem icone de perfil; mantendo icones padrao do bundle")

plist_path = os.path.join(src_bundle, "Info.plist")
with open(plist_path, "rb") as f:
    info = plistlib.load(f)
info["CFBundleName"] = bundle_name
info["CFBundleIdentifier"] = bundle_id
info["MinimumOSVersion"] = "7.1"
with open(plist_path, "wb") as f:
    plistlib.dump(info, f, fmt=plistlib.FMT_XML, sort_keys=False)
print("  CFBundleName=%s CFBundleIdentifier=%s" % (bundle_name, bundle_id))

shutil.rmtree(dst_bundle, ignore_errors=True)
os.makedirs(os.path.dirname(dst_bundle), exist_ok=True)
shutil.copytree(src_bundle, dst_bundle, symlinks=True)
print("Bundle final copiado para %s" % dst_bundle)
PY

# 5) Arquivos iniciais derivados do perfil (Preferences/entitlements)
python3 "$PROFILE_TOOL" "$PROFILE_DIR" preferences > "$OUT/Preferences"
python3 "$PROFILE_TOOL" "$PROFILE_DIR" entitlements > "$OUT/entitlements.plist"

file "$OUT/$APP_BUNDLE/ScummVM"
echo "Pronto: $OUT/$APP_BUNDLE (perfil $(basename "$PROFILE_DIR"))"
