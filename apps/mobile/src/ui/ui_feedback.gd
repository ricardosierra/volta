class_name UiFeedback
extends RefCounted

## Resposta de som e vibração dos controles de interface. Um lugar só, para nenhum botão
## ficar mudo nem ter um clique diferente.

const CLICK_DB: float = -8.0


static func tap() -> void:
	AudioManager.play_sfx("click", {"db": CLICK_DB})
	JogosHaptics.vibrate("tap")
