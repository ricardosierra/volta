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
## Aviso de spawn: o orbe pisca antes de poder ser coletado (power-ups.md, regra 3).
@export_range(0.5, 5.0) var spawn_warning_sec: float = 1.5
## Arc Guard: dura 4,0 s; células do Arc com idade acima de 1,5 s ficam incortáveis.
@export_range(0.5, 15.0) var arc_guard_sec: float = 4.0
@export_range(0.1, 10.0) var arc_guard_min_age_sec: float = 1.5
## Pulse: revela Runners e Arcs abertos por 5,0 s.
@export_range(0.5, 15.0) var pulse_sec: float = 5.0
## Amplify: vale para o PRÓXIMO Seal (teto 12 s) e soma 75 % de pontos — nunca de área.
@export_range(1.0, 30.0) var amplify_max_sec: float = 12.0
@export_range(0.0, 3.0) var amplify_bonus: float = 0.75
## Drag Field: 6,0 s, raio de 6 células, -35 % de velocidade dentro (vale para quem soltou).
@export_range(0.5, 15.0) var drag_field_sec: float = 6.0
@export_range(1, 20) var drag_field_radius_cells: int = 6
@export_range(0.0, 0.9) var drag_field_slow: float = 0.35
