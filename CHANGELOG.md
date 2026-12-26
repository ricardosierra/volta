# Release Notes

---

## [Futuro](https://github.com/ricagames-studio/volta)

- [ ] Ritmo da partida: campo que enche, capturas maiores e queda menos definitiva (fase 39)
- [ ] Controle e câmera testados com pessoas (fase 40)
- [ ] Barra, avisos e resultado mais claros (fase 41)
- [ ] Primeira partida sem texto, aparências, desafios e quatro arenas (fase 42)
- [ ] Ícone com a marca do jogo e capturas de tablet (fase 43)
- [ ] Login opcional com MetaMask no site (fase 45)
- [ ] Multiplayer online autoritativo (GSD 17)
- [ ] Temporadas e eventos ao vivo (GSD 25)
- [ ] Season pass cosmético (GSD 25)
- [ ] Arenas com modificadores dinâmicos: Moving Walls, Portal Arena (GSD 13)

## [Unreleased](https://github.com/ricagames-studio/volta/compare/v0.5.0...develop)

### ✨ Novidades

- [x] **Versão para navegador** — joga em [games.ricasolucoes.com.br/jogar/volta](https://games.ricasolucoes.com.br/jogar/volta/), sem instalar, com toque, mouse ou teclado. O progresso fica no navegador

### 🔧 Técnico

**Build web:** `tools/ci/build_web.sh` exporta o mesmo projeto do celular, sem threads, já com os arquivos `.gz`. O download inicial é de 15,2 MB.

---

## [v0.5.0 (2026-12-24)](https://github.com/ricagames-studio/volta/compare/v0.4.1...v0.5.0)

### ✨ Novidades

- [x] **Campo em tela cheia com câmera que segue o jogador** — a partida deixa de mostrar o mapa inteiro espremido. Território com volume, borda viva e um padrão por jogador; rastro luminoso que pulsa mais conforme cresce; captura que avança do ponto de fechamento; estilhaços e ondas nos cortes
- [x] **HUD da partida** — território, posição e tempo restante, a divisão do campo entre todos, risco ao vivo junto do Runner, power-up ativo com o tempo que resta e seta quando um rival fora da tela se aproxima do seu rastro
- [x] **Som** — 28 efeitos e uma trilha em seis camadas que acompanha a partida: entra ritmo ao sair do território, tensão com o rastro longo, e muda nos 30 segundos finais. Tudo sintetizado pelo próprio projeto
- [x] **Cinco modos** — Clássico, Contra o tempo, Sobrevivência, Dominação e Sem fim, escolhidos no menu. Antes só o Clássico abria
- [x] **Primeira partida que ensina** — quem abre o jogo pela primeira vez cai direto numa partida fácil. Ela espera o primeiro gesto, mostra como fazê-lo e aponta para onde ir a cada dica
- [x] **Resultado de verdade** — classificação, pontuação, recorde por modo e nível, com "Jogar de novo" em um toque
- [x] **Progresso gravado** — XP, nível, Sparks, recordes e estatísticas ficam no aparelho
- [x] **Configurações** — controle, música, efeitos, vibração, tremor e clarões, cores (com opção para daltonismo), gráficos e idioma, no menu e na pausa
- [x] **Bônus de jogada** — captura dupla, tripla e gigante, por um triz, risco alto e outros, com os valores de `balance.md §6`
- [x] **Inglês e português** — a interface sai em pt_BR (padrão quando o aparelho está em português) e en (alternativa para os demais idiomas)
- [x] **Tela Sobre** — versão, política de privacidade e licenças, em Configurações

### 🎨 Melhorias

- [x] **Movimento que se vê** — esteira curta atrás de cada corpo, seta que mostra para onde você vai e luz no piso que acompanha o jogador
- [x] **Rastro na cor do dono** — antes todo rastro clareava até quase branco. Território e malha do piso ficaram mais discretos para corpo e rastro aparecerem primeiro
- [x] **Campo com altura** — lateral iluminada e fundo distante além da parede, no lugar da faixa preta
- [x] **Rivais que jogam** — cada bot planeja a volta, calcula se dá tempo de voltar antes de ser cortado e só intercepta quando alcança
- [x] **Menu com uma partida ao vivo ao fundo** — já em andamento, centrada no espaço que o menu deixa livre
- [x] **Marca nova** — o O de VOLTA é um rastro prestes a fechar; na abertura ele se desenha
- [x] **Telas em paisagem e tablet** — texto e botões têm o mesmo tamanho com o aparelho em pé ou deitado; no menu deitado as ações ficam à direita
- [x] **Pontuação e níveis na escala do documento** — uma partida clássica fecha entre 12 e 25 mil pontos (eram cerca de 60 mil); colocação e cortes voltam a pesar, e os níveis altos levam mais de uma partida
- [x] **Transição entre telas e botões que cedem ao toque**
- [x] **Ações sempre à vista** — em Modos, Configurações e Resultado, voltar e continuar não dependem mais de rolar a tela; deitado, ficam numa coluna à direita
- [x] **Fonte própria** — Saira (licença OFL); antes o Android caía na fonte padrão do motor
- [x] **Direcional visível** — aparece onde o dedo toca e acompanha o arraste; o esquema escolhido fica gravado
- [x] **Resposta mais rápida ao deslizar** — o gesto mínimo cai de 3 para 2,2 mm

### 🐛 Correções

- [x] **Corredor escondido atrás da barra** — perto da parede de cima a câmera parava cedo demais, e a altura da barra ignorava o recorte da câmera frontal
- [x] **Rastro sumia sozinho** — tremer o dedo na divisa entre duas células contava como bater no próprio rastro (R3.4)
- [x] **Morte dupla no corte de perto** — quem entra na ponta do rastro do rival corta e sobrevive; antes os dois podiam morrer (R5.4)
- [x] **Corpos atravessados e travados de frente** — a colisão acompanha o tamanho do desenho, e os dois escorregam para lados opostos (R5.3)
- [x] **Rivais cruzavam o próprio rastro** — agora contornam; eram 69 rastros perdidos por partida, são 7
- [x] **Captura vazava com escudo ou Arc Guard** — um rival que atravessa o rastro protegido não abre mais um furo na volta (R4.2)
- [x] **Território quase preto na web e em Android sem Vulkan** — as cores da partida agora saem iguais nos dois renderizadores
- [x] **Memória crescia durante a partida** — o número do risco e os ganhos criavam um conjunto novo de letras a cada tamanho; agora usam um só
- [x] **Gráficos não mudava a resolução nem o serrilhado** — a opção agora chega à tela da partida
- [x] **Sensibilidade do deslizar mudava com a resolução da tela** — o gesto mínimo agora mede o mesmo no dedo em qualquer aparelho
- [x] **Risco em cima do corpo em paisagem** — a folga acompanha o tamanho do corpo na tela; ganho abaixo de 0,1 % não vira mais "+0,0%"
- [x] **Rastro perdido não custava nada** — agora tira 40 % da velocidade por 1,2 s e zera o Surge (R6.3)
- [x] **Parede apagava o rastro sem parar** — conta só o contato, e bater de frente desliza em vez de travar (R6.2)
- [x] **Bot renascido corria para a casa antiga** — a casa muda junto com o ponto onde ele renasce
- [x] **Reação dos bots piorava com mais bots na partida** — o relógio de cada um anda em todo tick
- [x] **Botão de voltar do Android** — pausa a partida; antes o aplicativo também recebia o aviso por outro caminho e fechava. Um toque que chega duas vezes conta como um: a partida pausava e retomava no mesmo instante
- [x] **Voltar de uma ligação com o jogo pausado** — a partida continua pausada até você retomar
- [x] **Ícone cortado na tela inicial** — o anel da marca agora cabe na máscara redonda do Android
- [x] **Tema cinza** — piso neutro e borda do campo menos clara que o jogador

### 🔧 Técnico

**Palco 3D:** `src/presentation/arena3d/`, descrito em `docs/architecture/3d-presentation-prototype.md`. O território é um quad com shader e uma textura de um texel por célula; antes cada captura recriava um cubo por célula.

**Modos como dado:** `MatchRules.rules` lista scripts `ModeRule`; números em `modes.tres`, `bonuses.tres` e `progression.tres`.

**Ferramentas:** `tools/dev/match_sim.gd` (partidas reais sem janela), `playtest.gd` (joga e fotografa), `check_scripts.gd` (compila tudo num processo) e `launch.gd`. Os gates de CI passaram a usar uma passada de `awk`: `validate-repo.sh` foi de 342 s para 12 s na mesma máquina.

**Publicação:** `build_android.sh release` gera o AAB assinado, com a chave fora do repositório, e `check_release_build.sh` confere o pacote pronto (conteúdo, permissões, versão, assinatura e tamanho). Ficha em `fastlane/metadata/android/`, em pt-BR e en-US.

**Documentos corrigidos:** a política de privacidade declarava telemetria e conta que não existem, a ficha anunciava multijogador, e sete relatórios em `docs/reports/` afirmavam testes, aprovações e números sem registro.

**Traduções:** `apps/mobile/resources/i18n/` (`en.csv` e `pt_BR.csv`), registradas em `internationalization/locale/translations`. Idiomas suportados e fallback em `jogos/i18n/*` (`project.godot`), pelo `LocaleManager` de `addons/jogos_core/i18n`.

---

## [v0.4.1 (2026-09-30)](https://github.com/ricagames-studio/volta/compare/v0.4.0...v0.4.1)

### 🎨 Melhorias

- [x] **Arte de terceiros fora do repositório** — 1.068 arquivos do SuperTux (`assets/characters` e `assets/tiles`) saíram do volta. Nada no código os referenciava, não constavam no `CREDITS.md` e a direção de arte proíbe assets derivados de outro jogo. Pertencem à biblioteca compartilhada de assets (`Jogos/Assets/`, usada por todos os jogos): conferido por hash, os 1.068 já existem lá. O volta fica só com a arte própria, feita no Blender

### 🔧 Técnico

**Caches `.import` locais:** 534 arquivos gerados pelo Godot (ignorados pelo git) ficam nas pastas antigas até alguém limpá-los; o Godot os descarta sozinho.

---

## [v0.4.0 (2026-09-29)](https://github.com/ricagames-studio/volta/compare/v0.3.0...v0.4.0)

### ✨ Novidades

- [x] **Os seis power-ups do documento** — Arc Guard (4,0 s; células do Arc com mais de 1,5 s ficam incortáveis, a ponta continua vulnerável), Pulse (5,0 s; marcadores na borda do campo para cada Runner e cada Arc aberto), Amplify (o próximo Seal vale +75 % de pontos, teto de 12 s, nunca mais área) e Drag Field (6,0 s, raio de 6 células, −35 % de velocidade para todos que entram, inclusive quem o soltou; não ocupa o slot de efeito). Todos os números em `powerups.tres`
- [x] **Aviso de spawn** — o orbe pisca 1,5 s antes de poder ser coletado (power-ups.md, regra 3); o valor entrou em `balance.md §9`
- [x] **Surge** — Seals e Breaks em sequência sobem um nível de multiplicador (+15 % por nível, teto 1,90×), com janelas de 8 s (Seal) e 10 s (Break) e queda de um nível a cada 8 s parado. Antes o `SurgeService` nunca era instanciado e usava números próprios
- [x] **Mais quatro modelos do Blender** — `item_arc_guard`, `item_pulse`, `item_amplify` e `item_drag_field` (21 modelos no total); cada power-up tem silhueta própria
- [x] **Bônus de Seal composto** — Surge × Amplify × Final Push num único multiplicador de pontos

### 🎨 Melhorias

- [x] **Quem tem o efeito se vê de longe** — casca translúcida no Bulwark (cor do jogador) e no Amplify (dourada), corpo alongado no Overdrive, rastro branco com Arc Guard ativo

### 🔧 Técnico

**`PowerUpVisuals`:** toda a apresentação de power-ups saiu do `Arena3DView` para uma classe própria. `ArcTracker` ganhou idade por célula e um `guard` opcional; `StatBlock` ganhou `zone_multiplier` (Drag Field), separado do `speed_multiplier` do Overdrive. `Arena.spawn_position()` saiu do `MatchDirector`.

**Ainda de fora:** ícone de power-up ativo na HUD e som próprio de cada efeito; o Pulse mostra a borda do campo, não a borda da tela.

---

## [v0.3.0 (2026-09-29)](https://github.com/ricagames-studio/volta/compare/v0.2.0...v0.3.0)

### ✨ Novidades

- [x] **Power-ups Bulwark e Overdrive na partida** — antes o sistema inteiro era código morto. Agora orbes nascem de 18 em 18 s (no máximo 3, nunca a menos de 10 células de um Runner, sorteio com semente para manter o determinismo), o Runner coleta ao tocar, e o efeito vale: Bulwark absorve **um** Break e não protege de Squeeze; Overdrive dá +45 % de velocidade sem mexer no giro, por 3,0 s. Números em `packages/shared/config/balance/powerups.tres`; Domination não tem power-ups
- [x] **Respawn** — o passo 7 do `step()` era só um comentário. Runner eliminado renasce após 1,5 s (3,0 s no Time Attack; Survival não renasce) no ponto de largada mais distante dos vivos, evitando Claim alheio (R8.4, E10)
- [x] **Pontuação** — `ScoreService` nunca era instanciado e usava números próprios (10/15/500). Agora usa o `ScoreBalance`: célula 4 (roubada ×1,6), risco de 1,0× a 2,5× pelo comprimento do Arc, Final Push ×1,25, Break 600 + 300 por Break encadeado (teto de 5 degraus), 5 pontos por segundo vivo. A classificação de fim de partida passa a desempatar por pontos
- [x] **Orbes e efeitos na arena 3D** — orbes verdes com forma própria (cristal para Bulwark, setas para Overdrive), casca translúcida no Runner com escudo e corpo alongado no Overdrive

### 🐛 Correções

- [x] **Overdrive não mudava a velocidade** — `StatBlock.get_speed()` ignorava `speed_multiplier`

### 🔧 Técnico

**Extrações por causa da regra dos 600 linhas:** `MatchDirector` chegou a 755 linhas; saíram `RespawnPlanner`, `MatchPowerUps`, `MatchEndRules`, `RemoteRoster`, `WorldSnapshot` e `ArenaDefinition.blocked_cells()`. A API pública do diretor não mudou.

**Fora desta versão:** Surge (janelas de cadeia de Seal e Break) segue sem ligação; Arc Guard, Pulse, Amplify e Drag Field não existem como efeito; falta o aviso de spawn do orbe (pisca antes de existir). Os arquivos de terceiros do SuperTux em `assets/characters` e `assets/tiles` (1.068 arquivos, nenhuma referência no código, fora do `CREDITS.md` e contra a direção de arte) aguardam decisão de remoção.

---

## [v0.2.0 (2026-09-29)](https://github.com/ricagames-studio/volta/compare/v0.1.2...v0.2.0)

### ✨ Novidades

- [x] **Modelos 3D feitos no Blender** — 17 GLB gerados por `tools/art/build_models.py` (6 Runners, 4 itens, 7 peças de cenário), até 540 triângulos cada, com proveniência `.prompt.md` ao lado. Cada Runner tem silhueta própria (esfera, losango, triângulo, quadrado, hexágono, estrela), porque cor sozinha não distingue jogadores daltônicos
- [x] **Arena 3D com peças de cenário** — pylons de canto, pontos de largada, obstáculos e campos de perigo (na cor `danger` da paleta) saem da `ArenaDefinition`; `ArtModels` recolore por nome de superfície e cai na primitiva se o GLB faltar
- [x] **O design system chega na tela** — `ThemeService` nunca era instanciado e `StyleKit` nunca era chamado: o sistema inteiro era código morto, e cada tela pintava o próprio hex. Agora o `Bootstrap` registra o serviço `theme`, a `ScreenStack` injeta a paleta em cada `Screen` antes de `on_pushed()` e o composition root a entrega à apresentação. `VButton` e `VCard` deixaram de ser esqueleto: três variantes, estados que se leem na caixa e não na cor do rótulo, e a caixa saindo do `StyleKit`
- [x] **Menu principal no enquadramento do canvas** — marca ancorada no terço de cima e **JOGAR** como o maior alvo da tela, na metade de baixo, que é a zona do polegar. Antes era um `CenterContainer` com tudo empilhado no centro morto, o maior alvo fora do alcance confortável e metade da tela vazia em cima e embaixo

### 🎨 Melhorias

- [x] **Uma cor por Runner, em todas as camadas** — o jogador aparecia em quatro tons na mesma tela: `#00e5ff` no tema, `#2dd4bf` no território e na moldura da HUD, `#65f4df` no corpo e no Arc. `TerritoryView`, `RunnerView`, `ArcRenderer` e `MatchFieldRenderer` tinham cada um a sua lista local; agora os quatro pedem `player_color(id)` ao tema
- [x] **Margem lateral da HUD nos 24 dp do design system** — a faixa usava 48 unidades da viewport, que dão 17,3 dp, e o rótulo "RIVAIS" ficava colado na lateral

### 🐛 Correções

- [x] **A partida nunca terminava** — `check_end_conditions()` não tinha chamador: nem tempo esgotado, nem meta de domínio, nem a morte do jogador encerravam a partida. Agora roda a cada tick, com tempo e meta lidos do `MatchRules` do modo. Modos sem limite (`time_limit_sec = 0`, `domination_target = 0`) não encerram sozinhos. Enquanto o respawn não existe, o jogador eliminado encerra a partida (vence quem lidera em Claim, R7.2)
- [x] **Metas de domínio fora do `balance.md`** — Classic estava em 50 % (o documento manda 60 %) e Time Attack tinha meta que o documento não prevê
- [x] **`MatchDirector` não compilava** — o merge de um stash deixou `signal runner_spawned` declarado duas vezes; 12 testes falhavam por isso
- [x] **A HUD da partida nascia no meio da tela** — `_hud_header_top()` lia `DisplayServer.get_display_safe_area()` cru. Esse retângulo engana de duas formas: vem em pixels do sistema, e a UI vive na viewport base de 1080 × 1920; e em desktop não descreve a janela, devolve a **área de trabalho em coordenadas de tela** — num Mac com dois monitores, `[P: (2940, 1292), S: (5120, 2100)]`. Os 1292 viravam "altura do notch": a faixa de cabeçalho nascia a 58% da altura, por cima do campo, e o campo encolhia para metade da tela. O recorte agora passa por `SafeArea`, que converte para unidades da viewport e devolve zero quando o retângulo não cabe na janela
- [x] **A abertura é do jogo, não do Godot** — o logo da engine aparecia por dois caminhos. A engine desenha o próprio logo quando `application/boot_splash/image` está vazio, em toda plataforma, inclusive rodando pelo editor. E no Android 12+ a abertura é do sistema, montada com recursos que vêm dentro do modelo de exportação: o exportador troca o ícone sozinho, deduzindo do ícone do projeto, mas o fundo não tem dedução — sem `launcher_icons/adaptive_background_432x432` no preset ele fica no azul do Godot (`#32516B`), que é o que o modelo traz, e o mesmo recurso é o fundo do ícone adaptativo no launcher. As duas telas passam a sair da mesma composição, gerada do próprio ícone do jogo com a marca da Rica Soluções embaixo, e a troca de uma para a outra não dá salto. A escala é medida: o sistema mostra só os 2/3 centrais mascarados num círculo, e o limiar que separa arte de fundo é relativo ao maior contraste do próprio ícone, senão a textura fraca do fundo conta como arte e o símbolo sai ocupando metade do círculo. Um teste cobra os dois fundos serem a mesma cor, o preset apontar os três recursos e a arte caber no círculo

### 🔧 Técnico

**Pendências achadas na revisão de mecânica (não corrigidas nesta versão):** o sistema de power-ups é código morto (nada o instancia) e diverge da spec — Overdrive 8 s/+50 % no código contra 3,0 s/+45 % em `balance.md`; respawn (R7/E10) não existe; `ScoreService` nunca é instanciado; os itens 3D ainda não são colocados na partida. Os inimigos 2D do SuperTux em `assets/characters` seguem em uso e não foram refeitos.

**Design system ligado (2026-09-09):** três verificações novas na esteira. `tools/ci/lint_design_tokens.sh` recusa `Color("…")` e `Color(r, g, b)` fora de `ui/design_system/tokens/` e cobra as duas ligações que faziam o sistema existir de verdade — o `Bootstrap` registrando `theme` e a `ScreenStack` injetando; um `Color` que carrega dado e não cor passa marcado com `color-data:`. `tests/unit/test_design_tokens_reach_the_field.gd` tranca a injeção e a cor única por Runner; `tests/unit/test_safe_area.gd` tranca o recorte seguro. E `apps/mobile/tools/dev/shot.gd` captura o jogo rodando de verdade: foi a captura, não o teste, que mostrou a HUD no meio da tela, o rótulo branco sobre ciano no botão preenchido (1,9:1, porque `font_focus_color` é um estado à parte e cai no branco padrão) e o título com keyline de adesivo.

---

## [v0.1.0] - 2026-08-26(https://github.com/ricagames-studio/volta/compare/main...develop)

### ✨ Novidades

- [x] **Master Repository** — estrutura monorepo completa (`apps/`, `services/`, `packages/`, `assets/`, `tools/`, `tests/`, `docs/`, `.gsd/`)
- [x] **Documentação fundacional** — 63 documentos cobrindo produto, design, gameplay, arquitetura, UI, arte, áudio, testes, performance, backend e deploy
- [x] **Sistema GSD** — plano mestre, 26 fases planejadas, 245 tarefas executáveis, dependências, quality gates e riscos
- [x] **14 ADRs** — engine, representação de território, save, backend, networking, input, auto-colisão, bots, UI, analytics, temas, branching

### 🔧 Técnico

**Planejamento:** nenhuma decisão arquitetural fundamental permanece em aberto. Fases são executáveis por comando (`Execute GSD 01`).

**Implementação:** não iniciada. Primeiro código de projeto entra em GSD 01.
