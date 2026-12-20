# Proposta: novos modos gráficos para o backend iOS 7 (GLES2)

## Objetivo

Ampliar as opções visuais do app dedicado sem introduzir filtros de CPU pesados. O alvo é o iPad 4 (ARMv7, iOS 8.4.1), com backend nativo `ios7` e OpenGL ES 2. A implementação deve preservar o comportamento padrão do ScummVM 2.1.0 e manter o launcher, o overlay da GUI e o cursor legíveis.

Este documento registra a proposta e o plano de validação. O patch `0003-ios7-pixel-perfect-crt-lite.patch` agora contém uma primeira implementação dos dois modos adicionais; ela ainda não foi compilada nem medida no iPad.

## Estado atual confirmado no repositório

- O build usa ScummVM 2.1.0, backend `ios7`, UIKit e OpenGL ES 2; não usa SDL.
- O modo `sharp_bilinear` já está acrescentado em `patches/0002-thedig-launcher-graphics.patch`.
- O shader atual recebe `Enhanced`, `TextureSize` e `SharpScale`; a intenção é comprimir a interpolação bilinear na vizinhança da grade de texels.
- O código do backend é obtido do tarball oficial durante o build. Portanto, mudanças do backend devem ser entregues como patch aplicável à árvore limpa do ScummVM 2.1.0.
- O shader de imagem do jogo não deve ser aplicado ao overlay da GUI nem ao cursor. O patch atual já tenta manter `Enhanced=0` nesses caminhos; essa separação é requisito para todos os modos novos.

## Modos propostos

### 1. Pixel Perfect (prioridade alta)

**Resultado esperado:** pixels de origem com dimensões uniformes, sem interpolação, sempre que a geometria da tela permitir.

Requisitos:
- Usar escala inteira (1x, 2x, 3x...) e centralizar a imagem no viewport.
- Preservar a proporção configurada para o jogo; não esticar a imagem para preencher o espaço restante.
- Usar amostragem nearest-neighbor no passe da imagem do jogo.
- Se a resolução disponível não comportar a próxima escala inteira, usar a maior escala inteira possível e deixar barras laterais/superiores.
- Não alterar o tamanho lógico da superfície, os saves ou o timing do engine.
- Não duplicar um modo de stretch já existente no ScummVM 2.1.0: antes de criar um novo identificador, verificar a implementação de `pixel-perfect` e `even-pixels` nessa versão e reutilizar o caminho existente se ele atender aos requisitos.

**Validação visual:** cenas com linhas verticais/horizontais de 1 texel, texto pequeno, diagonais e movimento horizontal lento. Procurar pixels com largura variável, shimmering e cortes nas bordas.

### 2. Sharp Bilinear aprimorado (prioridade alta)

Manter `sharp_bilinear` compatível com as configurações existentes, mas revisar a matemática e os limites do shader.

Pontos a verificar:
- Diferenciar dimensões úteis da imagem e dimensões POT da textura. `TextureSize` não deve fazer a imagem amostrar a região de padding.
- Calcular `SharpScale` a partir do viewport efetivamente desenhado e da resolução lógica, considerando correção de aspecto e shake.
- Evitar coordenadas fora da região útil da textura nas bordas.
- Garantir que `filtering=false` continue significando nearest-neighbor normal e que os modos antigos mantenham o resultado anterior.
- Tratar uniform locations inválidas e estados de GL explicitamente.
- O modo deve atuar somente na textura principal do jogo; overlay e cursor usam o caminho sem aprimoramento.

**Validação visual:** comparar nearest, bilinear normal e sharp bilinear em cenas com detalhes finos, gradientes, diagonais e scroll.

### 3. CRT Lite (prioridade média, opcional)

Adicionar um modo de shader GLES2 de baixo custo para simular discretamente um monitor CRT.

Parâmetros iniciais sugeridos:
- intensidade de scanlines configurável;
- máscara RGB muito sutil ou desligada por padrão;
- vinheta opcional e fraca;
- brilho/contraste sem clipping excessivo;
- intensidade global com valor padrão zero ou preset conservador.

Restrições:
- Um único passe de fragment shader; sem render targets adicionais, multipass ou dependência de extensões GLES não garantidas no iOS 8.
- Sem texturas auxiliares grandes.
- Não aplicar scanlines, máscara ou vinheta ao overlay, fontes da GUI ou cursor.
- Desativado por padrão até ser validado em hardware.
- Se o custo visual ou de GPU for alto, manter o modo fora da lista padrão e documentar como experimental.

**Validação visual:** verificar estabilidade durante scroll, cenas claras/escuras, textos e transições. Comparar FPS e fluidez com o shader desligado.

