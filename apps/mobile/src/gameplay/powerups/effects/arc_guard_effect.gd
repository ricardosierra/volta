class_name ArcGuardEffect
extends PowerUpEffect

## Arc Guard (power-ups.md §3): as células antigas do Arc ficam incortáveis; a ponta continua vulnerável. Quem decide é o MatchPowerUps.arc_cell_guarded().


func _init(r_id: int, balance: PowerUpBalance = null) -> void:
	super(r_id, (balance if balance else PowerUpBalance.new()).arc_guard_sec)
	id = "arc_guard"
