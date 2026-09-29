class_name PulseEffect
extends PowerUpEffect

## Pulse (power-ups.md §4): revela Runners e Arcs abertos. A apresentação le active_id() == "pulse"; a simulação não muda.


func _init(r_id: int, balance: PowerUpBalance = null) -> void:
	super(r_id, (balance if balance else PowerUpBalance.new()).pulse_sec)
	id = "pulse"
