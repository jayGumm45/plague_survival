extends RefCounted
## The souk for Cairo, 1347-1348: open-air stalls under striped cloth
## awnings, written fresh for this level -- no shared stall code with
## the original village's market or Messina's harbor quay.

const Surf := preload("res://scripts/world/surf.gd")
const Prims := preload("res://scripts/world/prims.gd")
const Furnish := preload("res://scripts/world/furnish.gd")
const Buildings := preload("res://scripts/world/cairo_buildings.gd")


## Fatima's cloth stall: a table of folded bolts under a red-striped
## awning, with a few hung samples flapping at the front.
static func cloth_stall(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> void:
	Furnish.table(parent, pos, yaw, Vector2(1.8, 0.8))
	Buildings.awning(parent, pos + Vector3(0, 0, 0.4).rotated(Vector3.UP, deg_to_rad(yaw)), yaw, 2.4, 1.6, Color(0.55, 0.18, 0.18))
	var cols := [Color(0.5, 0.1, 0.15), Color(0.15, 0.3, 0.5), Color(0.6, 0.5, 0.1), Color(0.3, 0.5, 0.3)]
	for i in 4:
		var off := Vector3(-0.7 + i * 0.45, 0, 0.0).rotated(Vector3.UP, deg_to_rad(yaw))
		Prims.box(parent, Vector3(0.35, 0.5, 0.08), Surf.color(cols[i], 0.95), pos + off + Vector3(0, 0.9, 0))


## Ibrahim's scribe kiosk: a small writing table, a stool, and a stack
## of ledgers under a plain awning.
static func scribe_kiosk(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> void:
	Furnish.table(parent, pos, yaw, Vector2(1.4, 0.7))
	Furnish.stool(parent, pos + Vector3(0, 0, -0.5).rotated(Vector3.UP, deg_to_rad(yaw)))
	Buildings.awning(parent, pos + Vector3(0, 0, 0.3).rotated(Vector3.UP, deg_to_rad(yaw)), yaw, 2.0, 1.4, Color(0.5, 0.45, 0.3))
	Furnish.book_stack(parent, pos + Vector3(0.3, 0.83, 0.0))


## A small pile of grain/spice sacks, loose in the souk.
static func spice_sacks(parent: Node3D, pos: Vector3) -> void:
	for i in 3:
		Furnish.sack(parent, pos + Vector3(i * 0.4 - 0.4, 0, randf_range(-0.1, 0.1)), Color(0.75, 0.5, 0.2).lerp(Color(0.6, 0.3, 0.15), randf()), 0.26)


## A couple of water jars and a small cart by the public well, for
## Idris the water-carrier's station.
static func water_station(parent: Node3D, pos: Vector3) -> void:
	for i in 3:
		Furnish.jar(parent, pos + Vector3(i * 0.25 - 0.25, 0, randf_range(-0.1, 0.1)), Color(0.55, 0.38, 0.24), 0.32)
	Furnish.barrel(parent, pos + Vector3(0.6, 0, 0.1), 0.55, 0.28, false)
