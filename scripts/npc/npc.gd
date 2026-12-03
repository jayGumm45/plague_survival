extends StaticBody3D
## A villager the player can talk to. Set npc_id to match a key in
## DialogueDatabase, and flip is_doctor to true on exactly one NPC instance
## in the level -- that is the villager an accusation can succeed against
## (if the player also presents the right proof; see DialogueDatabase).
##
## Day/night schedule: an NPC stands at its placed position by day. If
## use_night_position is set it moves to night_position after dark.
## `presence` can hide it entirely by day or by night.

enum Presence { ALWAYS, DAY_ONLY, NIGHT_ONLY }

@export var npc_id: String = ""
@export var display_name: String = "Villager"
@export var is_doctor: bool = false
@export var body_color: Color = Color(0.7, 0.65, 0.58)
## Visual height multiplier (mesh only; collision is unchanged).
@export var height_scale: float = 1.0
@export var presence: Presence = Presence.ALWAYS
@export var use_night_position: bool = false
@export var night_position: Vector3 = Vector3.ZERO
## Carries a lantern after dark (makes them findable at night).
@export var carries_lantern: bool = false
@export var show_name_tag: bool = true
## Stamina spent to start a conversation. Negative = the default for talking.
@export var stamina_cost: float = -1.0

const CharacterRig := preload("res://scripts/npc/character_rig.gd")
const NpcLooks := preload("res://scripts/npc/npc_looks.gd")

var _day_position: Vector3
var _vanished: bool = false
var _rig: Node3D
var _present: bool = true


func _ready() -> void:
	_day_position = position
	add_to_group("npc")

	# The villager's body: a procedural character with its own look and idle
	# animation (see npc_looks.gd / character_rig.gd).
	var look := NpcLooks.get_look(npc_id)
	look["body_color"] = body_color
	look["height_scale"] = height_scale
	look["carries_lantern"] = carries_lantern
	_rig = CharacterRig.new()
	_rig.name = "Rig"
	add_child(_rig)
	_rig.build(look)

	if show_name_tag:
		var tag := Label3D.new()
		tag.text = display_name
		tag.font_size = 28
		tag.outline_size = 8
		tag.modulate = Color(0.95, 0.92, 0.85)
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.position = Vector3(0, _rig.get_top_height() * height_scale + 0.3, 0)
		tag.visibility_range_end = 9.0
		add_child(tag)

	GameManager.period_changed.connect(_on_period_changed)
	_apply_schedule()


func _process(_delta: float) -> void:
	# Gesture while the player is talking to us.
	_rig.talking = _present and UIManager.is_talking_with(self)


## Where the camera should look while talking to them.
func get_face_position() -> Vector3:
	return _rig.get_face_position()


func get_interact_prompt() -> String:
	return "Talk to %s" % display_name


func get_stamina_cost() -> float:
	return GameManager.COST_TALK if stamina_cost < 0.0 else stamina_cost


func interact(_player: Node) -> void:
	if not _present:
		return
	var tree := DialogueDatabase.get_tree(npc_id)
	if tree.is_empty():
		push_warning("NPC '%s' has no dialogue tree for npc_id '%s'" % [display_name, npc_id])
		return
	if not UIManager.try_spend_stamina(get_stamina_cost()):
		return
	UIManager.start_dialogue(display_name, tree, self)


## Disappears until the next dawn/dusk (used by the masked figure).
func vanish() -> void:
	_vanished = true
	_apply_schedule()


func _on_period_changed(_is_night: bool) -> void:
	_vanished = false
	_apply_schedule()


func _apply_schedule() -> void:
	var night := GameManager.is_night()
	var present := presence == Presence.ALWAYS \
		or (presence == Presence.DAY_ONLY and not night) \
		or (presence == Presence.NIGHT_ONLY and night)
	_present = present and not _vanished
	position = night_position if (night and use_night_position) else _day_position
	visible = _present
	collision_layer = 1 if _present else 0
	if _present:
		add_to_group("interactable")
	elif is_in_group("interactable"):
		remove_from_group("interactable")
	if _rig:
		_rig.set_lantern_lit(night)
