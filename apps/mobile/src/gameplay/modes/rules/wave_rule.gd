class_name WaveRule
extends ModeRule

## Survival: a cada onda entram rivais até o número da onda. A dificuldade sobe por
## comportamento (quem entra), nunca por velocidade (Pilar 5).

## Quem pode entrar a partir de cada onda (game-modes.md, tabela de Survival).
const UNLOCKS: Array[Array] = [[1, "grazer"], [3, "raider"], [5, "hunter"], [7, "warden"]]

var wave: int = 0
var _left: float = 0.0
var _rng := RandomNumberGenerator.new()


func _begin() -> void:
	_rng.seed = hash([director.match_seed, "waves"])
	wave = 1
	_left = balance.wave_interval_sec


func tick(delta: float) -> void:
	_left -= delta
	# Campo limpo antes da hora: a próxima onda não espera.
	if _left <= 0.0 or director.modes.alive_bots() == 0:
		_next_wave()


func bots_for(number: int) -> int:
	return mini(balance.wave_start_bots + (number - 1) / 2, balance.wave_max_bots)


func archetypes_for(number: int) -> Array[String]:
	var out: Array[String] = []
	for unlock in UNLOCKS:
		if number >= int(unlock[0]):
			out.append(str(unlock[1]))
	return out


func _next_wave() -> void:
	wave += 1
	_left = balance.wave_interval_sec
	var pool := archetypes_for(wave)
	while director.modes.alive_bots() < bots_for(wave):
		# O tipo mais novo aparece mais: é ele que muda a onda.
		var pick := pool[pool.size() - 1] if _rng.randf() < 0.5 else pool[_rng.randi() % pool.size()]
		if not director.modes.bring_bot(pick):
			break
	announced.emit("match_onda", wave)
