# The Dig no iPad 4 (iOS 8.4.1, armv7s) — ScummVM 2.1.0 nativo

Porte do **The Dig** (versão DOS em pt-BR da ISO `the_dig.iso`) para rodar nativamente
no iPad 4 jailbreakado, sem emulação de PC e sem Mac/Xcode. O jogo roda pelo
**ScummVM 2.1.0** compilado localmente em Linux para `armv7`, usando o backend nativo
`ios7` (UIKit + OpenGL ES 2 + AudioToolbox/CoreAudio, **sem SDL**), com apenas o
engine **SCUMM** e o subengine **v7/v8** habilitados.

## Estado

- [x] ScummVM 2.1.0 baixado e extraído em `src/scummvm-2.1.0/`.
- [x] Libs pré-compiladas do `scummvm-ios7-libs-v2.zip` extraídas em `libs/` (`include/`, `lib/`).
- [x] Wrappers iOS em `tools/` (`clang++-ios`, `clang-ios`, `toolbin/ld`, `toolbin/ldid` no-op).
- [x] `configure` + `make -j16 iphone` concluídos sem erros → binário **Mach-O armv7**,
      PIE, `LC_VERSION_MIN_IPHONEOS 7.1`, SDK 9.3, 3,8 MB (stripped).
- [x] `out/ScummVM.app/` empacotado (8,1 MB): `Info.plist` corrigido,
      `CFBundleIdentifier=org.scummvm.scummvm`, `CFBundleExecutable=ScummVM`,
      `MinimumOSVersion=7.1`, ícones, launch images, temas, `fonts.dat`, `translations.dat`.
- [x] Dados do The Dig extraídos da ISO em `gamedata/DIG/` (631 MB, 76 arquivos em `DIG/` + 60 em `DIG/VIDEO/`).
      `DIG/DIG.LA0` MD5 `d8323015ecb8b10bf53474f6e6b0ae33` (bate com `scumm-md5.h`);
      `DIG/LANGUAGE.BND` (228.772 bytes) detectado como **Português (Brasil) / PT_BRA**.
- [x] `out/Preferences` inicial com o target `[thedig]` pronto (aponta para
      `/var/mobile/Library/ScummVM/Games/TheDig/DIG`).
- [x] `out/entitlements.plist` e `tools/ipad-deploy.sh` prontos.
- [x] **Instalação e teste no iPad — SUCESSO:** `ScummVM.app` instalado em
      `/var/mobile/Applications/ScummVM.app` (symlink em `/Applications/ScummVM.app`),
      assinado on-device (`ldid -S`, entitlement `org.scummvm.scummvm`), com os dados
      em `/var/mobile/Library/ScummVM/Games/TheDig/DIG/` e `Preferences` apontando
      para eles. O jogo **The Dig (PT-BR)** abre e roda.
      Detalhes: o `ldid` exige a sintaxe sem espaço (`ldid -Sarquivo.plist binário`).

### v0.2.0 — launcher próprio + gráficos melhorados

- [x] **Launcher dedicado do The Dig** (`gui/thedig-launcher.cpp`), no lugar do
      launcher genérico do ScummVM: **Iniciar Jogo**, **Carregar / Gerenciar Saves...**,
      **Legendas** (ON/OFF), **Opções gráficas** (Gráficos originais / Gráficos melhorados)
      e **Sair**. Layout `TheDigLauncher` adicionado aos três temas (`scummremastered`,
      `scummmodern`, `scummclassic`, high+low res) e zips de tema regenerados.
- [x] **Novo modo gráfico `sharp_bilinear`** no backend `ios7`: shader GLES2 que
      comprime o filtro bilinear para a grade de texels de origem (imagens nítidas
      em escala ~6,4x sem serrilhado forte), sem scaler de CPU.
- [x] `kFeatureAspectRatioCorrection` habilitado no backend `ios7` (4:3 real para
      320x200 → tela cheia em 2048x1536 no iPad 4).
- [x] `tools/build-ios.sh` agora extrai o tarball pristino (com verificação sha256),
      aplica `patches/*.patch` uma única vez e regenera os zips de tema.
