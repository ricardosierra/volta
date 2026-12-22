# Apresentação 3D da partida

A simulação continua em `Vector2`, sem nó visual, a 60 Hz. O palco 3D só lê o `MatchDirector`.
Uma célula da grade vale uma unidade no mundo, nos dois eixos (`ArenaSpace`): a versão anterior
comprimia X e Z de forma diferente para caber o mapa inteiro, e andar de lado parecia mais
lento que subir.

## Peças (`src/presentation/arena3d/`)

| Classe | Faz | Custo por quadro |
|---|---|---|
| `Arena3DView` | cria as peças, liga os sinais da partida a elas | — |
| `TerritorySurface` | piso, grade e todos os Claims | 1 draw call; CPU só quando a grade muda |
| `MotionWake` | esteira curta de movimento, malha fixa dobrada no shader | 1 draw call por Runner; CPU escreve 12 pontos |
| `ArcRibbon` | o rastro de um Runner, em trechos instanciados | 1 draw call por Arc; escreve 1 trecho |
| `RunnerPod` | corpo, inclinação na curva, squash, anel no piso | interpolação entre ticks |
| `MatchCamera` | segue o jogador, zoom pelo Claim, tranco e tremor | — |
| `MatchFx` | estilhaços e ondas, trajetória inteira no shader | 2 draw calls; CPU só ao nascer |
| `ArenaSet` | luz, parede de energia, marcos e obstáculos | — |

## Território

A grade vira uma textura RGBA de um texel por célula: dono atual, dono anterior e o instante
da troca em 16 bits. O shader (`territory_3d.gdshader`) usa isso para três coisas:

- **Captura animada:** cada célula troca de dono no seu instante, então a cor avança do ponto
  de fechamento para fora (0,28 s) e o Claim de quem morreu se desfaz célula a célula (0,45 s).
- **Fronteira lisa:** cada pixel faz uma votação bilinear entre as 4 células vizinhas. A escada
  a 45° vira reta e a linha de borda sai da própria votação.
- **Volume:** a malha é um plano na altura do topo das lajes; se o raio da câmera não acha dono
  no topo, continua até o piso e, achando dono lá, desenha a parede. Nenhuma malha por célula.

São 8 leituras de textura por pixel no caso comum.

## Câmera

`CameraBalance.visible_cells_x` é a largura de campo com zoom 1,0. A distância sai da proporção
real da janela, então 16:9, 20:9 e tablet mostram a mesma quantidade de campo; em paisagem quem
limita é a altura. A HUD é translúcida e flutua: o campo ocupa a tela inteira.

## Preset e acessibilidade

`Arena3DView.apply_quality()` usa os degraus do `JogosQuality`: em `low` saem sombra, brilho e o
detalhe do shader (padrões e luz no piso), e caem os estilhaços. `apply_accessibility()` zera o
tremor e suaviza as ondas com "movimento reduzido".

## Conferir

```bash
godot --path apps/mobile --fixed-fps 30 --script tools/dev/launch.gd -- \
    tools/dev/playtest.gd /tmp/volta 540 1170 classic menu 8 seal_big pause
```
