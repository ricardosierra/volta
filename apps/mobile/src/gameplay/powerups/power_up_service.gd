class_name PowerUpService
extends Node

## Um efeito ativo por Runner; pegar outro substitui o atual (power-ups.md, regra 5).

signal effect_applied(runner_id: int, effect_id: String)
signal effect_ended(runner_id: int, effect_id: String)

var active_effects: Dictionary = {} # int -> PowerUpEffect


func apply_effect(runner_id: int, effect: PowerUpEffect, stats: StatBlock) -> void:
	if active_effects.has(runner_id):
		var previous: PowerUpEffect = active_effects[runner_id]
		previous.on_expire(stats)
		effect_ended.emit(runner_id, previous.id)

	active_effects[runner_id] = effect
	effect.on_apply(stats)
	effect_applied.emit(runner_id, effect.id)


func active_id(runner_id: int) -> String:
	var effect: PowerUpEffect = active_effects.get(runner_id)
	return effect.id if effect else ""


## Gasta o Bulwark de quem o tem. Devolve true quando havia um escudo para gastar.
func consume_bulwark(runner_id: int, stats: StatBlock) -> bool:
	if active_id(runner_id) != "bulwark":
		return false
	var effect: PowerUpEffect = active_effects[runner_id]
	effect.on_expire(stats)
	active_effects.erase(runner_id)
	effect_ended.emit(runner_id, effect.id)
	return true


## Gasta o Amplify no Seal que acabou de fechar. Devolve o multiplicador de pontos (1.0 sem Amplify).
func consume_amplify(runner_id: int, stats: StatBlock) -> float:
	if active_id(runner_id) != "amplify":
		return 1.0
	var effect: AmplifyEffect = active_effects[runner_id]
	var multiplier := 1.0 + effect.bonus
	effect.on_expire(stats)
	active_effects.erase(runner_id)
	effect_ended.emit(runner_id, effect.id)
	return multiplier


## Remove o efeito de quem saiu da partida (eliminado), sem deixar multiplicador para trás.
func clear_runner(runner_id: int, stats: StatBlock) -> void:
	if not active_effects.has(runner_id):
		return
	var effect: PowerUpEffect = active_effects[runner_id]
	effect.on_expire(stats)
	active_effects.erase(runner_id)
	effect_ended.emit(runner_id, effect.id)


func tick(delta: float, runners: Array[Runner]) -> void:
	for r in runners:
		var id := r.state.id
		if active_effects.has(id):
			var eff: PowerUpEffect = active_effects[id]
			eff.on_tick(delta, r.stats)
			if eff.is_expired():
				eff.on_expire(r.stats)
				active_effects.erase(id)
				effect_ended.emit(id, eff.id)
