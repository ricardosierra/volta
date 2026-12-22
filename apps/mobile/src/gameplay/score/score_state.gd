class_name ScoreState
extends RefCounted

## Placar e números de um Runner numa partida.

var territory_points: int = 0
var break_points: int = 0
var survival_points: int = 0
var bonus_points: int = 0
## Pontos de fim de partida: território, maior Seal e colocação (scoring.md §1.4).
var final_points: int = 0
var victory_multiplier: float = 1.0
var largest_seal: int = 0

var total_score: int = 0

## Cadeia de Breaks (balance.md §4): quantos seguidos dentro da janela, e quando foi o último.
var break_streak: int = 0
var last_break_time: float = -INF
## Sobrevivência paga por segundo; a fração que ainda não virou ponto fica aqui.
var survival_remainder: float = 0.0

## Estatísticas para a tela de resultado e o perfil.
var seals: int = 0
var breaks: int = 0
var deaths: int = 0
var longest_arc: int = 0
## Segundos fora do próprio Claim: último critério de desempate (R7.2).
var exposed_sec: float = 0.0
