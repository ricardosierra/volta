# Protótipo 3D do Volta

## Como o Godot funciona neste projeto

Godot organiza o jogo em uma árvore de `Node`s. Uma cena (`.tscn`) é uma árvore salva que
pode ser instanciada, e um script GDScript adiciona comportamento a um nó. O motor chama
`_ready()` quando o nó entra na árvore, `_process(delta)` a cada frame renderizado e
`_physics_process(delta)` na cadência física.

O Volta separa essas responsabilidades em duas camadas:

- `gameplay/`, `runner/`, `territory/` e `ai/` calculam a partida sem nós visuais;
- `presentation/` lê essa simulação e desenha a arena, os rastros e os jogadores;
- `ui/` vive num `CanvasLayer`, portanto a HUD permanece nítida por cima do mundo.

Em Godot 3D, `Node3D` é a raiz espacial, `MeshInstance3D` desenha uma malha, `Camera3D`
define o ponto de vista, `DirectionalLight3D` ilumina e `WorldEnvironment` controla o
ambiente. O protótipo usa esses nós criados em código para manter o campo sincronizado com
a partida real.

## O que foi feito

`Arena3DView` cria uma arena portrait com piso escuro, grade, aro emissivo, marca central,
pods dos runners e rastros neon. A posição `Vector2` da simulação é projetada no plano XZ;
o piloto sobe e pulsa levemente para ganhar leitura e sensação de vida. O território usa
`MultiMeshInstance3D`, agrupado por dono, para que milhares de células não virem milhares de
nós individuais.

O protótipo é híbrido de propósito: a regra do jogo não foi reescrita em 3D. Movimento,
colisão, captura e IA continuam sendo a fonte de verdade já testada. Isso permite iterar
arte, câmera, materiais e escala sem introduzir divergência entre a partida jogada e a
partida validada pelos testes.

## Como deixar o Volta ainda mais bonito

1. Substituir os pods procedurais por uma cena de personagem low-poly com silhuetas distintas.
2. Trocar o rastro linear por uma fita com shader emissivo e partículas na ponta.
3. Adicionar variações de arena com biomas, obstáculos e uma paleta por tema.
4. Animar a captura com uma onda radial, faíscas e um breve impacto de câmera.
5. Usar LOD e instancing para preservar o orçamento mobile; o `MultiMesh` já prepara a base.
6. Criar uma opção de qualidade que reduza sombras, brilho e densidade de grade em aparelhos
   mais modestos.

## Como testar

Abra `apps/mobile` no Godot 4.x e execute a cena principal. Toque em jogar, movimente o
runner e feche um loop: os pods devem acompanhar os runners, o rastro deve aparecer fora
do território e as células capturadas devem surgir no plano 3D. A HUD continua funcional
porque permanece em `CanvasLayer`.
