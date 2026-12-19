extends RefCounted
class_name NightDialogue
## Per-night dialogue variants. Each night (1, 2, 3) a villager can open with
## a different greeting that fits where they are and what has happened
## by then. The data lives in one file per level:
##
##   NODES = { npc_id: { "night1": {...}, "night2": {...}, "night3": {...}, extra_node_id: {...} } }
##
## Every node uses the normal DialogueDatabase node format. DialogueDatabase.get_tree()
## layers these nodes over the villager's base tree, and DialoguePanel opens
## "night1" / "night2" / "night3" (when it exists) in place of the generic
## "night" node, falling back to "night" and then "start".
##
## RULE: a night node must keep every clue-granting / accusing choice that the
## villager's base "night" (or "start") node offers, so no clue is lost to a
## night variant. Add flavour choices on top; use {"text": "(Back)", "next": "start"}
## to return to the greeting for the current night.

const _SOURCES := {
	"original": preload("res://scripts/data/night_dialogue_original.gd"),
	"hard": preload("res://scripts/data/night_dialogue_hard.gd"),
	"secret": preload("res://scripts/data/night_dialogue_secret.gd"),
}


static func get_nodes(level_id: String, npc_id: String) -> Dictionary:
	if not _SOURCES.has(level_id):
		return {}
	var data: Dictionary = _SOURCES[level_id].NODES
	return data.get(npc_id, {})


## Every level's whole table, for tests: { level_id: { npc_id: { node_id: node } } }
static func all_data() -> Dictionary:
	var out := {}
	for id in _SOURCES:
		out[id] = _SOURCES[id].NODES
	return out
