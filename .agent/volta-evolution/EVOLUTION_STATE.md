# Estado da evolução do VOLTA

**Atualizado:** 2026-12-22 19:11 · **Ciclo:** 14 fechado; próximo é o 15 (temas e proporções), depois desempenho e Android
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

## Armadilhas descobertas

- Sem tela, a janela tem 64 × 64: conta que use pixel físico precisa tratar `headless`.
- A primeira partida só se prova com `tools/dev/first_match_shots.gd` (dedo sintético, HOME vazio).

- Três Godot abertos juntos com perfil novo travaram no boot (causa não provada; com cache quente,
  12 de 12 passaram). `shots.sh` aquece os perfis um a um e `play.sh` desiste em 100 s.
- `abs()` de coordenada no vértice interpola para constante: faça no fragmento.

- `MatchSession` já existe em `src/server/`. A sessão local chama-se `PlaySession`.
- Script em `--script` compila antes dos autoloads: ferramenta que usa classe do jogo entra por
  `tools/dev/launch.gd`.
- `class_name` novo só é visto depois de `--import`.
- `sed` do macOS não entende `\b`; use `perl -pi -e`.
- Capturas e testes devem rodar com `HOME` descartável, senão gravam no save de desenvolvimento.
- `git reset` é proibido em qualquer forma. Commit só com pathspec.
