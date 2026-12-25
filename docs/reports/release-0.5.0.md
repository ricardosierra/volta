# v0.5.0: estado para publicação

Preparada em 2026-12-24. Primeira versão pensada para a Google Play. Só entra aqui o que foi
verificado; o resto está em "Falta".

## Falta

| # | Item | Quem |
|---|---|---|
| 1 | Publicar `master` no GitHub: o link da política ainda abre o texto antigo, que declara telemetria | dono do projeto |
| 2 | Jogar num aparelho de verdade. Quatro defeitos graves da fase 2 passaram nos testes e só apareceram no aparelho | dono do projeto |
| 3 | Dar acesso ao app para a conta de serviço no Play Console, se o envio for automático: a consulta de 2026-12-24 devolveu 403 | dono do projeto |
| 4 | Conferir se algum pacote já foi enviado com outra chave. A chave de envio foi criada em 2026-12-24 | dono do projeto |
| 5 | Preencher o console com [`google-play.md`](../store/google-play.md) e abrir o teste interno | dono do projeto |
| 6 | Busca de marca do nome "VOLTA" (RISK-012), antes da produção | dono do projeto |
| 7 | Guardar cópia da chave de envio e da senha fora desta máquina | dono do projeto |

## Verificado em 2026-12-24

| Item | Resultado |
|---|---|
| Testes | 385 de 385 (236 de unidade, 111 de jogo, 38 de integração); `validate-repo.sh` e `lint.sh` limpos |
| Pacote | `dist/android/volta.aab`, 31 MB, assinado, código 500, só a permissão `VIBRATE`; `check_release_build.sh` sem falhas. SHA-256 `0780be13…af81c2cc` |
| Android 16 (emulador, OpenGL) | instala, abre, menu, partida, toque, botão Voltar pausa e retoma, e volta do segundo plano no mesmo processo |
| Ficha | textos dentro do limite, 6 capturas de 1080 × 1920 por idioma, ícone e destaque |

**Achados no emulador e corrigidos:**

- Perto da parede de cima, o corredor ficava escondido atrás da barra da partida
  (`test_camera_keeps_player_visible.gd`).
- O botão Voltar pausava e retomava a partida no mesmo instante (`test_back_button_once.gd`).

**Não verificado:** aparelho físico, Vulkan em Android (o emulador não consegue exibir), FPS e tempo
de abertura. No emulador, com a máquina sobrecarregada, a primeira tela demorou mais de um minuto por
causa da compilação de shaders. Olhar isso primeiro no aparelho.

## Limites conhecidos

A jogabilidade e a interface ainda estão abaixo do que o projeto quer. O diagnóstico medido e a
ordem de correção estão em [`improvement-plan.md`](../product/improvement-plan.md). O mais visível
para quem baixar: no modo Dominação, a meta de metade do campo não foi atingida em nenhuma das 4
partidas simuladas, e todas acabaram pelo tempo.

Por isso a recomendação é ficar no teste interno ou fechado até as fases 39 e 40, e só então ir para
produção.
