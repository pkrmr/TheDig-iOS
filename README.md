# Launcher dedicado do The Dig no iPad 4 (iOS 8.4.1, armv7s) — ScummVM 2.1.0 nativo

App iOS dedicado a um jogo do **ScummVM 2.1.0** (por padrão, **The Dig** em pt-BR),
rodando nativamente no iPad 4 jailbreakado sem emulação de PC e sem Mac/Xcode. O
ScummVM é compilado localmente em Linux para `armv7`, usa o backend nativo `ios7`
(UIKit + OpenGL ES 2 + AudioToolbox/CoreAudio, **sem SDL**) e roda o jogo em segundo
plano atrás de um launcher próprio. A mesma base gera launchers exclusivos para outros
jogos ScummVM trocando apenas um perfil em `profiles/<slug>/`.

## Launcher

![Launcher dedicado do The Dig](profiles/thedig/background.png)

Arte do launcher dedicado do The Dig (1024x768) com o menu principal.

## Instalar em outro iPad

Validado no **iPad 4 (armv7, iOS 8.4.1) com jailbreak**. O app não depende de um
ScummVM instalado: o executável é o próprio ScummVM 2.1.0 com backend `ios7`,
rodando o jogo atrás do launcher dedicado. O build é para **armv7 / iOS >= 7.1**
(este binário não roda em aparelhos arm64 nem em iOS moderno).

No iPad de destino é preciso ter jailbreak com **OpenSSH** ativo (usuário `root`;
por padrão a senha é `alpine`), além de **`ldid`** e **`uicache`** no PATH. A
assinatura é feita no próprio aparelho com `ldid -S` — não precisa de Mac/Xcode.

### Opção A — instalar o app já compilado (release)

