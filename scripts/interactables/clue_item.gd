extends StaticBody3D
## A hidden document / physical clue lying in the world. On interact it is
## added to the journal (see JournalManager) and then hides itself.

@export var clue_id: String = ""
@export var prompt_text: String = "Pick up"

var _collected: bool = false


func _ready() -> void:
	add_to_group("interactable")
	if JournalManager.has_clue(clue_id):
		_mark_collected()


func get_interact_prompt() -> String:
	if _collected:
		return ""
	return prompt_text


func get_stamina_cost() -> float:
	return 0.0 if _collected else GameManager.COST_PICKUP


func interact(_player: Node) -> void:
	if _collected:
		return
	if JournalManager.has_clue(clue_id):
		_mark_collected()
		return
	if not UIManager.try_spend_stamina(GameManager.COST_PICKUP):
		return
	if JournalManager.add_clue(clue_id):
		_mark_collected()


func _mark_collected() -> void:
	_collected = true
	visible = false
	collision_layer = 0
	remove_from_group("interactable")
