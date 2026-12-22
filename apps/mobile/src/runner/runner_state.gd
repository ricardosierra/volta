class_name RunnerState
extends RefCounted

enum State {
	SPAWN,
	SAFE,
	## Fora do proprio Claim, desenhando o Arc. R4.1: e' aqui que o Runner fica vulneravel.
	DRAWING_TRAIL,
	## Voltou ao proprio Claim com um Arc aberto: o Seal resolve neste mesmo tick.
	SEALING,
	ELIMINATED
}

var id: int = 0
var position: Vector2 = Vector2.ZERO
var direction: Vector2 = Vector2.UP
var desired_direction: Vector2 = Vector2.UP
var velocity: Vector2 = Vector2.ZERO
var fsm_state := State.SPAWN
## Encostado na borda ou num obstáculo neste tick (escrito pela Arena).
var touching_wall: bool = false
## Segundos restantes de proteção de nascimento (R2.4). Cai a zero ao sair do próprio Claim.
var protection: float = 0.0


func is_protected() -> bool:
	return protection > 0.0
