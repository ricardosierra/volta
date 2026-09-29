class_name MatchPowerUps
extends Node

## Os power-ups de UMA partida: o spawner de orbes e o servico de efeitos, ligados entre si.
## O MatchDirector so instancia isto quando o modo habilita power-ups (game-modes.md).

const BALANCE_PATH := "res://resources/config/balance/powerups.tres"

var spawner: PowerUpSpawner
var service: PowerUpService
var _balance: PowerUpBalance
var _runners: Array[Runner] = []


## `runners` e o array vivo do MatchDirector (alterado no lugar), nao uma copia.
func setup(match_seed: int, runners: Array[Runner]) -> void:
	_runners = runners
	_balance = ResourceLoader.load(BALANCE_PATH) as PowerUpBalance
	if _balance == null:
		_balance = PowerUpBalance.new()
	spawner = PowerUpSpawner.new()
	service = PowerUpService.new()
	add_child(spawner)
	add_child(service)
	spawner.setup(_balance, match_seed)
	spawner.orb_collected.connect(_on_orb_collected)


func tick(delta: float, runners: Array[Runner], grid: TerritoryGrid) -> void:
	spawner.tick(delta, runners, grid)
	service.tick(delta, runners)


func _on_orb_collected(orb: PowerUpOrb, runner_id: int) -> void:
	var collector: Runner = null
	for r in _runners:
		if r.state.id == runner_id:
			collector = r
	if collector == null:
		return
	var effect: PowerUpEffect
	match orb.kind:
		"bulwark":
			effect = BulwarkEffect.new(runner_id, _balance)
		"overdrive":
			effect = OverdriveEffect.new(runner_id, _balance)
		_:
			return
	service.apply_effect(runner_id, effect, collector.stats)