## Implementação inicial adicionada em `0003-ios7-pixel-perfect-crt-lite.patch`\n\n- Registra `pixel_perfect` e `crt_lite` na enumeração e na lista de modos do backend.\n- Pixel Perfect força `GL_NEAREST` na textura do jogo e centraliza o viewport em escala inteira quando cabe; se não couber nem 1x, mantém o viewport normal e usa nearest. A correção 320x200 para 4:3 é deliberadamente ignorada nesse modo para preservar pixels quadrados.\n- CRT Lite aplica uma modulação de scanline discreta no fragment shader, apenas no passe do jogo. Overlay e cursor desligam explicitamente o efeito.\n- A mudança de modo recalcula a geometria do viewport quando a superfície lógica já está inicializada.\n- A implementação é uma primeira versão para revisão: o comportamento de rotação, o shader no driver do iOS 8 e o custo real ainda precisam ser validados.\n\n## Arquitetura sugerida

1. Inspecionar a árvore limpa do ScummVM 2.1.0 e o patch atual antes de editar. Não assumir que caminhos ou APIs da documentação atual existem nessa versão antiga.
2. Manter enumeração, tabela de nomes de modos e seleção do modo sincronizadas.
3. Preferir um estado explícito de shader por passe (jogo, overlay, cursor), em vez de depender do valor de uniform deixado pelo desenho anterior.
4. Salvar/restaurar estados GL que possam vazar entre os passes.
5. Manter os modos antigos com comportamento idêntico quando nenhum modo novo estiver selecionado.
6. Fazer alterações no backend dentro de um patch novo, por exemplo `patches/0003-ios7-graphics-modes.patch`, sem editar manualmente o tarball baixado.
7. O launcher deve listar apenas modos realmente compilados/registrados e persistir a seleção pelo mecanismo de configuração já usado pelo projeto.

## Compatibilidade e desempenho

Alvo primário: iPad 4, ARMv7, iOS 8.4.1, OpenGL ES 2. Evitar:
- shaders que dependam de recursos de GLES 3;
- operações de CPU por pixel a cada frame;
- alocações por frame;
- múltiplos passes ou cópias de textura desnecessárias;
- alterações que aumentem a resolução interna do jogo.

Não assumir que a GPU suporta determinada precisão ou extensão sem verificar no dispositivo. Usar precisão explícita no GLSL ES 1.00 e manter o shader compilável no driver do iOS 8.

## Plano de teste para o OpenCode/Nemotron

### A. Revisão estática
- [ ] Extrair o tarball oficial 2.1.0 e confirmar o SHA-256 esperado pelo `tools/build-ios.sh`.
- [ ] Aplicar todos os patches em árvore limpa com `patch --dry-run`.
- [ ] Confirmar que `0002` continua aplicável e que o patch novo não depende de uma árvore previamente modificada.
- [ ] Conferir todos os caminhos de desenho: jogo, overlay, cursor, tela de loading e redimensionamento/orientação.
- [ ] Verificar uniform locations, precisão GLSL, limites UV e estados GL.

### B. Build
- [ ] Compilar com o toolchain ARMv7/iOS já documentado no README.
- [ ] Confirmar que o binário final é Mach-O ARMv7 e continua compatível com iOS 7.1+.
- [ ] Confirmar que os modos antigos continuam selecionáveis.
- [ ] Confirmar que a configuração persiste após fechar e reabrir o app.

### C. Teste no iPad 4 real
- [ ] Abrir The Dig e alternar cada modo pelo launcher.
- [ ] Testar cenas estáticas, scroll horizontal/vertical, transições e cutscenes.
- [ ] Abrir e fechar o menu em jogo e verificar que fontes, botões e cursor não recebem efeitos CRT/sharp indevidos.
- [ ] Verificar orientação, redimensionamento e retorno ao launcher.
- [ ] Observar aquecimento, consumo e fluidez em sessões de pelo menos 15 minutos.
- [ ] Registrar vídeos/fotos comparáveis e FPS ou métricas disponíveis.

### D. Critérios para aceitar
- Nenhum crash, artefato persistente, textura incorreta ou regressão nos modos anteriores.
- Launcher e menus permanecem nítidos e responsivos.
- Pixel Perfect não produz largura irregular de pixels na escala inteira.
- Sharp Bilinear não amostra padding da textura nem cria bordas.
- CRT Lite é opcional, visualmente discreto e não causa perda perceptível de fluidez.

## Fora do escopo desta primeira etapa

- Filtros HQx/Lanczos por CPU.
- Emulação completa de características analógicas de CRT.
- Mudanças no engine SCUMM, nos dados do jogo ou no formato dos saves.
- Prometer desempenho sem medição no dispositivo real.

## Resultado esperado

Um conjunto pequeno e testável de modos acelerados por GLES2, com Pixel Perfect e Sharp Bilinear como prioridades. CRT Lite só deve avançar se a revisão estática e os testes no iPad demonstrarem custo aceitável.