- [x] Patch incremental `patches/0002-thedig-launcher-graphics.patch` (todas as
      alterações da fonte vs. tarball pristine + 0001).

## Launcher do The Dig e opções gráficas (v0.2.0)

O app é dedicado ao The Dig: ao abrir, mostra o launcher próprio
(`GUI::TheDigLauncherDialog`, layout `TheDigLauncher` do tema) em vez da lista
genérica de jogos do ScummVM.

- **Iniciar Jogo** — garante o target `[thedig]` no `Preferences`
  (`gameid=dig`, `path=/var/mobile/Library/ScummVM/Games/TheDig/DIG`,
  `guioptions=sndNoMIDI lang_Portuguese (Brazil)`), aplica as opções e inicia.
  Se `DIG.EXE`/`LANGUAGE.BND` não forem encontrados, o botão fica desabilitado
  e um aviso aparece.
- **Carregar / Gerenciar Saves...** — grade de saves do The Dig
  (`/var/mobile/Library/ScummVM/Savegames`), com carregamento e exclusão.
- **Legendas** — grava `subtitles`/`speech_mute` no domínio `[thedig]`.
  (`speech_mute` fica sempre `false`: a engine força legendas quando há "somente voz".)
- **Opções gráficas** (gravadas no domínio global `[scummvm]`):
  - **Gráficos originais** — `gfx_mode=none`, `filtering=false`, `aspect_ratio=false`
    (pixels 1:1, como no CD-ROM, com barras).
  - **Gráficos melhorados** — `gfx_mode=sharp_bilinear`, `filtering=true`,
    `aspect_ratio=true` (4:3 ocupando a tela do iPad + shader sharp-bilinear na GPU).
  Ao trocar, chaves conflitantes (`gfx_mode`, `filtering`, `aspect_ratio`,
  `stretch_mode`, `fullscreen`) são removidas do domínio `[thedig]` para que os
  valores globais tenham efeito.
- **Sair** — encerra o app.

Gestos do backend `ios7` continuam valendo no jogo (dois dedos para baixo = menu,
dois dedos para cima = arrastar, etc.). O menu global tem "Return to Launcher",
que volta para este launcher reaplicando as opções gráficas.

Detalhes técnicos do shader (`backends/platform/ios7/ios7_video.mm`): o fragment
shader ganha os uniforms `Enhanced` (0/1), `TextureSize` (dimensões POT reais da
textura de tela) e `SharpScale` (razão entre o retângulo desenhado e a resolução
do jogo, ex. 2048/320=6,4 e 1536/200=7,68). Com `Enhanced=1`, a coordenada é
"encolhida" para a grade de texels (`f = clamp((fract(p)-0.5)*SharpScale+0.5, 0, 1)`),
comprimindo o blend bilinear para ~1 pixel de saída. Overlay (GUI) e cursor do
mouse sempre usam `Enhanced=0`.

## Dependências

Do zip `scummvm-ios7-libs-v2.zip` (estáticas armv7/armv7s em `libs/lib`, headers em `libs/include`):
`libfreetype.a`, `libpng.a`, `libjpeg.a`, `libmad.a`, `libFLAC.a`, `libogg.a`,
`libvorbis.a`, `libvorbisfile.a`.

Do SDK `iPhoneOS9.3.sdk` (`.tbd`, via cctools `ld64` + `libtapi`):
`libSystem.B`, `libobjc`, `libz`, `libiconv`, `libbz2`; frameworks UIKit, CoreGraphics,
OpenGLES, QuartzCore, CoreFoundation, Foundation, AudioToolbox, CoreAudio, SystemConfiguration.

Não usados/desabilitados: SDL2, SDL2_net, libcurl, FluidSynth/libintl, MT-32, Lua, Bink,
Theora/FAAD/MPEG2/A52, updates, TTS, readline, taskbar, system dialogs.
`libSDL2.a`, `libSDL2_net.a`, `libcurl.a`, `libfluidsynth.a`, `libglib-2.0.a`, `libffi.a` do zip
não entram no link.

## Build (reproduzir)

```bash
./tools/build-ios.sh
```

O script é reprodutível a partir do zero:

