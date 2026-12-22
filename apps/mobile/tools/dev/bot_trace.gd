extends Node

## Conta por que cada bot decide o que decide: ações escolhidas, tamanho do Arc ao fechar e
## mortes por arquétipo. Uso: launch.gd -- tools/dev/bot_trace.gd [segundos] [seed]


func run(argv: PackedStringArray) -> void:
	var seconds: float = float(argv[0]) if argv.size() > 0 else 60.0
	var director := MatchDirector.new()
	add_child(director)
	director.set_physics_process(false)
	director.configure(null, load("res://resources/arenas/open_field.tres") as ArenaDefinition, null)
	director.match_seed = int(argv[1]) if argv.size() > 1 else 1
	director.setup_match(PlaySession.load_rules("classic"))
	director.game_state.request_transition(GameState.Id.PLAYING)
	var actions: Dictionary = {}
	var switches: Dictionary = {}
	var last: Dictionary = {}
	var sizes: Dictionary = {}
	director.seal_applier.seal_completed.connect(func(id: int, cells: PackedInt32Array, _s: Dictionary, _b: Rect2i) -> void:
		var bucket := "1-5" if cells.size() <= 5 else ("6-30" if cells.size() <= 30 else ("31-100" if cells.size() <= 100 else "100+"))
		var row: Dictionary = sizes.get_or_add(id, {})
		row[bucket] = int(row.get(bucket, 0)) + 1)
	while director.time_elapsed < seconds:
		director.step(1.0 / 60.0)
		director.update_time(1.0 / 60.0)
		for entry in director.ai_scheduler.bots:
			var id: int = entry["runner"].state.id
			var brain: BotBrain = entry["brain"]
			if brain.current_action == null:
				continue
			var action := brain.current_action.action_name
			var row: Dictionary = actions.get_or_add(id, {})
			row[action] = int(row.get(action, 0)) + 1
			if last.get(id, "") != action:
				switches[id] = int(switches.get(id, 0)) + 1
				last[id] = action
	for id in actions:
		print("TRACE bot ", id, " ", BotRoster.archetype_for(id - 1, PlaySession.load_rules("classic").bot_archetypes),
				" trocas=", switches[id], " ações=", actions[id], " capturas=", sizes.get(id, {}),
				" mortes=", director.score_service.state_of(id).deaths)
	get_tree().quit(0)
