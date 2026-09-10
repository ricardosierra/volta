# Capturas de conferência

Geradas por [`apps/mobile/tools/dev/shot.gd`](../../../apps/mobile/tools/dev/shot.gd) com o
jogo rodando de verdade. A regra de enquadramento da pasta `Jogos` cobra prova visual antes
de dar qualquer tela por pronta: "deve estar bom" não vale.

```bash
godot --path apps/mobile --script tools/dev/shot.gd -- docs/qa/shots/menu_principal.png 100 540 1170
godot --path apps/mobile --script tools/dev/shot.gd -- docs/qa/shots/partida.png 240 540 1170 play
```

Janela de 540 × 1170 (20:9, a proporção mais comum em telefone). A resolução **lógica**
continua sendo a do projeto, 1080 × 1920 — trocá-la pela da janela encolheria pela metade o
espaço em que a UI foi desenhada e faria um `VBox` de 640 vazar pela lateral, um defeito da
captura e não do jogo.

| Arquivo | Tela | O que provar |
|---|---|---|
| `menu_principal.png` | menu | marca no terço de cima, JOGAR como maior alvo na metade de baixo, rótulo escuro sobre o acento |
| `partida.png` | partida | faixa de HUD no topo, campo ocupando a maior parte da altura, ações no rodapé |

O que estas capturas pegaram e nenhum teste pegava: a faixa de HUD nascendo a 58 % da altura
(recorte seguro em pixels de desktop), o rótulo branco sobre ciano no botão preenchido
(1,9:1, porque `font_focus_color` é um estado à parte) e o título com keyline de adesivo.
