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
## Opt-in ambient "milling about" behaviour: when idle (not talking, not
## actively yielding to the player), drifts in a slow, smooth random walk
## within `wander_radius` metres of its placed spot, then eases back toward
## a new nearby point. Off by default -- every existing NPC in every level
## (Messina, the original village, and every Cairo/Almaliq NPC not
## explicitly opted in) is completely unaffected. Purely local wandering;
## no navmesh/pathfinding, so keep radii small enough to stay clear of
## walls, stalls, and the citadel ramp.
@export var wanders: bool = false
@export var wander_radius: float = 2.0
@export var wander_speed: float = 0.5

const CharacterRig := preload("res://scripts/npc/character_rig.gd")
const NpcLooks := preload("res://scripts/npc/npc_looks.gd")

## How close the player has to be (centre to centre) before a villager steps
## back out of their way -- just inside the sum of the two capsule radii
## (player 0.4 + this NPC's 0.35), so it triggers right as they'd otherwise
## block the player's path, e.g. through a doorway.
const YIELD_RADIUS: float = 0.9
## How far a villager steps back, at most.
const YIELD_DISTANCE: float = 0.55
const YIELD_IN_SPEED: float = 3.2
const YIELD_OUT_SPEED: float = 1.4

var _day_position: Vector3
var _day_yaw: float = 0.0
var _base_position: Vector3
var _yield_offset: Vector3 = Vector3.ZERO
var _player: Node3D
var _vanished: bool = false
var _rig: Node3D
var _present: bool = true

# -- Wander state (only ever touched when `wanders` is true) --
var _wander_offset: Vector3 = Vector3.ZERO
var _wander_target: Vector3 = Vector3.ZERO
var _wander_pause: float = 0.0


func _ready() -> void:
	_day_position = position
	_day_yaw = rotation_degrees.y
	_base_position = position
	_player = get_tree().get_first_node_in_group("player")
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


func _process(delta: float) -> void:
	# Gesture while the player is talking to us.
	_rig.talking = _present and UIManager.is_talking_with(self)
	_update_yield(delta)
	_update_wander(delta)
	position = _base_position + _wander_offset + _yield_offset


## Steps back out of the player's way on contact -- mainly so a villager
## standing near a doorway doesn't permanently block it -- then eases back
## to their placed spot once the player isn't pressed up against them.
## Suspended while they're the one being talked to, so they don't edge away
## mid-conversation. Only updates `_yield_offset`; `_process` combines it
## with `_wander_offset` and applies the final position, so yielding still
## works exactly the same for a wandering NPC as for a stationary one.
func _update_yield(delta: float) -> void:
	var target := Vector3.ZERO
	if _present and _player and not UIManager.is_talking_with(self):
		var to_npc := global_position - _player.global_position
		to_npc.y = 0.0
		var dist := to_npc.length()
		if dist < YIELD_RADIUS:
			var away := to_npc / dist if dist > 0.001 else Vector3.FORWARD
			target = away * YIELD_DISTANCE
	var speed := YIELD_IN_SPEED if target.length() > _yield_offset.length() else YIELD_OUT_SPEED
	_yield_offset = _yield_offset.move_toward(target, speed * delta)


## Opt-in ambient wandering (see `wanders` above): a slow, local random
## walk around the NPC's placed spot, added on top of (never instead of)
## the yield system above. Cheap early-return keeps this a no-op for every
## NPC that doesn't opt in -- i.e. every NPC in Level 1/Messina and most of
## Level 3 -- so it can't regress performance there.
func _update_wander(delta: float) -> void:
	if not wanders:
		return
	if not _present or (_player and UIManager.is_talking_with(self)):
		return
	# Pause wandering (but keep whatever offset we're at) while actively
	# stepping back from the player -- the yield system still applies on
	# top regardless, so the NPC still steps aside correctly either way.
	if _yield_offset.length() > 0.05:
		return
	if _wander_offset.distance_to(_wander_target) < 0.12:
		_wander_pause -= delta
		if _wander_pause <= 0.0:
			var ang := randf() * TAU
			var r := randf_range(wander_radius * 0.3, wander_radius)
			_wander_target = Vector3(cos(ang) * r, 0.0, sin(ang) * r)
			_wander_pause = randf_range(1.5, 4.5)
		return
	var step := wander_speed * delta
	var to_target := _wander_target - _wander_offset
	if to_target.length() <= step:
		_wander_offset = _wander_target
	else:
		var dir := to_target.normalized()
		_wander_offset += dir * step
		# Smooth turn to face the direction of travel.
		var target_yaw := atan2(dir.x, dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 3.0, 0.0, 1.0))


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
	_base_position = night_position if (night and use_night_position) else _day_position
	# A per-night schedule entry (scripts/data/night_schedule_*.gd) beats the
	# scene's single night_position: villagers keep different hours each night.
	rotation_degrees.y = _day_yaw
	if night:
		var entry := NightSchedule.get_override(LevelManager.current_level_id, npc_id, GameManager.get_night_number())
		if entry.has("present"):
			present = bool(entry["present"])
		if entry.has("pos"):
			_base_position = entry["pos"]
		if entry.has("yaw"):
			rotation_degrees.y = float(entry["yaw"])
	_present = present and not _vanished
	if not _present:
		_yield_offset = Vector3.ZERO
		_wander_offset = Vector3.ZERO
		_wander_target = Vector3.ZERO
	position = _base_position + _wander_offset + _yield_offset
	visible = _present
	collision_layer = 1 if _present else 0
	if _present:
		add_to_group("interactable")
	elif is_in_group("interactable"):
		remove_from_group("interactable")
	if _rig:
		_rig.set_lantern_lit(night)
