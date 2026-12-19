extends RefCounted
class_name NightSchedule
## Where each villager is on each of the three nights. By day an NPC stands at
## the spot it was placed at in the level scene. After dark it uses, in this
## order: the entry here for the current night, else the scene's own
## night_position (if use_night_position), else its day spot.
##
## One file per level (scripts/data/night_schedule_<level_id>.gd):
##
##   DATA = {
##       npc_id: {
##           1: {"pos": Vector3(x, 0, z)},                    # night 1: stand here
##           2: {"present": false},                           # night 2: nowhere to be found
##           3: {"pos": Vector3(x, 0, z), "yaw": 90.0},       # night 3: here, facing yaw degrees
##       },
##   }
##
## Keys per night entry (all optional): "pos" (world position, y = 0),
## "present" (false hides them for the whole night), "yaw" (facing, degrees).
## A night that isn't listed falls back to the scene's own night behaviour.

const _SOURCES := {
	"original": preload("res://scripts/data/night_schedule_original.gd"),
	"hard": preload("res://scripts/data/night_schedule_hard.gd"),
	"secret": preload("res://scripts/data/night_schedule_secret.gd"),
}


static func get_override(level_id: String, npc_id: String, night: int) -> Dictionary:
	if not _SOURCES.has(level_id):
		return {}
	var data: Dictionary = _SOURCES[level_id].DATA
	var per_npc: Dictionary = data.get(npc_id, {})
	return per_npc.get(night, {})


static func all_data() -> Dictionary:
	var out := {}
	for id in _SOURCES:
		out[id] = _SOURCES[id].DATA
	return out
