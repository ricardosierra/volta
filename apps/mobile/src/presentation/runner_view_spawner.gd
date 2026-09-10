class_name RunnerViewSpawner
extends Node

## Cria a RunnerView correspondente sempre que MatchDirector (camada de simulação) sinaliza
## que um novo Runner passou a existir. Mantém gameplay/ sem conhecer a camada de
## apresentação (docs/architecture/overview.md §1, CLAUDE.md §5) — a inversão de dependência
## mora aqui: quem ESCUTA é apresentação, quem EMITE é simulação.

var _director: MatchDirector
var _arc_renderers: Dictionary = {}
var _palette: ThemePalette


## Injetado pelo composition root antes de watch(): a view e o arc de cada Runner nascem
## já com o papel de cor certo, em vez de nascerem com uma lista local e divergirem.
func set_palette(palette: ThemePalette) -> void:
	_palette = palette


func _ready() -> void:
	set_process(true)


func watch(director: MatchDirector) -> void:
	_director = director
	director.runner_spawned.connect(_on_runner_spawned)
	for runner in director.runners:
		_on_runner_spawned(runner)


func _on_runner_spawned(runner: Runner) -> void:
	var view := RunnerView.new()
	add_child(view)
	view.runner = runner
	view.set_palette(_palette)
	view.configure_for_runner(runner.state.id)
	view.global_position = runner.state.position

	var arc := ArcRenderer.new()
	arc.set_palette(_palette)
	arc.configure_for_runner(runner.state.id)
	add_child(arc)
	_arc_renderers[runner.state.id] = arc

	# If catalog/loadout are available via Autoload, we would apply cosmetics here


func _process(_delta: float) -> void:
	if not _director or not _director.grid:
		return

	var space := _director.grid.grid_space()
	if not space:
		return

	for runner in _director.runners:
		var arc: ArcRenderer = _arc_renderers.get(runner.state.id)
		var tracker := _director.arc_tracker_for(runner.state.id)
		if not arc or not tracker:
			continue

		var drawing := runner.state.fsm_state == RunnerState.State.DRAWING_TRAIL
		arc.visible = drawing and tracker.length() > 0
		arc.update_from_tracker(tracker, space, runner.state.position)
