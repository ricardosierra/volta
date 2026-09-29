# Release Notes

---

## [Futuro](https://github.com/ricardosierra/volta)

- [ ] Multiplayer online autoritativo (GSD 17)
- [ ] Temporadas e eventos ao vivo (GSD 25)
- [ ] Season pass cosmético (GSD 25)
- [ ] Arenas com modificadores dinâmicos: Moving Walls, Portal Arena (GSD 13)

## [Unreleased](https://github.com/ricardosierra/volta/compare/v0.2.0...develop)

---

## [v0.2.0 (2026-09-29)](https://github.com/ricardosierra/volta/compare/v0.1.2...v0.2.0)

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

## [v0.1.0] - 2026-08-26(https://github.com/ricardosierra/volta/compare/main...develop)

### ✨ Novidades

- [x] **Master Repository** — estrutura monorepo completa (`apps/`, `services/`, `packages/`, `assets/`, `tools/`, `tests/`, `docs/`, `.gsd/`)
- [x] **Documentação fundacional** — 63 documentos cobrindo produto, design, gameplay, arquitetura, UI, arte, áudio, testes, performance, backend e deploy
- [x] **Sistema GSD** — plano mestre, 26 fases planejadas, 245 tarefas executáveis, dependências, quality gates e riscos
- [x] **14 ADRs** — engine, representação de território, save, backend, networking, input, auto-colisão, bots, UI, analytics, temas, branching

### 🔧 Técnico

**Planejamento:** nenhuma decisão arquitetural fundamental permanece em aberto. Fases são executáveis por comando (`Execute GSD 01`).

**Implementação:** não iniciada. Primeiro código de projeto entra em GSD 01.
