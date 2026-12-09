extends Node
## Autoload singleton: remembers which level (village variant) the player
## picked on the level-select screen, so a restart or an "End Screen ->
## Try Again" reload stays on the same level. Pure bookkeeping -- it owns
## no gameplay rules of its own; those live in each level's own scene and
## in DialogueDatabase (see LevelDatabase for the full list of levels).

var current_level_id: String = "original"


func set_current(id: String) -> void:
	current_level_id = id


func get_current() -> Dictionary:
	return LevelDatabase.get_level(current_level_id)
