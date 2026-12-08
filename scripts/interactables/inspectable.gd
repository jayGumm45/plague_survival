extends StaticBody3D
## Something in the world you examine: a book, a slate, an oven, a cot.
## Opens an object tree from DialogueDatabase (get_object_tree) in the
## dialogue box. Builds its own collision box (and optional visible box)
## from `size`, so a level only needs a bare StaticBody3D with this script.

enum Presence { ALWAYS, DAY_ONLY, NIGHT_ONLY }

@export var display_name: String = "Object"
@export var prompt: String = "Examine"
@export var tree_id: String = ""
@export var size: Vector3 = Vector3(0.5, 0.5, 0.5)
@export var color: Color = Color(0.5, 0.4, 0.3)
@export var show_mesh: bool = true
@export var presence: Presence = Presence.ALWAYS
## If alpha > 0, a small light of this colour glows from the object.
@export var glow_color: Color = Color(0, 0, 0, 0)
## Stamina spent when examined. Negative = the default for examining
## things; set 0 for places that let you recover (the cot, the pew).
@export var stamina_cost: float = -1.0

var _present: bool = true


func _ready() -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	add_child(col)

	if show_mesh:
		var box := BoxMesh.new()
		box.size = size
		var mesh := MeshInstance3D.new()
		mesh.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.85
		mesh.material_override = mat
		add_child(mesh)

	if glow_color.a > 0.0:
		var light := OmniLight3D.new()
		light.light_color = Color(glow_color.r, glow_color.g, glow_color.b)
		light.light_energy = glow_color.a
		light.omni_range = 2.5
		light.position = Vector3(0, size.y * 0.5 + 0.2, 0)
		add_child(light)

	GameManager.period_changed.connect(func(_n): _apply_presence())
	_apply_presence()


func get_interact_prompt() -> String:
	return prompt


func get_stamina_cost() -> float:
	return GameManager.COST_EXAMINE if stamina_cost < 0.0 else stamina_cost


func interact(_player: Node) -> void:
	if not _present:
		return
	var tree := DialogueDatabase.get_object_tree(tree_id)
	if tree.is_empty():
		push_warning("Inspectable '%s' has no object tree '%s'" % [display_name, tree_id])
		return
	if not UIManager.try_spend_stamina(get_stamina_cost()):
		return
	if not UIManager.try_close_up(tree_id):
		UIManager.start_dialogue(display_name, tree, self)


func _apply_presence() -> void:
	var night := GameManager.is_night()
	_present = presence == Presence.ALWAYS \
		or (presence == Presence.DAY_ONLY and not night) \
		or (presence == Presence.NIGHT_ONLY and night)
	visible = _present
	collision_layer = 1 if _present else 0
	if _present:
		add_to_group("interactable")
	elif is_in_group("interactable"):
		remove_from_group("interactable")
