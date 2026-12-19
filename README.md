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

### v0.3.0 — launcher completo (desenho próprio) + menu do jogo

- [x] **Launcher dedicado do The Dig** (`gui/thedig-launcher.{h,cpp}`), no lugar do
      launcher genérico do ScummVM, desenhado por conta própria em surface 1024x768
      (4:3) com `thedig_bg.png` + painel escuro, bordas douradas e fontes TTF
      (`FreeSansBold.ttf`/`FreeSans.ttf` via FreeType). Sem widgets/layouts XML.
- [x] Menu principal com exatamente 6 opções: **NOVO JOGO**, **CONTINUAR**,
      **CARREGAR JOGO**, **OPÇÕES**, **CRÉDITOS** e **SAIR** (confirmação em dois toques).
- [x] **CONTINUAR** carrega o save válido mais recente (ordena por data/hora do
      cabeçalho, não presume slot 0). **CARREGAR JOGO** lista os saves válidos do
      domínio `thedig` (slot, descrição, data/hora, rolagem e Voltar).
- [x] **OPÇÕES** em tela própria: Áudio (música/efeitos/voz 0–10), Legendas,
      Gráficos (modo gráfico com todos os modos reais de
      `g_system->getSupportedGraphicsModes()`, incluindo `sharp_bilinear`, filtro de
      textura e correção 4:3), Controles e Idioma; Restaurar padrões / Aplicar / Cancelar.
      Padrões: volumes 192 (8/10), legendas ligadas, `speech_mute=false`,
      `gfx_mode=sharp_bilinear`, `filtering=true`, `aspect_ratio=true`.
- [x] **CRÉDITOS** em tela própria (The Dig, LucasArts, ScummVM e o launcher do projeto).
- [x] Toque (ativa só ao pressionar e soltar no mesmo item/subzona) + teclado
      (setas, Enter/Espaço, Escape), destaque do item focado e feedback de pressionado.
- [x] O domínio `[thedig]` grava `return_to_menu=true`; ao terminar o jogo o app
      volta ao launcher. Só **SAIR** encerra o aplicativo.
- [x] Chaves gráficas conflitantes em `[thedig]` (sobras de instalações antigas,
      ex.: `gfx_mode=2xsai`) são removidas; os gráficos vivem no domínio global
      `[scummvm]`, garantindo que o jogo use o modo escolhido no launcher.
- [x] **Modo gráfico `sharp_bilinear`** no backend `ios7`: shader GLES2 que comprime
      o filtro bilinear para a grade de texels de origem, sem scaler de CPU. Todos os
      scalers de `s_supportedGraphicsModes[]` continuam disponíveis (none, 2xsai,
      super2xsai, supereagle, advmame2x/3x, hq2x/3x, tv2x, dotmatrix, sharp_bilinear).
- [x] `tools/build-ios.sh` extrai o tarball pristino (sha256), aplica
      `patches/*.patch`, copia `assets/` (fundo 1024x768 + fontes) para os três temas,
      regenera os zips de tema e empacota o bundle com `CFBundleName=The Dig` e ícone.
- [x] `patches/0002-thedig-launcher-graphics.patch` regenerado a partir da fonte
      atual (tarball pristine + 0001) e reativado no build.

## Launcher do The Dig (v0.3.0)

O app é dedicado ao The Dig: ao abrir, mostra o launcher próprio
(`GUI::TheDigLauncherDialog`) em vez da lista genérica de jogos do ScummVM.
O desenho é feito num `Graphics::Surface` do tamanho do overlay (1024x768 no iPad 4),
com hit-testing manual para toque/mouse e navegação por teclado.

- **NOVO JOGO** — garante o target `[thedig]` no `Preferences`
  (`gameid=dig`, `path=/var/mobile/Library/ScummVM/Games/TheDig/DIG`,
  `guioptions=sndNoMIDI lang_Portuguese (Brazil)`, `return_to_menu=true`),
  limpa `save_slot` e inicia o jogo do começo.
- **CONTINUAR** — carrega o save válido mais recente via
  `MetaEngine::listSaves("thedig")` + `querySaveMetaInfos` (data e hora).
- **CARREGAR JOGO** — lista própria de saves do domínio `thedig`
  (`/var/mobile/Library/ScummVM/Savegames/thedig.s##`), com rolagem.
- **OPÇÕES** — valores de áudio/legendas gravados em `[thedig]` e opções gráficas
  em `[scummvm]`, aplicados com `beginGFXTransaction`/`setGraphicsMode`/
  `setFeatureState`/`endGFXTransaction`; **CANCELAR** descarta, **APLICAR** grava.
- **CRÉDITOS** — tela própria com informações do jogo, engine e launcher.
- **SAIR** — encerra o app (com confirmação no segundo toque).

Gestos do backend `ios7` continuam valendo no jogo (dois dedos para baixo = menu,
dois dedos para cima = arrastar, etc.). O menu global tem "Return to Launcher",
que volta para este launcher reaplicando as opções gráficas; ao fim do jogo o app
também retorna ao launcher.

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
   `0002-thedig-launcher-graphics.patch` (launcher próprio, fontes, gráficos e backend ios7).
3. Copia os assets de `assets/` (fundo 1024x768 e fontes TTF) para os três temas e
   regenera os zips de tema (`gui/themes/scummtheme.py make ...`).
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
