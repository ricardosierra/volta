extends GutTest

## Bônus nomeados (docs/design/balance.md §6).

var _detector: BonusDetector
var _seen: Array[String] = []
var _points: Dictionary = {}


func before_each() -> void:
	_seen.clear()
	_points.clear()
	_detector = BonusDetector.new(BonusBalance.new(), 8.0)
	_detector.awarded.connect(func(_id: int, bonus: String, points: int) -> void:
		_seen.append(bonus)
		_points[bonus] = points)


func test_chained_seals_pay_double_then_triple() -> void:
	_detector.on_seal(0, 0.01, 1.0, 0.0)
	assert_true(_seen.is_empty(), "um Seal sozinho não é bônus")
	_detector.on_seal(0, 0.01, 1.0, 5.0)
	_detector.on_seal(0, 0.01, 1.0, 10.0)
	assert_eq(_seen, ["double_seal", "triple_seal"] as Array[String])
	assert_eq(_points["double_seal"], 400)
	assert_eq(_points["triple_seal"], 1000)


func test_the_chain_breaks_outside_the_window() -> void:
	_detector.on_seal(0, 0.01, 1.0, 0.0)
	_detector.on_seal(0, 0.01, 1.0, 20.0)
	assert_true(_seen.is_empty())


func test_mega_seal_and_risk_thresholds() -> void:
	_detector.on_seal(0, 0.08, 2.0, 0.0)
	assert_true(_seen.has("mega_seal"))
	assert_true(_seen.has("risk"))
	_seen.clear()
	_detector.on_seal(1, 0.079, 1.99, 0.0)
	assert_true(_seen.is_empty())


func test_close_call_needs_a_recent_enemy() -> void:
	_detector.on_enemy_near_arc(0, 10.0)
	_detector.on_seal(0, 0.01, 1.0, 10.9)
	assert_eq(_seen, ["close_call"] as Array[String])
	_seen.clear()
	_detector.on_enemy_near_arc(1, 10.0)
	_detector.on_seal(1, 0.01, 1.0, 12.0)
	assert_true(_seen.is_empty(), "passou de 1 s")


func test_death_restarts_the_claim_streak() -> void:
	for i in range(4):
		_detector.on_seal(0, 0.01, 1.0, float(i) * 100.0)
	_detector.on_death(0)
	_detector.on_seal(0, 0.01, 1.0, 900.0)
	assert_false(_seen.has("claim_streak"))
	for i in range(4):
		_detector.on_seal(0, 0.01, 1.0, 1000.0 + float(i) * 100.0)
	assert_true(_seen.has("claim_streak"), "5 Seals sem morrer")


func test_break_streak_pays_per_extra_break() -> void:
	_detector.on_break(0, 1)
	assert_true(_seen.is_empty())
	_detector.on_break(0, 3)
	assert_eq(_points["break_streak"], 1000)


func test_tiny_captures_do_not_farm_bonuses() -> void:
	for i in range(10):
		_detector.on_enemy_near_arc(0, float(i))
		_detector.on_seal(0, 0.001, 1.0, float(i))
	assert_true(_seen.is_empty(), "entrar e sair colado no Claim não é jogada")
