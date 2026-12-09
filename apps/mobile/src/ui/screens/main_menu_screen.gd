class_name MainMenuScreen
extends Screen

## Menu principal, no enquadramento do canvas "VOLTA — Redesenho" (artboard MainMenu).
##
## O que mudou em relação à versão anterior: nada ficava no centro morto da tela. O canvas
## ancora o bloco de marca no terço de cima e o botão JOGAR na **metade de baixo**, que é a
## zona do polegar (docs/ui/design-system.md §3) — antes tudo estava empilhado num
## CenterContainer, com o maior alvo da tela fora do alcance confortável e metade da tela
## vazia em cima e embaixo.
##
## As medidas são as do canvas, em dp, convertidas por DesignUnits: o canvas foi desenhado
## num quadro de 390 × 844 dp e a viewport base do projeto tem 1080 unidades.
##
## Fica de fora, por serem de fases futuras (.gsd/BACKLOG.md): as pílulas de moeda, a barra
## de rank/XP, os cartões de modo e desafio, e a navegação inferior. O canvas os mostra;
## eles dependem de Wallet, progressão e modos, que ainda não existem.

signal play_requested
signal settings_requested

## Margem lateral da tela — `lg` do design system, o mesmo 24 dp do canvas.
const SIDE_MARGIN_DP: float = 24.0

## Âncoras verticais do canvas, em dp num quadro de 844.
const LOGO_TOP_DP: float = 138.0
const PLAY_TOP_DP: float = 538.0
const PLAY_HEIGHT_DP: float = 80.0
const HINT_GAP_DP: float = 20.0
const CANVAS_HEIGHT_DP: float = 844.0

const EYEBROW_SIZE_DP: float = 12.0
const TITLE_SIZE_DP: float = 58.0
const SUBTITLE_SIZE_DP: float = 14.0
const PLAY_SIZE_DP: float = 28.0
const HINT_SIZE_DP: float = 12.0

## Opacidade do sobrenome da marca. O eyebrow é acento, mas não compete com o título.
const EYEBROW_ALPHA: float = 0.75


func on_pushed(_args: Dictionary = {}) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var colors := palette()

	var background := ColorRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.color = colors.background
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	_build_brand(colors)
	_build_play(colors)


## Marca ancorada no alto, não no centro: o topo é informação (design-system.md §3).
func _build_brand(colors: ThemePalette) -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	box.offset_left = _units(SIDE_MARGIN_DP)
	box.offset_right = -_units(SIDE_MARGIN_DP)
	box.offset_top = _vertical(LOGO_TOP_DP)
	box.add_theme_constant_override("separation", colors.space_units(colors.space_sm))
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)

	var eyebrow := Label.new()
	eyebrow.text = tr("menu_eyebrow")
	eyebrow.add_theme_font_size_override("font_size", _units(EYEBROW_SIZE_DP))
	eyebrow.add_theme_color_override("font_color", colors.tint(colors.primary, EYEBROW_ALPHA))
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(eyebrow)

	var title := Label.new()
	title.text = tr("menu_titulo")
	title.add_theme_font_size_override("font_size", _units(TITLE_SIZE_DP))
	title.add_theme_color_override("font_color", colors.text_main)
	# O canvas pede `text-shadow: 0 0 40px rgba(0,229,255,0.35)` — um halo desfocado. Label
	# do Godot não desfoca sombra: `shadow_outline_size` engrossa um contorno DURO, e no
	# corpo do título isso vira um adesivo com keyline ciano, não um brilho. Fica sem halo
	# até o título virar arte gerada; a diferença está anotada em docs/ui/design-system.md.
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = tr("menu_subtitulo")
	subtitle.add_theme_font_size_override("font_size", _units(SUBTITLE_SIZE_DP))
	subtitle.add_theme_color_override("font_color", colors.text_muted)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(subtitle)


## O maior alvo da tela, na metade de baixo, ocupando a largura inteira menos a margem.
func _build_play(colors: ThemePalette) -> void:
	var play_btn := VButton.new()
	play_btn.name = "PlayButton"
	play_btn.text = tr("menu_play")
	play_btn.variant = VButton.Variant.PRIMARY
	play_btn.set_palette(colors)
	play_btn.set_anchors_preset(Control.PRESET_TOP_WIDE)
	play_btn.offset_left = _units(SIDE_MARGIN_DP)
	play_btn.offset_right = -_units(SIDE_MARGIN_DP)
	play_btn.offset_top = _vertical(PLAY_TOP_DP)
	play_btn.offset_bottom = _vertical(PLAY_TOP_DP) + _units(PLAY_HEIGHT_DP)
	play_btn.add_theme_font_size_override("font_size", _units(PLAY_SIZE_DP))
	play_btn.pressed.connect(_on_play_pressed)
	add_child(play_btn)

	var hint := Label.new()
	hint.text = tr("menu_toque_para_comecar")
	hint.add_theme_font_size_override("font_size", _units(HINT_SIZE_DP))
	hint.add_theme_color_override("font_color", colors.text_muted)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hint.offset_left = _units(SIDE_MARGIN_DP)
	hint.offset_right = -_units(SIDE_MARGIN_DP)
	hint.offset_top = _vertical(PLAY_TOP_DP) + _units(PLAY_HEIGHT_DP + HINT_GAP_DP)
	hint.offset_bottom = hint.offset_top + _units(HINT_SIZE_DP * 2.0)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint)

	play_btn.grab_focus()


func _units(dp: float) -> int:
	return DesignUnits.to_int_units(dp)


## Converte uma âncora vertical do canvas (quadro de 844 dp) para a altura real da tela, que
## varia de 16:9 a 20:9. Usar o dp cru deixaria o botão flutuando no meio num aparelho alto.
func _vertical(dp: float) -> float:
	var height := size.y
	if height <= 0.0:
		height = float(DesignUnits.to_int_units(CANVAS_HEIGHT_DP))
	return height * (dp / CANVAS_HEIGHT_DP)


func _on_play_pressed() -> void:
	play_requested.emit()
