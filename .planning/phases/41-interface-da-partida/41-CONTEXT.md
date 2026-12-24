# Phase 41: Interface da Partida e do Resultado - Context

**Gathered:** 2026-12-24
**Status:** Ready for planning
**Depends on:** Phase 39, Phase 40
**Requirements:** UX-01, UX-02
**Diagnóstico:** `docs/product/improvement-plan.md`

## Objetivo
Quem olha a tela por um segundo sabe quanto tem, em que lugar está e o que acabou de acontecer.

## Problemas atacados
7 a 10 de `docs/product/improvement-plan.md`.

## Tarefas
1. **Barra do topo.** Território como número principal. Posição com o corredor logo à frente e a diferença ("2º, faltam 1,4 %"). A barra colorida ganha legenda ou sai. Até 5 elementos (Pilar 3).
2. **Um canal de avisos.** Fila com prioridade: queda, corte, final da partida, bônus. Faixa fixa logo abaixo da barra, com fundo do tema para ler sobre qualquer território. Hoje o texto fica solto no campo.
3. **Ganho de território.** "+2,1 %" perto da captura e somado no número do topo, para ligar causa e efeito. Ganhos abaixo de 0,5 % só movem o número, sem texto.
4. **Risco.** O multiplicador e os quadradinhos acima do corredor são dois medidores para uma ideia. Ficar com um.
5. **Resultado.** Ordem: colocação, o que decidiu ("Você perdeu 6,2 % na última queda"), recorde, nível. Pontos perdem destaque. "Jogar de novo" continua o maior botão.
6. **Rivais com nome.** Um nome curto por arquétipo, igual na partida e no resultado. Nomes próprios do jogo, sem parecer jogador humano: a loja proíbe insinuar que há gente do outro lado.
7. **Escolha de modo.** Sugerir o próximo modo a quem só jogou o Clássico, sem travar nenhum.

## Regras
Reaproveitar `MenuPanel`, `VButton`, `StyleKit` e as cores de `ThemePalette`. Sem brilho decorativo, sem etiqueta em pílula, sem cartão dentro de cartão. Texto só por chave de tradução.

## Fora do escopo
Telas de perfil, desafios e aparências (fase 42).

## Critérios de sucesso
1. Quatro de cinco pessoas explicam corretamente cada elemento da barra do topo sem ajuda.
2. Nunca há dois textos de aviso ao mesmo tempo, e nenhum cobre o corredor ou a ponta do rastro.
3. O resultado mostra o que mais pesou na colocação e uma ação sugerida para a próxima partida.
4. Capturas antes e depois em 16:9, 20:9 e tablet, nos dois idiomas e nos três temas.
