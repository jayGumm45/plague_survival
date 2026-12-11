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


## A fruit and vegetable stall under a green-striped awning, added to fill
## out the souk -- date palms nearby, so fresh produce still comes in from
## the oases even as the city empties.
static func fruit_stall(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> void:
	Furnish.table(parent, pos, yaw, Vector2(1.6, 0.8))
	Buildings.awning(parent, pos + Vector3(0, 0, 0.35).rotated(Vector3.UP, deg_to_rad(yaw)), yaw, 2.2, 1.5, Color(0.35, 0.45, 0.2))
	for i in 3:
		var off := Vector3(-0.5 + i * 0.5, 0.78, -0.1).rotated(Vector3.UP, deg_to_rad(yaw))
		Furnish.cabbage(parent, pos + off, Color(0.3, 0.5, 0.25), 0.8)
	Furnish.sack(parent, pos + Vector3(0.6, 0, -0.5).rotated(Vector3.UP, deg_to_rad(yaw)), Color(0.8, 0.55, 0.15), 0.24)


## A low ashlar curb ring around the public well, so it reads as a built
## wellhead rather than a bare cylinder standing alone in the paving.
static func well_curb(parent: Node3D, pos: Vector3) -> void:
	var stone := Surf.p("ashlar_pale")
	Prims.cyl(parent, 1.35, 1.4, 0.18, stone, pos + Vector3(0, 0.09, 0), Vector3.ZERO, 16)
	for i in 4:
		var ang := TAU * float(i) / 4.0 + 0.4
		var p := pos + Vector3(cos(ang), 0, sin(ang)) * 1.15
		Furnish.jar(parent, p, Color(0.5, 0.35, 0.22), 0.26)
