extends RefCounted
class_name LevelDatabase
## Static data store describing every selectable level. Not an autoload --
## referenced directly as LevelDatabase.LEVELS, since class_name scripts are
## globally available in Godot 4.
##
## Each level is its own scene (a copy of the original Village.tscn with a
## different villager flagged `is_doctor`, and -- for some levels -- extra
## NPCs or a hidden passage). The original level's entry simply points at
## the untouched `Village.tscn`, so picking it reproduces exactly the
## original, hardcoded game.
##
## To add a level: duplicate a Village_*.tscn, change which NPC has
## `is_doctor = true`, give that NPC a `DOCTOR_PROOF` entry plus `confess`
## / `confess2` nodes in DialogueDatabase, and add an entry here.

const LEVELS: Array[Dictionary] = [
	{
		"id": "original",
		"title": "The Original Village",
		"subtitle": "The classic run",
		"description": "Seven suspects, one secret healer. Exactly as the village has always been -- nothing added, nothing changed.",
		"scene_path": "res://scenes/levels/Village.tscn",
		"is_default": true,
	},
	{
		"id": "hard",
		"title": "The Port of Messina, 1347",
		"subtitle": "Where the plague first came ashore",
		"description": "A Genoese galley has just made landfall, and the harbor is unraveling. Twelve suspects, a crowded quay of sailors and refugees, and a secret healer who isn't a name on anyone's ledger.",
		"scene_path": "res://scenes/levels/Village_Hard.tscn",
		"is_default": false,
	},
	{
		"id": "secret",
		"title": "The Bazaars of Almaliq, 1345",
		"subtitle": "Winter in a caravan city gone quiet",
		"description": "The Khan has fled east to Qayaliq and left the city to its qadis, its priests, and its dead. Twelve suspects, a hidden cellar behind a collapsed courtyard wall, and a healer who has been hiding in the most ordinary trade in the city.",
		"scene_path": "res://scenes/levels/Village_Secret.tscn",
		"is_default": false,
	},
]


static func get_default() -> Dictionary:
	for level in LEVELS:
		if level.get("is_default", false):
			return level
	return LEVELS[0]


static func get_level(id: String) -> Dictionary:
	for level in LEVELS:
		if level.get("id") == id:
			return level
	return get_default()
