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

# 3) Zips de tema (layouts do launcher The Dig)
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
python3 - "$ROOT/out/ScummVM.app" <<'PY'
import plistlib, shutil, sys
src = "ScummVM.app"
dst = sys.argv[1]
d = plistlib.load(open(src + "/Info.plist", "rb"))
d["MinimumOSVersion"] = "7.1"
# preserva o resto; regrava o plist no bundle de build também
for p in (src + "/Info.plist", dst + "/Info.plist"):
    pass
with open(src + "/Info.plist", "wb") as f:
    plistlib.dump(d, f, fmt=plistlib.FMT_XML, sort_keys=False)
shutil.rmtree(dst, ignore_errors=True)
shutil.copytree(src, dst, symlinks=True)
PY
file "$OUT/ScummVM.app/ScummVM"
echo "Pronto: $OUT/ScummVM.app"