1. Se `src/scummvm-2.1.0/` não existir, extrai `src/scummvm-2.1.0.tar.gz`
   (sha256 `e5bd10b19d048fbaee17c58fef261528b1a910039583d3705c5ac7ef3164c1f8` —
   fonte oficial, não versionada no git).
2. Aplica os patches de `patches/` uma única vez (já aplicados são ignorados;
   conflitar = erro): `0001-ports-bz2.patch` (libbz2 do SDK) e
   `0002-thedig-launcher-graphics.patch` (launcher + gráficos + layouts).
3. Regenera os zips de tema (`gui/themes/scummtheme.py make ...`) com os layouts
   do launcher The Dig.
4. `configure` (somente na primeira vez; estado em `build/`) + `make iphone` +
   `make ios7bundle` → `out/ScummVM.app`.

Detalhes do toolchain:
- `tools/clang++-ios` / `tools/clang-ios`: `/usr/bin/clang++` com
  `-target armv7-apple-ios7.1 -miphoneos-version-min=7.1 -arch armv7 -isysroot $SDK
  -F$SDK/System/Library/Frameworks -stdlib=libstdc++ -I$SDK/usr/include/c++/4.2.1
  -B$TOOLBIN -Wl,-undefined,dynamic_lookup`. O `dynamic_lookup` é necessário porque
  alguns `.tbd` do SDK 9.3 não exportam símbolos de libc como `_memcpy`/`_memchr`;
  em runtime o dyld resolve via `libSystem.B`.
- `tools/toolbin/ld`: wrapper do ld64 cctools com `LD_LIBRARY_PATH` para `libtapi.so.17`.
- `pkgconfig/freetype2.pc`: aponta para `libs/` (evita o pkg-config achar FreeType do host).
- Patch em `src/scummvm-2.1.0/ports.mk`: `libbz2.a` (ausente no zip) trocado por `-lbz2` do SDK.
- `LDID` no host é um shim no-op; a assinatura é feita no iPad com `ldid -S`.

## Instalação no iPad

```bash
./tools/ipad-deploy.sh        # app + dados + config + ldid + uicache
# ou: ./tools/ipad-deploy.sh app | ./tools/ipad-deploy.sh data
```

O script:
1. Sobe `iproxy 2222 22` (usbmuxd precisa reconhecer o iPad; `idevice_id -l` deve listar).
2. Envia `out/ScummVM.app` para `/var/mobile/Applications/ScummVM.app`
   (partição de dados; `/Applications` é symlink para lá).
3. Assina on-device: `ldid -S /var/tmp/TheDig-entitlements.plist .../ScummVM`
   (entitlement `application-identifier=org.scummvm.scummvm`, `get-task-allow=false`).
4. Cria `/var/mobile/Library/ScummVM/{Games,Savegames}` e, se não houver `Preferences`,
   instala o `out/Preferences` inicial.
5. Envia `gamedata/DIG/` para `/var/mobile/Library/ScummVM/Games/TheDig/DIG/` (sshd + tar).
6. Roda `uicache`.

Depois é só tocar no ícone **ScummVM** no iPad: abre o launcher dedicado do
**The Dig** (v0.2.0) com **Iniciar Jogo**, **Carregar / Gerenciar Saves...**,
**Legendas** e **Opções gráficas**. O target `thedig` e os dados são criados/validados
pelo próprio launcher; os arquivos do jogo devem estar em
`/var/mobile/Library/ScummVM/Games/TheDig/DIG/` (o `Preferences` inicial já aponta para lá).

Caminhos no iPad (build não-sandboxed, `IPHONE_SANDBOXED` não definido):
- App: `/var/mobile/Applications/ScummVM.app`, symlink `/Applications/ScummVM.app`
- Config: `/var/mobile/Library/ScummVM/Preferences`
- Saves: `/var/mobile/Library/ScummVM/Savegames`
- Log: `/var/mobile/.scummvm.log`
- Crash logs: `/var/mobile/Library/Logs/CrashReporter/ScummVM_*.ips`

Se algo falhar, checar `/var/mobile/.scummvm.log` e o CrashReporter via SSH.
