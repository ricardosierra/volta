extends GutTest

## XP, Sparks e recordes (docs/design/balance.md §10), agora gravados.


class MemoryStore:
	extends Node

	var data: Dictionary = {}

	func get_setting(key: String, fallback: Variant = null, section: String = "") -> Variant:
		return data.get(section + "/" + key, fallback)

	func set_setting(key: String, value: Variant, section: String = "") -> void:
		data[section + "/" + key] = value


var _store: MemoryStore
var _progress: PlayerProgress


func before_each() -> void:
	_store = add_child_autofree(MemoryStore.new())
	_progress = PlayerProgress.new(_store)


func _result(score: int, breaks: int, won: bool) -> MatchResult:
	var result := MatchResult.new(0 if won else 1, [{"id": 0}, {"id": 1}], 90.0, "TIME")
	result.player_score = ScoreState.new()
	result.player_score.total_score = score
	result.player_score.breaks = breaks
	return result


func test_xp_and_sparks_follow_the_document() -> void:
	var summary := _progress.apply(_result(6000, 2, true), "classic")
	assert_eq(summary["xp_gained"], 200 + 50 + 100, "score/30 + 25 por corte + 100 da vitória")
	assert_eq(summary["sparks"], 100, "score/60")
	assert_eq(_progress.xp(), 350)


func test_losing_still_gives_xp() -> void:
	assert_gt(int(_progress.apply(_result(900, 0, false), "classic")["xp_gained"]), 0)


func test_sparks_are_capped_per_match() -> void:
	assert_eq(_progress.apply(_result(900000, 0, false), "classic")["sparks"], 500)


func test_level_curve_matches_the_document() -> void:
	assert_eq(_progress.xp_for_level(10), 4417, "balance.md: nível 10 = 4 417 XP")
	assert_eq(_progress.level_for(0), 1)
	assert_eq(_progress.level_for(4417), 10)
	assert_eq(_progress.level_for(4416), 9)


## progression.md: a primeira partida sempre sobe, e os níveis altos são longos.
func test_first_match_levels_up_and_high_levels_take_several() -> void:
	assert_gte(int(_progress.apply(_result(7500, 0, false), "classic")["level_after"]), 2)
	var typical := 15000 / _progress.balance.score_per_xp + 100
	assert_lt(_progress.xp_for_level(6) - _progress.xp_for_level(5), typical, "no começo, um nível por partida")
	assert_gt(_progress.xp_for_level(31) - _progress.xp_for_level(30), typical * 2, "no 30, mais de duas")


func test_record_is_kept_per_mode() -> void:
	var first := _progress.apply(_result(1000, 0, false), "classic")
	assert_false(first["record"], "a primeira partida não 'bate' recorde nenhum")
	assert_true(_progress.apply(_result(2000, 0, false), "classic")["record"])
	assert_false(_progress.apply(_result(1500, 0, false), "classic")["record"])
	assert_eq(_progress.best_score("classic"), 2000)
	assert_eq(_progress.best_score("survival"), 0)


func test_win_streak_resets_on_loss() -> void:
	_progress.apply(_result(10, 0, true), "classic")
	_progress.apply(_result(10, 0, true), "classic")
	_progress.apply(_result(10, 0, false), "classic")
	assert_eq(_progress.stat("best_win_streak"), 2)
	assert_eq(_progress.stat("win_streak"), 0)
