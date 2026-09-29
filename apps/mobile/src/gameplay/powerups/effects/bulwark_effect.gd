class_name BulwarkEffect
extends PowerUpEffect

## Absorve UM Break (power-ups.md §1). Não protege contra Squeeze (R4.6): quem chama
## `consume()` só o faz para Break.


func _init(r_id: int, balance: PowerUpBalance = null) -> void:
	# Sintaxe de Godot 3 (`func _init(r_id).(r_id, 15.0)`) nao compila no 4 — chamada da
	# base agora e super(). O arquivo nunca compilou desde a Fase 14 (771e0b0), e o
	# loader do Godot 4.7 chega a abortar ao carrega-lo (GSD 02, Plano 02-07).
	super(r_id, (balance if balance else PowerUpBalance.new()).bulwark_max_sec)
	id = "bulwark"


func on_apply(stats: StatBlock) -> void:
	stats.set_meta("has_bulwark", true)


func on_expire(stats: StatBlock) -> void:
	stats.remove_meta("has_bulwark")
