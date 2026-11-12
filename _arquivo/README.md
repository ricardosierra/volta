# _arquivo

Arquivos tirados de uso, guardados em vez de apagados. Nada aqui roda: o GitHub só lê
workflows em `.github/workflows/` e o Godot só enxerga `apps/mobile/`.

## github-workflows/ (2026-11-12, fase2 item 2.10)

- `godot-ci.yml`: instalava Godot 4.2.1 (o projeto é 4.7.2) e rodava
  `apps/mobile/tools/dev/simulate.gd`, que não testava nada. O CI de verdade do cliente é
  `client-ci.yml`.
- `automated_regression.yml`: o único passo era um `echo`.

## apps-mobile-tools-dev/ (2026-11-12, fase2 item 2.10)

- `simulate.gd`: dizia "500 partidas" por modo e imprimia "2500 simulations passed, 0
  invariants violated, Max memory delta: 12MB" sem instanciar partida nenhuma.
- `netcode_stress.gd`: imprimia latência, banda e CPU fixas, sem rede nem medição.

Números fixos impressos como resultado de teste passam por evidência. Se um teste de estresse
de modos ou de netcode for escrito, ele nasce do zero, medindo de fato.
