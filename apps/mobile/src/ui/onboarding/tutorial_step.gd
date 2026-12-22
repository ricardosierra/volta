class_name TutorialStep
extends Resource

## Um passo do ensino dentro da partida (docs/design/onboarding.md): quando aparece, o que
## diz e o que o faz sumir. Acrescentar um passo é acrescentar dado, não código.

enum Event { NONE, STARTED, MOVED, LEFT_CLAIM, ARC_GREW, SEALED, RIVAL_DRAWING, BROKE_RIVAL, BACKWASHED }

@export var id: String = ""
@export var text_key: String = ""
@export var appears_on: Event = Event.NONE
@export var leaves_on: Event = Event.NONE
## Espera entre o gatilho e o texto.
@export var delay_sec: float = 0.0
## Some sozinho depois disto; 0 = só quando o jogador fizer.
@export var timeout_sec: float = 0.0


static func make(step_id: String, key: String, appears: Event, leaves: Event, delay: float = 0.0, timeout: float = 0.0) -> TutorialStep:
	var step := TutorialStep.new()
	step.id = step_id
	step.text_key = key
	step.appears_on = appears
	step.leaves_on = leaves
	step.delay_sec = delay
	step.timeout_sec = timeout
	return step
