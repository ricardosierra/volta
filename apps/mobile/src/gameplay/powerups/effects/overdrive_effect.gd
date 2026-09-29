class_name OverdriveEffect
extends PowerUpEffect

## Velocidade sem giro (power-ups.md §2, ADR-0006): só `speed_multiplier` muda.

var _bonus: float


func _init(r_id: int, balance: PowerUpBalance = null) -> void:
	# Sintaxe de Godot 3 (`func _init(r_id).(r_id, 8.0)`) nao compila no 4 — chamada da
	# base agora e super(). O arquivo nunca compilou desde a Fase 14 (771e0b0), e o
	# loader do Godot 4.7 chega a abortar ao carrega-lo (GSD 02, Plano 02-07).
	var b: PowerUpBalance = balance if balance else PowerUpBalance.new()
	super(r_id, b.overdrive_sec)
	id = "overdrive"
	_bonus = b.overdrive_speed_bonus


func on_apply(stats: StatBlock) -> void:
	stats.speed_multiplier = 1.0 + _bonus


func on_expire(stats: StatBlock) -> void:
	stats.speed_multiplier = 1.0
