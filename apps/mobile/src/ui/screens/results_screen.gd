class_name ResultsScreen
extends Screen

## Fim de partida (docs/ui/screens.md): colocação, classificação por território, pontuação
## com contagem, recorde e XP. "Jogar novamente" é o maior alvo e recomeça em um toque.

signal play_again_requested
signal menu_requested

const VEIL_ALPHA: float = 0.80
const COUNT_SEC: float = 0.9
const ROW_STAGGER: float = 0.07

var _panel: MenuPanel
var _details: VBoxContainer


func on_pushed(_args: Dictionary = {}) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func handle_back_button() -> bool:
	menu_requested.emit()
	return true


## `summary` vem de PlayerProgress.apply(); vazio quando não há progresso a mostrar.
func show_results(result: MatchResult, summary: Dictionary = {}, progress: PlayerProgress = null) -> void:
	var colors := palette()
	for child in _details.get_children():
		child.queue_free()
	var rank := result.player_rank()
	var won := result.winner_id == result.player_id
	_add_label(_headline(result, rank, won), 34.0, colors.success if won else colors.text_main, display_font())
	_add_label(tr("results_causa_" + result.cause.to_lower()), 14.0, colors.text_muted)
	_add_space(8.0)
	_add_standings(result, colors)
	_add_space(10.0)
	if result.player_score:
		_add_score(result, summary, colors)
	if progress and not summary.is_empty():
		_add_progress(summary, progress, colors)


func _headline(result: MatchResult, rank: int, won: bool) -> String:
	if won:
		return tr("results_vitoria")
	return tr("results_colocacao") % rank if rank > 0 and result.placements.size() > 1 else tr("results_partida_encerrada")


func _add_standings(result: MatchResult, colors: ThemePalette) -> void:
	var top := 0.01
	for row in result.placements:
		top = maxf(top, float(row["claim"]))
	for index in range(result.placements.size()):
		var row: Dictionary = result.placements[index]
		var id: int = row["id"]
		var is_player := id == result.player_id
		var line := StandingRow.new()
		line.setup(colors, tabular_font(), index + 1, id,
				tr("results_voce") if is_player else tr("results_rival") % id, row["claim"], top, is_player)
		_details.add_child(line)
		line.reveal(0.1 + ROW_STAGGER * float(index))


func _add_score(result: MatchResult, summary: Dictionary, colors: ThemePalette) -> void:
	var score := result.player_score.total_score
	var value := _add_label("0", 44.0, colors.text_main, tabular_font())
	value.name = "ScoreValue"
	var tween := create_tween()
	tween.tween_method(func(amount: float) -> void: value.text = LocaleFormat.integer(int(amount)),
			0.0, float(score), COUNT_SEC).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var note := tr("results_pontos")
	if bool(summary.get("record", false)):
		note = tr("results_novo_recorde")
	elif int(summary.get("best", 0)) > score:
		note = tr("results_recorde") % LocaleFormat.integer(summary["best"])
	_add_label(note, 14.0, colors.success if summary.get("record", false) else colors.text_muted)
	var stats := result.player_score
	_add_label(tr("results_resumo") % [stats.seals, stats.breaks, stats.deaths], 14.0, colors.text_muted)


func _add_progress(summary: Dictionary, progress: PlayerProgress, colors: ThemePalette) -> void:
	_add_space(6.0)
	var after: int = int(summary["xp_before"]) + int(summary["xp_gained"])
	var rose: bool = int(summary["level_after"]) > int(summary["level_before"])
	var text := tr("results_nivel_subiu") if rose else tr("results_nivel")
	_add_label((text % summary["level_after"]) + "   +%s XP" % LocaleFormat.integer(summary["xp_gained"]),
			15.0, colors.success if rose else colors.text_main)
	var bar := ProgressLine.new(colors)
	_details.add_child(bar)
	bar.fraction = 0.0 if rose else progress.level_fraction(summary["xp_before"])
	var tween := create_tween()
	tween.tween_property(bar, "fraction", progress.level_fraction(after), 0.6).set_delay(0.5) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _build_ui() -> void:
	var colors := palette()
	_panel = MenuPanel.new(colors, VEIL_ALPHA)
	add_child(_panel)
	_details = VBoxContainer.new()
	_details.add_theme_constant_override("separation", DesignUnits.to_int_units(4.0))
	_panel.column.add_child(_details)
	_add_label(tr("results_partida_encerrada"), 34.0, colors.text_main, display_font())
	_panel.gap(14.0)
	_panel.button("PlayAgainButton", tr("results_play_again"), VButton.Variant.PRIMARY, colors, 76.0, 22.0) \
			.pressed.connect(func() -> void: play_again_requested.emit())
	_panel.button("MenuButton", tr("results_voltar_menu"), VButton.Variant.SECONDARY, colors) \
			.pressed.connect(func() -> void: menu_requested.emit())


func _add_label(text: String, size_dp: float, color: Color, font: Font = null) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", DesignUnits.to_int_units(size_dp))
	label.add_theme_color_override("font_color", color)
	if font:
		label.add_theme_font_override("font", font)
	_details.add_child(label)
	return label


func _add_space(dp: float) -> void:
	var spacer := Control.new()
	spacer.custom_minimum_size.y = DesignUnits.to_units(dp)
	_details.add_child(spacer)
