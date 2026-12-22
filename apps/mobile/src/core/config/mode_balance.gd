class_name ModeBalance
extends Resource

## Números das regras próprias de cada modo (docs/design/balance.md §7).

@export_group("Time Attack")
@export_range(0.0, 30.0) var time_bonus_base_sec: float = 2.0
@export_range(0.0, 5.0) var time_bonus_per_percent_sec: float = 0.4
@export_range(0.0, 60.0) var time_bonus_cap_sec: float = 8.0
## Captura menor que isto não devolve tempo; sem o piso, sair e voltar colado no Claim
## renderia segundos para sempre.
@export_range(0.0, 1.0) var time_bonus_min_fraction: float = 0.005

@export_group("Survival")
@export_range(5.0, 300.0) var wave_interval_sec: float = 25.0
@export_range(1, 8) var wave_start_bots: int = 2
@export_range(1, 8) var wave_max_bots: int = 7

@export_group("Endless")
@export_range(10.0, 600.0) var pulse_interval_sec: float = 120.0
@export_range(0.0, 30.0) var pulse_warning_sec: float = 5.0
@export_range(0.1, 1.0) var pulse_threshold: float = 0.45
