# Backlog

## Alta
- [ ] Pontuação e XP inflados: ~68 mil pontos e ~2.400 XP por Classic, jogador salta de nível várias
      vezes por partida. Rever CELL_VALUE/score_per_xp com decisão de balanceamento.
- [ ] Dominação não chega a 50 % entre bots (líder com ~14 %); ver com gente jogando.
- [ ] Em paisagem, risco/Surge encostam no corpo do Runner; "Menu" do resultado só rolando.
- [ ] Capturas de 1 a 5 células ainda frequentes nos bots (`tools/dev/bot_trace.gd`).
- [ ] Conferir todas as telas em 1280×720, 1920×1080, ultrawide, tablet, 16:9 e 20:9.
- [ ] Balancear com `match_sim`: ocupação do campo, capturas por minuto, vitórias por arquétipo.
- [ ] Overload (E07: Arc acima de 1.200 células) com aviso; hoje só o shader reage.
- [ ] Ouvir a trilha e os efeitos; conferir níveis no alto-falante do telefone.
- [ ] CHANGELOG `[Unreleased]` e `.planning`/`.gsd` com o que mudou.

## Média
- [ ] Outras arenas: as posições em `archipelago/crossroads/halo/rift.tres` foram feitas para
      outro tamanho de campo.
- [ ] Skins e gasto de Sparks (o catálogo não carrega nada).
- [ ] Perfil com estatísticas (já são gravadas).
- [ ] Alto contraste e escala de interface.

## Decisão do Ricardo
- [ ] Apagar stubs sem uso: `presentation/audio/{sfx_service,ui_audio,adaptive_music}.gd`,
      `ui/hud/{hud,countdown_view,domination_bars,final_push_banner,bonus_popup,power_up_indicator}.gd`,
      `ui/screens/{match_field_renderer,settings_controls}.gd`, `ai/actions/collect_powerup.gd` e as
      views 2D (`arena_view`, `territory_view`, `runner_view*`, `arc_renderer`, `camera/game_camera`).
- [ ] Núcleo em Rust (decisão de 2026-10-15 para jogos desta pasta): medir o tick antes; a
      exportação Android com gdext ainda não foi provada.
