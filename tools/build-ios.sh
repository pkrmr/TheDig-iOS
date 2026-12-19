#!/usr/bin/env bash
# Build do ScummVM 2.1.0 (engine SCUMM v7/v8) para The Dig no iPad 4 (armv7, iOS 8.4.1)
# usando o toolchain Linux validado no Balatro (clang 23 + cctools ld64 + libtapi + SDK 9.3).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$ROOT/src/scummvm-2.1.0"
BUILD="$ROOT/build"
OUT="$ROOT/out"
SDK="$HOME/Projetos/Balatro-iOS/native/toolchain/theos-sdks/iPhoneOS9.3.sdk"
TARBALL="$ROOT/src/scummvm-2.1.0.tar.gz"
TARBALL_SHA="e5bd10b19d048fbaee17c58fef261528b1a910039583d3705c5ac7ef3164c1f8"
STEAM_ICON_URL="https://images.steamusercontent.com/ugc/2024967094994744912/F7A0350A15D23BFD8E25E81C04BBDDABDBCAD2B4/"

# 1) Fonte: extrai o tarball pristino se a árvore não existir
if [ ! -d "$SRC" ]; then
  [ -f "$TARBALL" ] || { echo "tarball ausente: $TARBALL" >&2; exit 1; }
  echo "$TARBALL_SHA  $TARBALL" | sha256sum -c -
  echo "Extraindo fonte ScummVM 2.1.0 em $ROOT/src ..."
  tar -xzf "$TARBALL" -C "$ROOT/src"
fi
[ -d "$SRC" ] || { echo "fonte ScummVM 2.1.0 ausente em $SRC" >&2; exit 1; }
[ -d "$ROOT/libs/include" ] && [ -d "$ROOT/libs/lib" ] || { echo "libs ios7 ausentes em $ROOT/libs" >&2; exit 1; }
[ -d "$SDK" ] || { echo "SDK 9.3 ausente: $SDK" >&2; exit 1; }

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

# 3) Assets do launcher The Dig (fundo 1024x768 + fontes TTF) e zips de tema
echo "Copiando assets do launcher The Dig..."
for theme in scummremastered scummmodern scummclassic; do
  cp "$ROOT/assets/thedig_bg.png" "$SRC/gui/themes/$theme/thedig_bg.png"
  cp "$ROOT/assets/FreeSansBold.ttf" "$SRC/gui/themes/$theme/FreeSansBold.ttf"
  cp "$ROOT/assets/FreeSans.ttf" "$SRC/gui/themes/$theme/FreeSans.ttf"
done
echo "Regenerando zips de tema..."
(cd "$SRC/gui/themes" && \
  python3 scummtheme.py make scummremastered >/dev/null && \
  python3 scummtheme.py make scummmodern >/dev/null && \
  python3 scummtheme.py make scummclassic >/dev/null)

mkdir -p "$BUILD"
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

# 4) Personalização do bundle: ícone Steam + CFBundleName = "The Dig"
echo "Aplicando ícone personalizado e CFBundleName..."
python3 - "$OUT/ScummVM.app" "$STEAM_ICON_URL" <<'PY'
import plistlib, shutil, sys, os, urllib.request
from PIL import Image

src_bundle = "ScummVM.app"
dst_bundle = sys.argv[1]
steam_url = sys.argv[2]

# 4a) Baixa o ícone Steam se não existir localmente
icon_cache = "/tmp/steam-icon-the-dig.png"
if not os.path.exists(icon_cache):
    print(f"Baixando ícone Steam de {steam_url} ...")
    urllib.request.urlretrieve(steam_url, icon_cache)

# 4b) Gera todos os tamanhos de ícone necessários
src_img = Image.open(icon_cache).convert("RGBA")

icons = [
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

for name, base, scale in icons:
    size = int(base * scale)
    img = src_img.resize((size, size), Image.LANCZOS)
    path = os.path.join(src_bundle, name)
    img.save(path, "PNG")
    print(f"  {name} ({size}x{size})")

# 4c) Atualiza CFBundleName no Info.plist
for plist_path in (src_bundle + "/Info.plist", dst_bundle + "/Info.plist"):
    if os.path.exists(plist_path):
        d = plistlib.load(open(plist_path, "rb"))
        d["CFBundleName"] = "The Dig"
        d["MinimumOSVersion"] = "7.1"
        with open(plist_path, "wb") as f:
            plistlib.dump(d, f, fmt=plistlib.FMT_XML, sort_keys=False)
        print(f"  CFBundleName atualizado em {plist_path}")

# 4d) Copia bundle final para out/
shutil.rmtree(dst_bundle, ignore_errors=True)
shutil.copytree(src_bundle, dst_bundle, symlinks=True)
print(f"Bundle final copiado para {dst_bundle}")
PY

file "$OUT/ScummVM.app/ScummVM"
echo "Pronto: $OUT/ScummVM.app"