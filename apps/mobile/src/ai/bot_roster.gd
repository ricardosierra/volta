class_name BotRoster
extends RefCounted

## Quem ocupa cada vaga de bot. A composição vem do modo (MatchRules.bot_archetypes); sem
## ela, os quatro arquétipos base se revezam.

const DIR: String = "res://resources/config/bots/archetypes/"
const ROOKIE: String = "res://resources/config/bots/rookie.tres"
const DEFAULT: Array[String] = ["grazer", "raider", "warden", "hunter"]


static func archetype_for(index: int, composition: Array[String] = []) -> String:
	var names := DEFAULT if composition.is_empty() else composition
	return names[index % names.size()]


static func profile_for(index: int, composition: Array[String] = []) -> BotProfile:
	var archetype := archetype_for(index, composition)
	var loaded := load(ROOKIE if archetype == "rookie" else "%s%s.tres" % [DIR, archetype]) as BotProfile
	return loaded if loaded else BotProfile.new()
