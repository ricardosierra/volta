extends GutTest

## Combate e eliminação contra as regras numeradas de `docs/gameplay/rules.md` §5 e §6.
##
## O usuário relatou que o jogo "não está matando outros jogadores": `CollisionResolver` e
## `EliminationService` existiam mas nunca eram chamados por `MatchDirector.step()` — havia
## só o comentário `# 4. detect collisions`. Estes testes jogam de verdade, pelo director.

const CELL: float = 16.0

var director: MatchDirector


func before_each() -> void:
	var definition := ArenaDefinition.new()
	definition.width_cells = 40
	definition.height_cells = 40
	definition.cell_size = CELL
	definition.spawn_points = [Vector2(320.0, 320.0), Vector2(160.0, 160.0)]

	director = MatchDirector.new()
	add_child_autofree(director)
	director.arena = Arena.new(definition)

	var mode := Resource.new()
	mode.set_meta("bot_count", 1)
	director.setup_match(mode)


func _center(cx: int, cy: int) -> Vector2:
	return Vector2(float(cx) * CELL + CELL * 0.5, float(cy) * CELL + CELL * 0.5)


func _put(runner: Runner, cx: int, cy: int) -> void:
	runner.state.position = _center(cx, cy)


## Marca celulas de Arc de um runner direto na grade, sem depender de trajeto.
func _paint_arc(runner_id: int, cells: Array) -> void:
	var tracker: ArcTracker = director._trackers[runner_id]
	for i in range(cells.size() - 1):
		tracker.mark(cells[i], cells[i + 1])


func test_r5_1_cortar_o_arc_mata_o_DONO_do_arco_nao_quem_pisou() -> void:
	var player := director.player_runner
	var bot := director.runners[1]

	# O bot desenhou um Arc; o jogador pisa nele.
	bot.state.fsm_state = RunnerState.State.DRAWING_TRAIL
	_paint_arc(bot.state.id, [Vector2i(30, 30), Vector2i(30, 34)])
	_put(player, 30, 32)

	director._resolve_combat()

	assert_eq(bot.state.fsm_state, RunnerState.State.ELIMINATED,
		"R5.1: quem morre e o dono do Arc pisado")
	assert_ne(player.state.fsm_state, RunnerState.State.ELIMINATED,
		"quem pisou no Arc alheio nao morre")


func test_r5_2_pisar_no_proprio_arc_nao_mata_da_backwash() -> void:
	var player := director.player_runner
	player.state.fsm_state = RunnerState.State.DRAWING_TRAIL
	_paint_arc(player.state.id, [Vector2i(30, 30), Vector2i(30, 34)])
	_put(player, 30, 32)

	watch_signals(director)
	director._resolve_combat()

	assert_ne(player.state.fsm_state, RunnerState.State.ELIMINATED,
		"R5.2: o proprio Arc nunca mata")
	assert_signal_emitted(director, "runner_backwashed", "R6.1: deveria ter dado Backwash")


func test_r6_3_backwash_apaga_o_arc_inteiro() -> void:
	var player := director.player_runner
	player.state.fsm_state = RunnerState.State.DRAWING_TRAIL
	_paint_arc(player.state.id, [Vector2i(30, 30), Vector2i(30, 34)])
	_put(player, 30, 32)

	director._resolve_combat()

	var tracker: ArcTracker = director._trackers[player.state.id]
	assert_eq(tracker.length(), 0, "R6.3: o Arc inteiro e apagado, nada e capturado")


func test_r5_4_morte_mutua_mata_os_dois_e_ninguem_leva_credito() -> void:
	var player := director.player_runner
	var bot := director.runners[1]
	player.state.fsm_state = RunnerState.State.DRAWING_TRAIL
	bot.state.fsm_state = RunnerState.State.DRAWING_TRAIL

	# Cada um desenha um Arc e pisa no do outro no MESMO tick.
	_paint_arc(player.state.id, [Vector2i(20, 20), Vector2i(20, 24)])
	_paint_arc(bot.state.id, [Vector2i(25, 25), Vector2i(25, 29)])
	_put(bot, 20, 22)
	_put(player, 25, 27)

	var creditos: Array = []
	director.runner_died.connect(func(_v: int, killer: int, _c: int) -> void: creditos.append(killer))

	director._resolve_combat()

	assert_eq(player.state.fsm_state, RunnerState.State.ELIMINATED, "R5.4: os dois morrem")
	assert_eq(bot.state.fsm_state, RunnerState.State.ELIMINATED, "R5.4: os dois morrem")
	for killer in creditos:
		assert_eq(killer, -1, "R5.4: nenhum dos dois recebe credito de Break")


func test_r5_5_o_claim_do_morto_vira_neutro_nao_vai_para_o_matador() -> void:
	var player := director.player_runner
	var bot := director.runners[1]
	var claim_do_matador_antes := director.grid.claim_cells(player.state.id)

	bot.state.fsm_state = RunnerState.State.DRAWING_TRAIL
	_paint_arc(bot.state.id, [Vector2i(30, 30), Vector2i(30, 34)])
	_put(player, 30, 32)

	director._resolve_combat()

	assert_eq(director.grid.claim_cells(bot.state.id), 0,
		"R5.5: o Claim do morto vira neutro")
	assert_eq(director.grid.claim_cells(player.state.id), claim_do_matador_antes,
		"R5.5: territorio NAO vai para o matador — so se conquista selando")


func test_r5_7_runner_ja_eliminado_nao_morre_de_novo() -> void:
	var player := director.player_runner
	var bot := director.runners[1]
	bot.state.fsm_state = RunnerState.State.ELIMINATED

	_paint_arc(bot.state.id, [Vector2i(30, 30), Vector2i(30, 34)])
	_put(player, 30, 32)

	var mortes: int = 0
	director.runner_died.connect(func(_v: int, _k: int, _c: int) -> void: mortes += 1)
	director._resolve_combat()

	assert_eq(mortes, 0, "quem ja esta eliminado nao pode morrer de novo")
