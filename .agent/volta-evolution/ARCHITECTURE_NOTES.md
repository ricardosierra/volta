# Notas de arquitetura

## O que o VOLTA é hoje (conferido em 2026-12-22)

- Godot 4.7.2, GDScript tipado. **Não há Rust no repositório** (nenhum `Cargo.toml`, nenhuma
  `.gdextension`). `cargo test`, `fmt` e `clippy` não se aplicam.
- Motor local: `/Users/sierra/Dev/Jogos/godot-4.7.2/Godot.app/Contents/MacOS/Godot`.
- Simulação (`territory/`, `runner/`, `ai/`, `gameplay/`) sem nó visual, 60 Hz, determinística.
- Apresentação da partida: `presentation/arena_3d_view.gd` (3D). As views 2D antigas
  (`ArenaView`, `TerritoryView`, `RunnerView`, `ArcRenderer`, `GameCamera`) eram criadas e
  escondidas: custavam CPU e não apareciam.
- Serviços compartilhados em `addons/jogos_core`: `AudioManager` (buses, vozes, música),
  `AppSettings` (volume, háptico, movimento reduzido, idioma), `JogosHaptics`, `JogosQuality`.
  Usar estes antes de criar outro.

## Regras que travam mudança

- `CLAUDE.md` do repo: tipagem em tudo, arquivo até 600 linhas, função até 50, número de
  gameplay só em `.tres` (`packages/shared/config` e a cópia em `apps/mobile/resources/config`,
  que o `validate-repo.sh` compara byte a byte), cor só via `ThemePalette`, texto só por chave
  nos dois CSV de `resources/i18n`.
- `territory/`, `runner/`, `ai/` e `gameplay/` não importam `presentation/` nem `ui/`.
- Commit com pathspec: `git commit -m "..." -- <arquivos>`. Nunca push sem pedido.

## Ferramentas criadas aqui

| Ferramenta | Para quê |
|---|---|
| `tools/dev/launch.gd` | carrega uma ferramenta depois dos autoloads |
| `tools/dev/match_sim.gd` | partidas reais sem janela; métricas de balanceamento e tick |

## Máquina

Em 2026-12-22 a carga média passou de 120 a 220 com 10 núcleos (outras sessões compilando).
Um processo novo recebia cerca de 1/16 de núcleo. Tempo de tick medido nessas condições usa
mediana; FPS medido nessas condições não vale como resultado.
