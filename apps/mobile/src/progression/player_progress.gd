class_name PlayerProgress
extends RefCounted

## O progresso do jogador neste aparelho: XP, Sparks, recordes por modo e estatísticas
## (docs/design/progression.md). Grava pelo SaveManager, que já escreve de forma atômica e
## recupera arquivo corrompido.
##
## Fórmulas de docs/design/balance.md §10. Nada aqui altera a simulação.

const SECTION_PROGRESS: String = "Progress"
const SECTION_RECORDS: String = "Records"
const SECTION_STATS: String = "Stats"

var balance: ProgressionBalance

var _store: Node


## `store` tem get_setting/set_setting(chave, valor, seção), como o autoload SaveManager.
func _init(store: Node, progression_balance: ProgressionBalance = null) -> void:
	_store = store
	balance = progression_balance if progression_balance else ProgressionBalance.new()


func xp() -> int:
	return int(_read("xp", 0, SECTION_PROGRESS))


func sparks() -> int:
	return int(_read("sparks", 0, SECTION_PROGRESS))


func level() -> int:
	return level_for(xp())


## XP acumulado que o nível exige: round(100 × n^1,35). O nível 1 é o ponto de partida.
func xp_for_level(target: int) -> int:
	if target <= 1:
		return 0
	return int(round(balance.xp_base * pow(float(target), balance.xp_exponent)))


func level_for(total_xp: int) -> int:
	var found := 1
	while total_xp >= xp_for_level(found + 1):
		found += 1
	return found


## Quanto falta do nível atual, de 0 a 1.
func level_fraction(total_xp: int) -> float:
	var current := level_for(total_xp)
	var floor_xp := xp_for_level(current)
	var ceiling := xp_for_level(current + 1)
	return clampf(float(total_xp - floor_xp) / float(maxi(1, ceiling - floor_xp)), 0.0, 1.0)


func best_score(mode_id: String) -> int:
	return int(_read("best_%s" % mode_id, 0, SECTION_RECORDS))


func stat(key: String) -> int:
	return int(_read(key, 0, SECTION_STATS))


func tutorial_done() -> bool:
	return bool(_read("tutorial_done", false, SECTION_PROGRESS))


func mark_tutorial_done() -> void:
	_write("tutorial_done", true, SECTION_PROGRESS)


func last_mode() -> String:
	return str(_read("last_mode", "classic", SECTION_PROGRESS))


func set_last_mode(mode_id: String) -> void:
	_write("last_mode", mode_id, SECTION_PROGRESS)


## Credita uma partida terminada e devolve o que mudou, para a tela de resultado.
func apply(result: MatchResult, mode_id: String) -> Dictionary:
	var score := result.player_score.total_score if result.player_score else 0
	var breaks := result.player_score.breaks if result.player_score else 0
	var won := result.winner_id == result.player_id
	var before := xp()
	var gained := score / balance.score_per_xp + balance.xp_per_break * breaks + (balance.xp_win if won else 0)
	var earned := clampi(score / balance.score_per_spark, 0, balance.sparks_cap)
	_write("xp", before + gained, SECTION_PROGRESS)
	_write("sparks", sparks() + earned, SECTION_PROGRESS)
	var previous_best := best_score(mode_id)
	if score > previous_best:
		_write("best_%s" % mode_id, score, SECTION_RECORDS)
	_add_stats(result, won)
	return {
		"xp_before": before, "xp_gained": gained, "sparks": earned,
		"level_before": level_for(before), "level_after": level_for(before + gained),
		"record": score > previous_best and previous_best > 0, "first": previous_best == 0,
		"best": maxi(score, previous_best),
	}


func _add_stats(result: MatchResult, won: bool) -> void:
	_bump("matches", 1)
	_bump("seconds", int(result.match_time))
	if won:
		_bump("wins", 1)
	var streak := stat("win_streak") + 1 if won else 0
	_write("win_streak", streak, SECTION_STATS)
	_keep_best("best_win_streak", streak)
	if result.player_score == null:
		return
	_bump("seals", result.player_score.seals)
	_bump("breaks", result.player_score.breaks)
	_bump("deaths", result.player_score.deaths)
	_keep_best("largest_seal", result.player_score.largest_seal)
	_keep_best("best_claim_permille", int(round(result.player_claim * 1000.0)))


func _bump(key: String, amount: int) -> void:
	_write(key, stat(key) + amount, SECTION_STATS)


func _keep_best(key: String, value: int) -> void:
	if value > stat(key):
		_write(key, value, SECTION_STATS)


func _read(key: String, fallback: Variant, section: String) -> Variant:
	if _store == null:
		return fallback
	var value: Variant = _store.call("get_setting", key, fallback, section)
	return fallback if value == null else value


func _write(key: String, value: Variant, section: String) -> void:
	if _store:
		_store.call("set_setting", key, value, section)
