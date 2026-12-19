extends StaticBody3D
## A bed, cot, pallet or divan you can sleep in. Built by Furnish.bed() /
## Furnish.divan() as the piece's collider, so every bed placed in any
## building becomes a place to rest. Free to use (no stamina cost). Opens the
## level's bed tree from DialogueDatabase (see DialogueDatabase.bed_tree_id)
## with the usual "sleep until nightfall / dawn / four hours" choices.

var display_name: String = "Cot"
var prompt: String = "Sleep on the cot"


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	add_to_group("interactable")
	add_to_group("bed")


func get_interact_prompt() -> String:
	return prompt


func get_stamina_cost() -> float:
	return 0.0


func interact(_player: Node) -> void:
	var tree := DialogueDatabase.get_object_tree(DialogueDatabase.bed_tree_id())
	if tree.is_empty():
		push_warning("No bed tree for level '%s'" % LevelManager.current_level_id)
		return
	UIManager.start_dialogue(display_name, tree, self)
