class_name PowerUpBalance
extends Resource

## Contrato tipado dos power-ups (docs/design/balance.md §9, docs/gameplay/power-ups.md).
## Os defaults abaixo SÃO os valores 🎯 do documento; o arquivo
## packages/shared/config/balance/powerups.tres os repete para ser ajustado como dado.

## Bulwark: dura até absorver 1 Break, com este teto.
@export_range(1.0, 30.0) var bulwark_max_sec: float = 10.0
@export_range(0.5, 10.0) var overdrive_sec: float = 3.0
## +45 % de velocidade; a taxa de giro NÃO muda (é o contra-jogo).
@export_range(0.0, 1.0) var overdrive_speed_bonus: float = 0.45
## 1 orbe a cada 18 s, no máximo 3 ao mesmo tempo.
@export_range(1.0, 120.0) var spawn_interval_sec: float = 18.0
@export_range(1, 8) var max_orbs: int = 3
## Nunca a menos de 10 células de um Runner (ou de outro orbe).
@export_range(1, 60) var spawn_min_distance_cells: int = 10
## Distância (em unidades da simulação) em que o Runner coleta o orbe.
@export_range(4.0, 120.0) var pickup_radius: float = 40.0
