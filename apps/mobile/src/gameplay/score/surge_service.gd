class_name SurgeService
extends RefCounted

## Surge (docs/design/balance.md §5): Seals e Breaks em sequencia rapida sobem um nivel de
## multiplicador; sem novos eventos o nivel cai um degrau a cada `surge_decay_interval`.
## Multiplicador = 1 + nivel × surge_step, com teto em `surge_max_level` (1,90).

enum Kind { SEAL, BREAK }

signal level_changed(runner_id: int, old_level: int, new_level: int)

var balance: SurgeBalance
var _level: Dictionary = {} # runner id -> nivel no ultimo evento
var _last_event: Dictionary = {} # runner id -> instante do ultimo evento


func _init(surge_balance: SurgeBalance = null) -> void:
	balance = surge_balance if surge_balance else SurgeBalance.new()


## Nivel efetivo em `now`, ja com o decaimento aplicado.
func level_at(runner_id: int, now: float) -> int:
	var level: int = _level.get(runner_id, 0)
	if level == 0:
		return 0
	var idle: float = now - float(_last_event[runner_id])
	return maxi(0, level - int(floor(idle / balance.surge_decay_interval)))


func multiplier(runner_id: int, now: float) -> float:
	return 1.0 + float(level_at(runner_id, now)) * balance.surge_step


## Registra um Seal ou Break. Sobe um nivel se cair dentro da janela do ultimo evento, ou se a
## cadeia recomecou do zero; fora da janela, com nivel ainda vivo, so renova o relogio.
func register(runner_id: int, kind: Kind, now: float) -> void:
	var window := balance.seal_chain_window if kind == Kind.SEAL else balance.break_chain_window
	var old := level_at(runner_id, now)
	var within: bool = now - float(_last_event.get(runner_id, -INF)) <= window
	var new_level := mini(old + 1, balance.surge_max_level) if (within or old == 0) else old
	_level[runner_id] = new_level
	_last_event[runner_id] = now
	if new_level != old:
		level_changed.emit(runner_id, old, new_level)


## Zera o Surge de quem morreu ou sofreu Backwash (scoring.md §2).
func clear_runner(runner_id: int) -> void:
	var old: int = _level.get(runner_id, 0)
	_level.erase(runner_id)
	_last_event.erase(runner_id)
	if old != 0:
		level_changed.emit(runner_id, old, 0)


func reset() -> void:
	_level.clear()
	_last_event.clear()
