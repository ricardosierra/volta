class_name ModeRule
extends RefCounted

## Uma regra extra de um modo (docs/gameplay/game-modes.md). O modo é dado: MatchRules lista
## os scripts, o MatchDirector os instancia e chama. Nenhum `if mode == ...` no resto do código.

## Aviso para a HUD: chave de tradução e o número que ela recebe (ou null).
signal announced(key: String, value: Variant)

const BALANCE_PATH: String = "res://resources/config/balance/modes.tres"

var director: MatchDirector
var balance: ModeBalance


func begin(match_director: MatchDirector) -> void:
	director = match_director
	var loaded := load(BALANCE_PATH) as ModeBalance
	balance = loaded if loaded else ModeBalance.new()
	_begin()


## Uma vez por tick de simulação, com a partida em andamento.
func tick(_delta: float) -> void:
	pass


func on_seal(_runner_id: int, _cells: PackedInt32Array) -> void:
	pass


func _begin() -> void:
	pass
