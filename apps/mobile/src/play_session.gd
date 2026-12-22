class_name PlaySession
extends Node

## Uma partida inteira: simulação, entrada e palco 3D. Nasce, joga e é descartada — jogar de
## novo é criar outra, sem estado velho para limpar.
##
## Com `demo` ligado não há jogador: um bot assume o lugar e a sessão vira o fundo do menu.

signal finished(result: MatchResult)

const DEFAULT_ARENA: String = "res://resources/arenas/open_field.tres"
const DEMO_PROFILE: String = "res://resources/config/bots/archetypes/raider.tres"
const MODES_DIR: String = "res://resources/config/modes/"

var director: MatchDirector
var view: Arena3DView
var input_router: InputRouter
var rules: MatchRules
var demo: bool = false


static func load_rules(mode_id: String) -> MatchRules:
	var loaded := load("%s%s.tres" % [MODES_DIR, mode_id]) as MatchRules
	return loaded if loaded else MatchRules.new()


func setup(config: ConfigService, palette: ThemePalette, match_rules: MatchRules, match_seed: int, as_demo: bool = false) -> void:
	rules = match_rules
	demo = as_demo
	if not demo:
		input_router = InputRouter.new()
		add_child(input_router)
	director = MatchDirector.new()
	add_child(director)
	director.configure(config, load(DEFAULT_ARENA) as ArenaDefinition, input_router)
	director.match_seed = match_seed
	director.setup_match(rules)
	if demo:
		_start_demo()
	director.match_ended.connect(func(result: MatchResult) -> void: finished.emit(result))
	view = Arena3DView.new()
	add_child(view)
	view.setup(director, palette, config.camera() if config else null)
	view.camera.cinematic = demo
	apply_settings()


func apply_settings() -> void:
	view.apply_quality(AppSettings.quality_tier())
	view.apply_accessibility(AppSettings.reduced_motion())


func _start_demo() -> void:
	director.ai_scheduler.register_bot(director.player_runner, BotBrain.new(load(DEMO_PROFILE) as BotProfile))
	director.game_state.request_transition(GameState.Id.PLAYING)
