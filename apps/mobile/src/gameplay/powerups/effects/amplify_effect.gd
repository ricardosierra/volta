class_name AmplifyEffect
extends PowerUpEffect

## Amplify (power-ups.md §5): o PROXIMO Seal vale mais pontos, nunca mais area. Some ao ser
## gasto por PowerUpService.consume_amplify(), ou no teto de tempo.

var bonus: float


func _init(r_id: int, balance: PowerUpBalance = null) -> void:
	var b: PowerUpBalance = balance if balance else PowerUpBalance.new()
	super(r_id, b.amplify_max_sec)
	id = "amplify"
	bonus = b.amplify_bonus