O release [v0.4.0](https://github.com/prclskrmr/TheDig-iOS/releases/tag/v0.4.0)
traz `ScummVM.app.tar.gz` (app do The Dig já compilado), `entitlements.plist`,
`scummvm-ios7-libs-v2.zip` (dependências para recompilar) e `SHA256SUMS`.

```bash
git clone https://github.com/prclskrmr/TheDig-iOS.git
cd TheDig-iOS
mkdir -p out
curl -fL -o /tmp/ScummVM.app.tar.gz \
  https://github.com/prclskrmr/TheDig-iOS/releases/download/v0.4.0/ScummVM.app.tar.gz
tar -C out -xzf /tmp/ScummVM.app.tar.gz

# USB (padrão: iproxy 2222 -> 22, iPad em localhost:2222 com root/alpine)
./tools/ipad-deploy.sh app

# Dados do The Dig (não são versionados): copie a extração da ISO para gamedata/DIG/
# (DIG.EXE, LANGUAGE.BND, DIG.LA0, DIG.LA1, *.BUN, VIDEO/, ...) e envie:
./tools/ipad-deploy.sh data
```

Por Wi-Fi/SSH direto (sem USB/iproxy):

```bash
IPAD_HOST=192.168.1.50 IPAD_PORT=22 IPAD_USER=root IPAD_PASS=alpine \
  ./tools/ipad-deploy.sh all
```

Ajuste `IPAD_PASS` se a senha do root no iPad for outra. O app fica em
`/var/mobile/Applications/ScummVM.app` (link em `/Applications/ScummVM.app`) e os
dados em `/var/mobile/Library/ScummVM/Games/TheDig/DIG/`.

### Opção B — compilar do zero em outro computador Linux

No host são necessários: `git`, `bash`, `make`, `tar`, `patch`, `python3` com
**Pillow**, `clang`/`clang++` (validado com 23) e, para deploy via USB,
`libimobiledevice` (`iproxy`, `idevice_id`) + `usbmuxd`. Além disso:

1. SDK `iPhoneOS9.3.sdk` (ex.: <https://github.com/theos/sdks>).
2. `ld64` do `cctools-port` + `libtapi` (apple-libtapi) compilados para o host.
   Os wrappers usam por padrão os caminhos do ambiente do autor
   (`~/Projetos/Balatro-iOS/native/toolchain/...`), mas aceitam:
   - `IOS_SDK` — pasta do `iPhoneOS9.3.sdk`;
   - `CCTOOLS_LD` — binário `ld` do cctools-port;
   - `TAPI_LIBDIR` — pasta com `libtapi.so.17`;
   - `IOS_CLANG` / `IOS_CLANGXX` — binários `clang`/`clang++` (padrão `/usr/bin/clang++`).
3. Libs estáticas armv7 em `libs/` (`include/` + `lib/`): `libfreetype.a`,
   `libpng.a`, `libjpeg.a`, `libmad.a`, `libFLAC.a`, `libogg.a`, `libvorbis.a`,
   `libvorbisfile.a` e os headers correspondentes. O release anexa
   `scummvm-ios7-libs-v2.zip`; extraia na raiz do repositório (cria `libs/`).

```bash
git clone https://github.com/prclskrmr/TheDig-iOS.git
cd TheDig-iOS
mkdir -p src
curl -fL -o src/scummvm-2.1.0.tar.gz \
  https://downloads.scummvm.org/frs/scummvm/2.1.0/scummvm-2.1.0.tar.gz
echo "e5bd10b19d048fbaee17c58fef261528b1a910039583d3705c5ac7ef3164c1f8  src/scummvm-2.1.0.tar.gz" | sha256sum -c -
curl -fL -o /tmp/scummvm-ios7-libs-v2.zip \
  https://github.com/prclskrmr/TheDig-iOS/releases/download/v0.4.0/scummvm-ios7-libs-v2.zip
unzip -q /tmp/scummvm-ios7-libs-v2.zip

export IOS_SDK="$HOME/caminho/iPhoneOS9.3.sdk"
export CCTOOLS_LD="$HOME/caminho/cctools-port/build-cctools/ld64/src/ld/ld"
export TAPI_LIBDIR="$HOME/caminho/tapibuild/lib"

./tools/build-ios.sh                  # gera out/ScummVM.app (perfil thedig)
./tools/ipad-deploy.sh all            # envia app + dados para o iPad
```

O `build-ios.sh` extrai `src/scummvm-2.1.0/`, aplica os patches de `patches/` e
compila; veja [Dependências](#dependências) e [Build (reproduzir)](#build-reproduzir)
para os detalhes. O zip de libs contém também bibliotecas não usadas no link
(curl, SDL2_net, FluidSynth, glib, ffi); só as oito listadas acima são necessárias.

### Instalação manual (sem o script de deploy)

Se preferir copiar os arquivos manualmente (de macOS, Windows ou Linux, via
SSH/SCP/Filza), os passos equivalentes são:

1. Envie `out/ScummVM.app` (ou o app extraído do release) para
   `/var/mobile/Applications/ScummVM.app`, ajuste o dono
   (`chown -R root:wheel`) e deixe o executável `ScummVM` com `chmod 755`.
2. Copie `out/entitlements.plist` (gerado pelo perfil; contém o `bundle_id`) para
   `/var/tmp/ScummVM.app-entitlements.plist` e rode no iPad:
   `ldid -S/var/tmp/ScummVM.app-entitlements.plist /var/mobile/Applications/ScummVM.app/ScummVM`.
3. Crie o link:
   `ln -sfn /var/mobile/Applications/ScummVM.app /Applications/ScummVM.app`.
4. Crie `/var/mobile/Library/ScummVM/Games/TheDig/DIG/` e copie para lá o conteúdo
   de `gamedata/DIG/` (dados do The Dig). Opcionalmente, copie `out/Preferences`
   para `/var/mobile/Library/ScummVM/Preferences` se o arquivo ainda não existir.
5. Rode `uicache` no iPad e abra o ícone **The Dig**.

## Estado

- [x] ScummVM 2.1.0 extraído em `src/scummvm-2.1.0/` (tarball oficial, não versionado no git).
- [x] Libs pré-compiladas do `scummvm-ios7-libs-v2.zip` em `libs/` (`include/`, `lib/`).
- [x] Wrappers iOS em `tools/` (`clang++-ios`, `clang-ios`, `toolbin/ld`, `toolbin/ldid` no-op).
- [x] Binário **Mach-O armv7**, PIE, `LC_VERSION_MIN_IPHONEOS 7.1`, SDK 9.3.
- [x] `out/ScummVM.app/` (perfil `thedig`): `CFBundleName=The Dig`,
      `CFBundleIdentifier=org.scummvm.scummvm`, `MinimumOSVersion=7.1`,
      ícone, temas, `fonts.dat`, `translations.dat`.
- [x] Dados do The Dig extraídos da ISO em `gamedata/DIG/` (631 MB, 76 arquivos em
      `DIG/` + 60 em `DIG/VIDEO/`). `DIG/DIG.LA0` MD5
      `d8323015ecb8b10bf53474f6e6b0ae33`; `DIG/LANGUAGE.BND` detectado como
      **Português (Brasil) / PT_BRA**.
- [x] **Instalado e rodando no iPad:** `/var/mobile/Applications/ScummVM.app`
      (symlink em `/Applications/ScummVM.app`), assinado on-device (`ldid -S`,
      entitlement `org.scummvm.scummvm`), dados em
      `/var/mobile/Library/ScummVM/Games/TheDig/DIG/`.
- [x] **Launcher próprio (`GUI::GameLauncherDialog`)**: tela 1024x768 (4:3) desenhada
      em surface própria com fundo do jogo + painel escuro, bordas douradas, fontes TTF
      (`FreeSansBold.ttf`/`FreeSans.ttf` via FreeType) e fallback BDF. Sem widgets ou
      layouts XML do launcher genérico do ScummVM.
- [x] Menu principal com exatamente 6 opções: **NOVO JOGO**, **CONTINUAR**,
      **CARREGAR JOGO**, **OPÇÕES**, **CRÉDITOS** e **SAIR** (confirmação em dois toques).
- [x] **CONTINUAR** carrega o save válido mais recente (ordena por data/hora do
      cabeçalho, não presume slot 0). **CARREGAR JOGO** lista os saves do domínio do
      jogo (slot, descrição, data/hora, rolagem e Voltar).
- [x] **OPÇÕES** em tela própria: Áudio (música/efeitos/voz 0–10), Legendas,
      Gráficos (todos os modos reais de `g_system->getSupportedGraphicsModes()`,
      incluindo `sharp_bilinear`, filtro de textura e correção 4:3), Controles e
      Idioma; **Restaurar padrões** / **Aplicar** / **Cancelar**.
      Padrões: volumes 192 (8/10), legendas ligadas, `speech_mute=false`,
      `gfx_mode=sharp_bilinear`, `filtering=true`, `aspect_ratio=true`.
- [x] **CRÉDITOS** em tela própria (texto de `credits.txt` do perfil).
- [x] Toque (ativa só ao pressionar e soltar no mesmo item/subzona) + teclado
      (setas, Enter/Espaço, Escape), destaque do item focado e feedback de pressionado.
- [x] Teclado virtual do iPad removido do backend `ios7` (o jogo não usa teclado).
- [x] **Voltar ao menu principal durante o jogo:** gesto de dois dedos para baixo
      abre o menu em jogo no **mesmo estilo visual do menu principal** (fundo do
      jogo, painel escuro e botões dourados), com **CONTINUAR**, **CARREGAR JOGO**,
      **SALVAR JOGO**, **OPÇÕES** e **MENU PRINCIPAL**, sem logo, versão ou
      referências ao ScummVM. **MENU PRINCIPAL** retorna ao launcher dedicado;
      somente **SAIR** no launcher encerra o app.
- [x] **Modo gráfico `sharp_bilinear`** no backend `ios7`: shader GLES2 que comprime
      o filtro bilinear para a grade de texels de origem, sem scaler de CPU.
- [x] **Perfis de jogo** em `profiles/<slug>/` (`profile.ini`, fundo 1024x768,
      créditos e ícone opcional): o launcher, o bundle iOS e o deploy vêm do perfil,
      permitindo vários apps dedicados lado a lado usando o mesmo ScummVM em segundo
      plano. Perfil padrão: `profiles/thedig`; modelo: `profiles/_template`.
- [x] `patches/0002-thedig-launcher-graphics.patch` regenerado a partir da fonte
      pristina + alterações atuais e validado com `patch --dry-run`.

## Launcher dedicado e perfis

O app é dedicado a um único jogo: ao abrir, mostra o launcher próprio
(`GUI::GameLauncherDialog`, `gui/game-launcher.{h,cpp}`) em vez da lista genérica de
jogos do ScummVM. O desenho é feito num `Graphics::Surface` do tamanho do overlay
(1024x768 no iPad 4), com hit-testing manual para toque/mouse e navegação por teclado.

O comportamento vem de `game_profile.ini` e `game_credits.txt`, empacotados dentro
dos três zips de tema (`gui/themes/scumm{modern,classic,remastered}.zip`) a partir de
`profiles/<slug>/`:

- `domain` — domínio do jogo no `Preferences` (ex.: `thedig`).
- `gameid` — id do engine ScummVM (ex.: `dig`).
- `description` — descrição do target no ScummVM.
- `game_path` — pasta dos dados do jogo no iPad.
- `guioptions` — opções do engine (ex.: `sndNoMIDI lang_Portuguese (Brazil)`).
- `required_files` — arquivos que devem existir em `game_path` para liberar o jogo
  (separados por vírgula; vazio = só a pasta precisa existir).
- `language` — texto mostrado em OPÇÕES na linha "Jogo e legendas: ...".
- `game_title` — título grande da tela CRÉDITOS.
- `bundle_name`, `bundle_id`, `app_bundle` — identidade do bundle iOS.
- `background`, `splash`, `icon` — fundo 1024x768, imagem de launch/splash (opcional;
  sem ela usa o próprio fundo) e ícone quadrado opcional (relativos à pasta do
  perfil).
- `local_game_data` — pasta local no computador enviada para `game_path` no deploy.

O launcher garante o domínio do jogo em `Preferences` com `gameid`, `description`,
`path`, `guioptions`, `return_to_menu=true`, `speech_mute=false`, `subtitles=true` e
volumes padrão 192; remove chaves gráficas conflitantes desse domínio e mantém as
opções gráficas no domínio global `[scummvm]`. O `return_to_menu=true` faz o loop
principal reabrir o launcher ao fim do jogo ou ao escolher **Menu principal**.

### Menu em jogo (voltar ao menu principal)

Durante o jogo, o gesto de **dois dedos para baixo** (ou F5, com teclado) abre um
menu em jogo com o **mesmo desenho do menu principal** — fundo do jogo escurecido,
painel escuro e botões com borda dourada — e sem qualquer marca ou referência ao
ScummVM. As opções são **CONTINUAR**, **CARREGAR JOGO**, **SALVAR JOGO**, **OPÇÕES**
e **MENU PRINCIPAL**:

- **CONTINUAR** fecha o menu e retoma o jogo;
- **CARREGAR JOGO** lista os saves do domínio do jogo no mesmo estilo e carrega o
  escolhido;
- **SALVAR JOGO** grava em um slot livre (não sobrescreve saves existentes);
- **OPÇÕES** abre a mesma tela de opções do launcher (Áudio, Gráficos, Controles e
  Idioma);
- **MENU PRINCIPAL** encerra o jogo atual de forma limpa e volta ao launcher
  dedicado, onde se pode iniciar/carregar outro jogo ou usar **SAIR** para encerrar
  o aplicativo.

As telas de carregar e opções reutilizam o desenho do launcher; a lista de saves
mostra slot, descrição e data/hora.

## Criar launcher para outro jogo ScummVM

1. Copie `profiles/_template/` para `profiles/<slug>/`.
2. Edite `profiles/<slug>/profile.ini` com os dados do jogo (`domain`, `gameid`,
   `description`, `game_path`, `guioptions`, `required_files`, `language`,
   `game_title`, `bundle_name`, `bundle_id`, `app_bundle`, `background`, `splash`,
   `icon`, `local_game_data`). Use um `bundle_id` e um `app_bundle` únicos por jogo
   para instalar vários apps lado a lado no iPad.
3. Coloque em `profiles/<slug>/`:
   - `background.png` — imagem **1024x768** (4:3), de preferência uma arte do jogo
     escurecida pelo próprio launcher;
   - `splash.png` — imagem de launch/splash exibida pelo iOS enquanto o app carrega
     (opcional; sem ela o build usa o `background.png`). No The Dig é a arte
     `assets/TheDig_splashscreen.png`, recortada/redimensionada para cada formato
     de tela suportado;
   - `credits.txt` — créditos em pt-BR (uma linha por linha; linhas vazias viram
     espaçamento);
   - `icon.png` — ícone quadrado (opcional; sem ele o bundle mantém o ícone padrão).
4. Baixe/coloque os dados do jogo na pasta indicada em `local_game_data`
   (ex.: `gamedata/MEUJOGO/`).
5. Compile, instale e rode:

```bash
./tools/build-ios.sh profiles/<slug>
./tools/ipad-deploy.sh all profiles/<slug>
```

`./tools/build-ios.sh` sem argumento continua gerando o app do `profiles/thedig`
(`out/ScummVM.app`). O script valida o perfil (incluindo PNG 1024x768), copia
`profile.ini`, `credits.txt` e o fundo para os três temas, regenera os zips,
recompila o ScummVM (o binário é compartilhado, com `THE_DIG_APP=1` ativando o
launcher dedicado) e gera `out/<app_bundle>` com `CFBundleName`/`CFBundleIdentifier`
do perfil, além de `out/Preferences` e `out/entitlements.plist` iniciais.

`./tools/ipad-deploy.sh all profiles/<slug>` envia `out/<app_bundle>` para
`/var/mobile/Applications/<app_bundle>` (symlink em `/Applications/<app_bundle>`),
assina on-device com `ldid -S` usando o entitlement do `bundle_id` do perfil, instala
`Preferences` somente se ainda não existir (preserva o arquivo com os domínios/saves
já existentes), envia `local_game_data` para `game_path` e roda `uicache`. Para
enviar só o app ou só os dados: `./tools/ipad-deploy.sh app [perfil]` ou
`./tools/ipad-deploy.sh data [perfil]`.

Observações:
- O `Preferences` é compartilhado por todos os apps ScummVM do dispositivo; cada
  perfil usa seu próprio `domain`, então saves e opções ficam separados por domínio.
- Os arquivos de fonte (`assets/FreeSans*.ttf`) e o código do launcher/engine são
  compartilhados; cada perfil só define identidade, assets visuais e dados do jogo.
- O texto do menu do launcher é fixo em pt-BR; o menu em jogo do app dedicado usa
  os mesmos textos e o mesmo estilo, sem referências ao ScummVM.



## Exemplo: Full Throttle no mesmo iPad

O perfil de exemplo já está em `profiles/fullthrottle/` (`profile.ini`, `background.png` 1024x768 e `credits.txt`). Ele gera um app separado, com outro `bundle_id` (`org.scummvm.fullthrottle`) e outro `app_bundle` (`FullThrottle.app`), então The Dig e Full Throttle podem ficar instalados lado a lado no iPad. Os saves ficam em domínios diferentes (`thedig.s##` e `fullthrottle.s##`) no mesmo `Preferences`.

1. Garanta que os arquivos do jogo estejam em `gamedata/FullThrottle/RESOURCE/` no computador: `FT.LA0`, `FT.LA1`, `MONSTER.SOU` e as subpastas `DATA/` e `VIDEO/`. O deploy envia o conteúdo dessa pasta diretamente para `/var/mobile/Library/ScummVM/Games/FullThrottle/RESOURCE/` no iPad.

2. Compile e instale:

```bash
./tools/build-ios.sh profiles/fullthrottle
./tools/ipad-deploy.sh all profiles/fullthrottle
```

O resultado é `out/FullThrottle.app`, com ícone próprio se `icon.png` existir, launcher e menu em jogo no mesmo estilo do The Dig, e o splash vindo de `splash` (ou do `background`). Para voltar a gerar o app do The Dig, rode `./tools/build-ios.sh` sem argumentos.
## Detalhes técnicos

- **Fundo do launcher:** `profiles/<slug>/<background>` é copiado para os temas como
  `thedig_bg.png` (nome interno referenciado pelos `.stx` e por
  `g_gui.theme()->getBitmap("thedig_bg.png")`). O launcher escurece a arte e desenha
  o painel por cima; fallback de cor sólida se o bitmap não existir. O menu em jogo
  usa o mesmo bitmap/painel/botões.
- **Launch/splash sem o ScummVM:** o alvo `ios7bundle` copia as imagens
  `ScummVM-splash-*.png` do upstream; em seguida `tools/make-launch-images.py`
  sobrescreve todas as `LaunchImage-*.png` do bundle com a imagem `splash` do perfil
  (ou o `background` como fallback), preenchendo cada resolução/orientação. No The
  Dig, `profiles/thedig/splash.png` é `assets/TheDig_splashscreen.png` (1448x1086),
  então o logo do ScummVM não aparece mais na abertura. O splash interno do engine
  também é suprimido porque o launcher marca `GuiManager::_launched = true`.
- **Fix da tela escura:** `ThemeEngine::drawBitmap` só recorta o `dirtyRect` quando
  `_clip` não está vazio; sem isso o `drawSurface` do launcher não chegava ao overlay.
- **Fontes/accentuação:** os textos do launcher são convertidos para
  `Common::U32String` via `Common::convertUtf8ToUtf32()` antes de
  `font->drawString()`.
- **Shader `sharp_bilinear`** (`backends/platform/ios7/ios7_video.mm`): uniforms
  `Enhanced` (0/1), `TextureSize` (dimensões POT reais da textura de tela) e
  `SharpScale` (razão entre o retângulo desenhado e a resolução do jogo). Com
  `Enhanced=1`, a coordenada é encolhida para a grade de texels
  (`f = clamp((fract(p)-0.5)*SharpScale+0.5, 0, 1)`), comprimindo o blend bilinear para
  ~1 pixel de saída. Overlay (GUI) e cursor do mouse sempre usam `Enhanced=0`.
- **Sem teclado virtual:** `ios7_video.mm` não instancia `SoftKeyboard`, não instala
  os gestos de pinça/teclado e `showKeyboard`/`hideKeyboard` são no-op
  (`_keyboardVisible = NO`).
- **Menu em jogo:** sob `THE_DIG_APP`, `Engine::openMainMenuDialog()`
  (`engines/engine.cpp`) abre `GUI::GameLauncherDialog(this)` no modo em jogo em vez
  do `MainMenuDialog` do ScummVM. O launcher pausa o engine via `Engine::runDialog`,
  reutiliza todo o desenho do menu principal, carrega em `Engine::openMainMenuDialog`
  (via `setGameToLoadSlot`), salva em slot livre (`saveGameState`) e volta ao
  launcher empurrando `EVENT_RTL`. O `MainMenuDialog` original continua adaptado em
  `engines/dialogs.cpp` como salvaguarda (botões em pt-BR, **Menu principal** e sair
  oculto), mas não é exibido no app dedicado.
- **Patches:** `patches/0001-ports-bz2.patch` (libbz2 do SDK) e
  `patches/0002-thedig-launcher-graphics.patch` (launcher, perfil em runtime,
  fontes/accentuação, shader e ajustes do backend ios7). O `build-ios.sh` extrai o
  tarball pristino se `src/scummvm-2.1.0/` não existir e aplica os patches uma vez.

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
./tools/build-ios.sh                    # perfil padrão profiles/thedig
./tools/build-ios.sh profiles/<slug>    # outro perfil
```

O script é reprodutível a partir do zero:

1. Lê e valida o perfil; padrão `profiles/thedig` (ou `profiles/_template` como base).
2. Se `src/scummvm-2.1.0/` não existir, extrai `src/scummvm-2.1.0.tar.gz`
   (sha256 `e5bd10b19d048fbaee17c58fef261528b1a910039583d3705c5ac7ef3164c1f8` —
   fonte oficial, não versionada no git).
3. Aplica os patches de `patches/` uma única vez (já aplicados são ignorados;
   conflitar = erro).
4. Copia `profile.ini` -> `game_profile.ini`, `credits.txt` -> `game_credits.txt`,
   o fundo do perfil -> `thedig_bg.png` e as fontes de `assets/` para os três temas;
   regenera os zips (`gui/themes/scummtheme.py make ...`).
5. `configure` (somente na primeira vez; estado em `build/`) + `make iphone` +
   `make ios7bundle`.
6. Substitui as imagens de launch (`LaunchImage-*.png`) pela imagem `splash` do
   perfil (ou pelo `background`) com `tools/make-launch-images.py`.
7. Ajusta `CFBundleName`/`CFBundleIdentifier`/`MinimumOSVersion`, gera os ícones a
   partir do ícone do perfil (se existir), copia para `out/<app_bundle>` e gera
   `out/Preferences` e `out/entitlements.plist`.

Detalhes do toolchain:
- `tools/clang++-ios` / `tools/clang-ios`: `/usr/bin/clang++` com
  `-target armv7-apple-ios7.1 -miphoneos-version-min=7.1 -arch armv7 -isysroot $SDK
  -F$SDK/System/Library/Frameworks -stdlib=libstdc++ -I$SDK/usr/include/c++/4.2.1
  -B$TOOLBIN -Wl,-undefined,dynamic_lookup`. O `dynamic_lookup` é necessário porque
  alguns `.tbd` do SDK 9.3 não exportam símbolos de libc como `_memcpy`/`_memchr`;
  em runtime o dyld resolve via `libSystem.B`. Caminhos configuráveis por `IOS_SDK`,
  `IOS_TOOLBIN`, `IOS_CLANG` e `IOS_CLANGXX`.
- `tools/toolbin/ld`: wrapper do ld64 cctools com `LD_LIBRARY_PATH` para `libtapi.so.17`;
  aceita `CCTOOLS_LD` e `TAPI_LIBDIR`.
- `pkgconfig/freetype2.pc`: usa `${pcfiledir}/../libs`, apontando para o `libs/` do
  próprio repositório (evita o pkg-config achar FreeType do host e funciona em
  qualquer diretório).
- Patch em `src/scummvm-2.1.0/ports.mk`: `libbz2.a` (ausente no zip) trocado por `-lbz2` do SDK.
- `LDID` no host é um shim no-op; a assinatura é feita no iPad com `ldid -S`.

## Instalação no iPad

```bash
./tools/ipad-deploy.sh                      # app + dados do perfil thedig
./tools/ipad-deploy.sh app                  # só app (perfil thedig)
./tools/ipad-deploy.sh data                 # só dados (perfil thedig)
./tools/ipad-deploy.sh all profiles/<slug>  # app + dados de outro perfil

# Outro iPad por Wi-Fi/SSH direto (sem iproxy):
IPAD_HOST=192.168.1.50 IPAD_PORT=22 IPAD_USER=root IPAD_PASS=alpine \
  ./tools/ipad-deploy.sh all
```

Variáveis aceitas pelo script: `IPAD_HOST` (padrão `localhost`), `IPAD_PORT`
(`2222` em localhost/USB; `22` em host remoto), `IPAD_USER` (`root`),
`IPAD_PASS` (`alpine`) e `IPAD_USE_IPROXY` (`1` força USB; `0` força SSH direto;
vazio escolhe automático conforme o host). No modo USB, o iPad precisa ser
reconhecido pelo usbmuxd (`idevice_id -l` deve listar o aparelho).

O script (perfil em `tools/profilelib.py`):
1. Sobe `iproxy 2222 22` no modo USB (ou conecta direto no host/porta informados).
2. Envia `out/<app_bundle>` para `/var/mobile/Applications/<app_bundle>`
   (partição de dados; `/Applications/<app_bundle>` é symlink para lá).
3. Assina on-device: `ldid -S/var/tmp/<app_bundle>-entitlements.plist .../ScummVM`
   (entitlement `application-identifier=<bundle_id do perfil>`, `get-task-allow=false`).
4. Cria `/var/mobile/Library/ScummVM/{Games,Savegames}` e, se não houver `Preferences`,
   instala o `Preferences` inicial do perfil; se já existir, preserva.
5. Envia `local_game_data` para `game_path` (ssh + tar).
6. Roda `uicache`.

Depois é só tocar no ícone do app (ex.: **The Dig**) no iPad: abre o launcher
dedicado do perfil. O target/domínio, os dados e as opções são criados/validados pelo
próprio launcher. Para outro jogo, use um `app_bundle`/`bundle_id` próprio no perfil.

Caminhos no iPad (build não-sandboxed, `IPHONE_SANDBOXED` não definido):
- App (The Dig): `/var/mobile/Applications/ScummVM.app`, symlink `/Applications/ScummVM.app`
- Config: `/var/mobile/Library/ScummVM/Preferences`
- Saves: `/var/mobile/Library/ScummVM/Savegames/<domain>.s##`
- Dados do jogo: conforme `game_path` do perfil (The Dig:
  `/var/mobile/Library/ScummVM/Games/TheDig/DIG/`)
- Log: `/var/mobile/.scummvm.log`
- Crash logs: `/var/mobile/Library/Logs/CrashReporter/ScummVM_*.ips`

Se algo falhar, checar `/var/mobile/.scummvm.log` e o CrashReporter via SSH.
