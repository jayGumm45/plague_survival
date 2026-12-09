extends StaticBody3D
## A hidden lever (a loose flagstone, a stuck brick, a false book spine --
## the flavor text is set per-instance) that opens a secret passage: it
## slides a CSGBox3D "door" placed elsewhere in the level up and out of the
## way, and disables its collision, so the player can walk through.
##
## Used by level variants that want a discoverable hidden room. The
## original level never places one of these, so it never shows up there.

@export var display_name: String = "Loose Flagstone"
@export var prompt: String = "Press the loose flagstone"
## The CSGBox3D (or any Node3D with `visible` / `use_collision`) to open.
@export var door_path: NodePath
## Granted once, the moment the passage opens (not proof -- just flavor).
@export var found_clue: String = ""
@export var size: Vector3 = Vector3(0.4, 0.08, 0.4)
@export var color: Color = Color(0.4, 0.38, 0.35)

var _opened: bool = false


func _ready() -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	add_child(col)

	var box := BoxMesh.new()
	box.size = size
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	mesh.material_override = mat
	add_child(mesh)

	add_to_group("interactable")


func get_interact_prompt() -> String:
	return "" if _opened else prompt


func get_stamina_cost() -> float:
	return 0.0


func interact(_player: Node) -> void:
	if _opened:
		return
	_opened = true
	remove_from_group("interactable")
	UIManager.show_toast("A grinding of stone -- somewhere nearby, a hidden way has opened.")
	AudioManager.play("slam", 0.7, -6.0)
	if found_clue != "":
		JournalManager.add_clue(found_clue)
	var door := get_node_or_null(door_path)
	if door == null:
		return
	var tween := create_tween()
	tween.tween_property(door, "position:y", door.position.y + 4.0, 1.4).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func():
		door.visible = false
		if "use_collision" in door:
			door.use_collision = false)
