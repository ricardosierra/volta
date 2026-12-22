class_name MatchRules
extends Resource

enum WinCondition {
	TIME,
	DOMINATION,
	SURVIVAL,
	ENDLESS
}

@export var id: String = "classic"
@export var name: String = "Classic"
@export var time_limit_sec: float = 180.0
@export var bot_count: int = 3
@export var player_respawn: bool = true
@export var respawn_delay_sec: float = 2.0
@export var win_condition: WinCondition = WinCondition.TIME
@export var domination_target: float = 0.5
## game-modes.md: Domination nao tem power-ups; os demais tem.
@export var powerups_enabled: bool = true
## game-modes.md: Final Push existe em Classic e Time Attack.
@export var final_push_enabled: bool = true
## Falso em Survival: cair o último rival chama a próxima onda, não encerra a partida.
@export var ends_on_last_standing: bool = true
## Quem ocupa cada vaga de bot, em ciclo; vazio usa a composição padrão do MatchDirector.
@export var bot_archetypes: Array[String] = []
@export var rules: Array[Script] = []


## Regras a partir de qualquer configuração. Um MatchRules volta como está; um Resource
## genérico (matchmaker do servidor, testes) traz os campos como metadado.
static func from_config(config: Resource) -> MatchRules:
	if config is MatchRules:
		return config
	var out := MatchRules.new()
	out.powerups_enabled = false
	out.player_respawn = false
	out.domination_target = 0.0
	out.respawn_delay_sec = 1.5
	for key in ["time_limit_sec", "domination_target", "powerups_enabled"]:
		if config.has_meta(key):
			out.set(key, config.get_meta(key))
	out.bot_count = config.get_meta("bot_count", 0)
	out.player_respawn = config.get_meta("respawn_enabled", false)
	out.respawn_delay_sec = config.get_meta("respawn_delay", out.respawn_delay_sec)
	return out
