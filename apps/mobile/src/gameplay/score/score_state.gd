class_name ScoreState
extends RefCounted

var territory_points: int = 0
var break_points: int = 0
var survival_points: int = 0
var largest_seal: int = 0

var total_score: int = 0

## Cadeia de Breaks (balance.md §4): quantos seguidos dentro da janela, e quando foi o ultimo.
var break_streak: int = 0
var last_break_time: float = -INF
## Sobrevivencia paga por segundo; a fracao que ainda nao virou ponto fica aqui.
var survival_remainder: float = 0.0
