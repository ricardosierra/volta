# Phase 40: Controle e Câmera - Context

**Gathered:** 2026-12-24
**Status:** Ready for planning
**Depends on:** Phase 39
**Requirements:** PLAY-03, PLAY-04
**Diagnóstico:** `docs/product/improvement-plan.md`

## Objetivo
O corredor vai para onde o dedo manda e a ameaça aparece no quadro antes de chegar.

## Problemas atacados
5 e 6 de `docs/product/improvement-plan.md`.

## Tarefas
1. **Medir a queda injusta.** Estender `match_sim.gd` ou `playtest.gd` para registrar, em cada queda do jogador, há quanto tempo o rival estava no quadro ou sinalizado. É o número que guia o resto.
2. **Enquadramento.** Hoje cabem cerca de 42 × 24 células. Testar afastar a câmera e olhar mais à frente (`lookahead`), medindo o tamanho do corredor na tela: ele não pode ficar abaixo de 28 dp.
3. **Aviso de ameaça.** A seta para rival fora da tela existe. Conferir se a pessoa entende e reage; se não, reforçar com som direcional e com o próprio rastro mudando de cor.
4. **Curva.** 540 °/s com o deslizar. Comparar com uma curva que aceita inversão rápida sem o corredor bater no próprio rastro: eram 69 rastros perdidos por partida no Clássico, entre bots, antes da correção de 2026-12-24; medir de novo.
5. **Configuração de sensibilidade.** Está em `docs/gameplay/controls.md` e não existe na tela de Configurações.
6. **Desempenho.** O medidor é `perf_probe.gd`. Em 2026-12-24 a simulação custou cerca de 1,7 ms de CPU por tick num Mac M5 (orçamento: 3 ms), com picos que não dá para atribuir ao jogo, porque a máquina estava disputada. Falta medir em aparelho.
7. **Tempo até a primeira partida.** No emulador com OpenGL, a compilação dos shaders segurou a tela de abertura por mais de um minuto. Medir a primeira abertura em aparelho com e sem Vulkan; se passar de 5 s, compilar os materiais aos poucos durante a abertura, com indicação de progresso.

## Fora do escopo
Remapear gestos, suporte a controle físico, jogar em paisagem no telefone.

## Critérios de sucesso
1. Latência medida com dedo humano em pelo menos um aparelho intermediário, com p95 abaixo de 50 ms.
2. Em 90 % das quedas do jogador, o rival esteve visível ou sinalizado por 0,7 s ou mais antes do corte.
3. Três pessoas testam os três controles e o padrão é escolhido pelo resultado, não por suposição.
4. 60 FPS estáveis num aparelho intermediário e 30 FPS ou mais num de entrada, registrados em `docs/performance/device-results.md`.
