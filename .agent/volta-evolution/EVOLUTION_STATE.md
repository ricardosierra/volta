# Estado da evolução do VOLTA

**Atualizado:** 2026-12-22 19:11 · **Ciclo:** 16 fechado; falta aparelho Android
**Base:** master `036c582` (v0.4.1). Ponto seguro commitado em master local; nada enviado.

## O que o jogo é

Arcade mobile em retrato: sair do próprio território desenhando um rastro (Arc), voltar para
fechar (Seal) e capturar; cortar o rastro do rival o elimina. Partida de 90 a 180 s.
Regras em `docs/gameplay/rules.md`, números em `docs/design/balance.md`.

## Situação em 2026-12-22 08:10

- 313 scripts compilam; GUT: 331 de unit+gameplay e 39 de integração verdes; `lint` e
  `validate-repo` verdes.
- Telas vistas em captura: menu, modos, ajustes, partida, pausa, queda e resultado, em 540×1170, e
  parte delas em 768×1024, 1280×720 e 1920×1080.
- Classic (bots no lugar do jogador), antes → agora: campo ocupado 14 % → 20 a 52 %; captura
  média 17 → 37 a 59 células; Backwash 204 → ~55; tick 8 ms de CPU → mediana de 0,2 a 0,7 ms.
- **Não feito:** ninguém jogou com o dedo, ninguém ouviu o áudio, nada rodou em aparelho,
  FPS e memória não foram medidos.

## Ciclos com imagem de antes e depois

| Ciclo | O quê | Imagem |
|---|---|---|
| 10 | partida: esteira, seta, rastro na cor do dono, malha discreta, campo com altura | `shots/c10_partida_antes_depois.png` |
| 11 | marca, abertura, menu, transições, escala em paisagem | `shots/c11_menu_antes_depois.png` |
| 12 | resultado, pausa, modos e ajustes com ações fixas; duas colunas em paisagem | `shots/c12_telas_antes_depois.png` |
| 13 | pontuação, bônus e curva de nível | `shots/c13_pontos_antes_depois.png` |
| 14 | primeira partida espera o gesto, guia até o alvo | `shots/c14_primeira_partida_antes_depois.png` |
| 15 | temas daltonismo e cinza, 16:9, 16:10, ultrawide; foco e Voltar | `shots/c15_proporcoes_antes_depois.png` |
| 16 | desempenho e APK (sem mudança visual; imagem compara a queda com o início da sessão) | `shots/c16_queda_antes_depois.png` |

## Desempenho medido no computador (1080 × 2036, 2026-12-22, carga 10 a 30)

- Draw calls: 41 a 46 no alto, até 40 no baixo (teto 120 e 40).
- Memória: crescia 16,7 MB em 15 s; agora 4,8 MB. Sem HUD, 2,7.
- Tick da simulação: mediana 0,5 a 0,7 ms; p99 5 a 7 ms, acima dos 3 ms do orçamento.
- **Em aberto:** quadros de 45 a 110 ms continuam, com HUD ou palco desligados. Um Godot vazio não
  engasga na mesma máquina. Causa não achada; repetir com a máquina livre e no aparelho.
- GPU: o motor devolve 0 no Metal. APK de debug arm64: 40,5 MB, exporta; **não foi instalado**.

## Armadilhas descobertas

- Mudou shader ou cor: capture também com `VOLTA_RENDERER=gl_compatibility` (web e Android sem
  Vulkan). Lá ninguém converte cor; use `color_space.gdshaderinc`. O piso ainda sai ~10/255 mais
  escuro que no mobile. Imagem: `shots/c17_compatibility_antes_depois.png`.

- Não anime `font_size`: cada corpo novo cria um atlas de letras. Corpo fixo e escala.

- Sem tela, a janela tem 64 × 64: conta que use pixel físico precisa tratar `headless`.
- A primeira partida só se prova com `tools/dev/first_match_shots.gd` (dedo sintético, HOME vazio).

- Captura em paralelo que "trava": o `SceneManager` do jogos_core pausa a árvore sem foco, e só
  uma janela tem foco. As ferramentas de captura desfazem essa pausa.
- `abs()` de coordenada no vértice interpola para constante: faça no fragmento.

- `MatchSession` já existe em `src/server/`. A sessão local chama-se `PlaySession`.
- Script em `--script` compila antes dos autoloads: ferramenta que usa classe do jogo entra por
  `tools/dev/launch.gd`.
- `class_name` novo só é visto depois de `--import`.
- `sed` do macOS não entende `\b`; use `perl -pi -e`.
- Capturas e testes devem rodar com `HOME` descartável, senão gravam no save de desenvolvimento.
- `git reset` é proibido em qualquer forma. Commit só com pathspec.
