class_name ProgressionBalance
extends Resource

## Contrato tipado de XP e Sparks (docs/design/balance.md §10). Os defaults abaixo SÃO os
## valores do documento.

@export_range(1, 1000) var score_per_xp: int = 30
@export_range(0, 1000) var xp_per_break: int = 25
@export_range(0, 10000) var xp_win: int = 100
@export_range(1, 1000) var score_per_spark: int = 60
@export_range(0, 100000) var sparks_cap: int = 500
@export_range(1.0, 10000.0) var xp_base: float = 100.0
@export_range(1.0, 3.0) var xp_exponent: float = 1.35
