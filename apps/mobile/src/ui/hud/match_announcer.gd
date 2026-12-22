class_name MatchAnnouncer
extends Node

## Traduz os acontecimentos da partida em textos da HUD. Um lugar só decide o que merece
## aviso: excesso de texto apaga a captura, que é o que interessa ler.

const GAIN_MIN_DP: float = 20.0
const GAIN_MAX_DP: float = 40.0
const GAIN_FULL_FRACTION: float = 0.08
const GAIN_HEIGHT: float = 2.0
## Abaixo disto o texto diria "+0,0%": a onda no campo já mostra a captura.
const GAIN_MIN_FRACTION: float = 0.001
## Nasce acima do risco e do Surge, que ficam colados no Runner.
const GAIN_LIFT_DP: float = 78.0

var _director: MatchDirector
var _hud: MatchHud
var _palette: ThemePalette
var _projector: Callable


func setup(director: MatchDirector, hud: MatchHud, palette: ThemePalette, projector: Callable) -> void:
	_director = director
	_hud = hud
	_palette = palette
	_projector = projector
	director.territory_changed.connect(_on_territory_changed)
	director.runner_died.connect(_on_runner_died)
	director.runner_backwashed.connect(_on_backwashed)
	director.final_push_started.connect(_on_final_push)
	director.bonus_awarded.connect(_on_bonus)
	director.shield_absorbed.connect(_on_shield)
	director.mode_announced.connect(_on_mode)
	if director.power_up_service:
		director.power_up_service.effect_applied.connect(_on_power_up)


func _player() -> int:
	return _director.player_runner.state.id


func _on_territory_changed(runner_id: int, captured: int) -> void:
	if runner_id != _player() or captured <= 0:
		return
	var fraction := float(captured) / float(maxi(1, _director.grid.playable_cells()))
	if fraction < GAIN_MIN_FRACTION:
		return
	var weight := clampf(sqrt(fraction / GAIN_FULL_FRACTION), 0.0, 1.0)
	var at: Vector2 = _projector.call(_director.player_runner.state.position, GAIN_HEIGHT)
	at.y -= DesignUnits.to_units(GAIN_LIFT_DP)
	_hud.popups.rise(at, "+%s" % LocaleFormat.percent(fraction, 1), _palette.text_main,
			lerpf(GAIN_MIN_DP, GAIN_MAX_DP, weight))


func _on_runner_died(victim: int, killer: int, cause: EliminationService.Cause) -> void:
	if victim == _player():
		_hud.popups.clear()
		match cause:
			EliminationService.Cause.SQUEEZE:
				_hud.popups.announce(tr("match_voce_perdeu_territorio"), _palette.danger)
			EliminationService.Cause.MUTUAL:
				_hud.popups.announce(tr("match_corte_mutuo"), _palette.danger)
			_:
				_hud.popups.announce(tr("match_voce_cortado"), _palette.danger)
	elif killer == _player():
		var streak := _director.score_service.streak_of(killer)
		var text := tr("match_corte") if streak < 2 else tr("match_corte_sequencia") % streak
		_hud.popups.announce(text, _palette.player_color(victim), 32.0)


func _on_backwashed(runner_id: int) -> void:
	if runner_id == _player():
		_hud.popups.announce(tr("match_backwash"), _palette.warning, 20.0)


func _on_shield(runner_id: int, _killer: int) -> void:
	if runner_id == _player():
		_hud.popups.announce(tr("match_escudo_segurou"), _palette.success, 20.0)


func _on_mode(key: String, value: Variant) -> void:
	_hud.popups.announce(tr(key) if value == null else tr(key) % value, _palette.primary, 24.0)


func _on_final_push() -> void:
	_hud.popups.announce(tr("hud_final_push"), _palette.danger, 30.0)


func _on_bonus(runner_id: int, bonus: String, points: int) -> void:
	if runner_id == _player():
		_hud.popups.announce("%s  +%s" % [tr("bonus_" + bonus), LocaleFormat.integer(points)], _palette.success, 22.0)


func _on_power_up(runner_id: int, effect_id: String) -> void:
	if runner_id == _player():
		_hud.popups.announce(tr("powerup_" + effect_id), _palette.success, 22.0)
