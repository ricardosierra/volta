# Backlog

## Alta
- [ ] Achar os quadros de 45 a 110 ms (`bin/perf.sh`, `PERF_OFF=hud|palco|avisos`).
- [ ] Instalar o APK num aparelho: FPS, toque, Voltar, recorte da tela, som e vibração.
- [x] Pontuação e XP inflados (ciclo 13): média simulada 53 mil → 17 mil; curva 70 × n^1,8.
- [ ] Save antigo cai de nível com a curva nova (só há saves de desenvolvimento).
- [ ] Onboarding promete repetir a introdução em Ajustes; o botão não existe.
- [ ] Dominação não chega a 50 % entre bots (líder com ~14 %); ver com gente jogando.
- [x] Em paisagem, risco/Surge encostavam no corpo do Runner (ciclo 10).
- [x] Em paisagem, textos e botões ficavam minúsculos (ciclo 11, `CanvasFit`).
- [x] (ciclo 12) Em paisagem, Modos, Ajustes e Resultado eram uma coluna só e exigem rolagem.
- [ ] `assets/brand/volta_app_icon.png` tem os quatro cantos brancos; ícone e abertura do sistema não usam a marca nova.
- [ ] Caído, o jogador não vê quanto falta para voltar.
- [ ] Capturas de 1 a 5 células ainda frequentes nos bots (`tools/dev/bot_trace.gd`).
- [x] Telas conferidas em 540×960, 540×1170, 768×1024, 800×1280, 1170×540 e 1720×720 (ciclos 11 a 15).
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

## Decidido pelo usuário em 2026-12-22
- [x] Stubs e views 2D sem uso apagados (18 arquivos e os testes que só cobriam essas classes).
- [x] Sem Rust por enquanto: seguir em GDScript.
- Foco dos próximos ciclos: UX, UI e aparência, sempre com imagem de antes e depois.
