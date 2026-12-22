class_name BotProfile
extends Resource

@export var difficulty_level: String = "rookie"
@export_range(0.0, 1.0) var risk_tolerance: float = 0.3
@export_range(0.0, 1.0) var aggression: float = 0.15
@export_enum("nearest", "weakest", "leader", "revenge") var target_selection: String = "nearest"
@export_enum("frontier", "deep", "contested") var expansion_preference: String = "frontier"
@export_range(0.0, 1.0) var enemy_awareness: float = 0.3
@export_range(0.0, 1.0) var escape_threshold: float = 0.6
@export var reaction_delay_ms: float = 300.0
@export var error_rate: float = 0.2
@export_range(2, 12) var patrol_radius_cells: int = 5

@export var weight_expand_frontier: float = 1.0
@export var weight_expand_deep: float = 1.0
@export var weight_steal_from: float = 0.5
@export var weight_intercept: float = 0.2
@export var weight_flee_home: float = 1.5
@export var weight_seal_now: float = 2.0
@export var weight_patrol_border: float = 0.5
@export var weight_collect: float = 1.0
