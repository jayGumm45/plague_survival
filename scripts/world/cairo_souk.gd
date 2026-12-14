extends RefCounted
## The souk for Almaliq, 1345: open-air stalls under striped cloth awnings
## along the old Silk Road caravan route, written fresh for this level --
## no shared stall code with the original village's market or Messina's
## harbor quay. Reskinned from the quarter's earlier Mamluk-Cairo pass: the
## same stall footprints and clue attachments (table positions, awning
## poses) are kept so nothing the level script or dialogue system points at
## moves, but the goods on every table are now Silk Road caravan trade --
## woven carpets and kilims, glazed ceramics, bolts of raw silk -- rather
## than Mamluk cloth and produce.

const Surf := preload("res://scripts/world/surf.gd")
const Prims := preload("res://scripts/world/prims.gd")
const Furnish := preload("res://scripts/world/furnish.gd")
const Buildings := preload("res://scripts/world/cairo_buildings.gd")


## Fatima's carpet stall: a table stacked with rolled woven carpets/kilims
## under a striped awning, with a couple of hung samples (suzani-style
## bands of colour) flapping at the front. Table position and awning pose
## are unchanged from the old cloth stall so FatimaStallLedger and Fatima
## herself still line up with it.
static func cloth_stall(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> void:
	Furnish.table(parent, pos, yaw, Vector2(1.8, 0.8))
	Buildings.awning(parent, pos + Vector3(0, 0, 0.4).rotated(Vector3.UP, deg_to_rad(yaw)), yaw, 2.4, 1.6, Color(0.5, 0.2, 0.15))
	var cols := [Color(0.5, 0.1, 0.15), Color(0.1, 0.35, 0.45), Color(0.6, 0.5, 0.1), Color(0.2, 0.45, 0.4)]
	# Rolled carpets lying flat on the table, instead of upright folded bolts.
	for i in 4:
		var off := Vector3(-0.65 + i * 0.42, 0, randf_range(-0.08, 0.08)).rotated(Vector3.UP, deg_to_rad(yaw))
		var roll_h := 0.85 + float(i % 2) * 0.1
		Prims.cyl(parent, 0.13, 0.13, roll_h, Surf.color(cols[i], 0.9), pos + off + Vector3(0, 0.95, 0), Vector3(0, yaw, 90.0), 10)
	# A couple of kilims hung flat behind the rolls, like a wall display.
	for i in 2:
		var hx := -0.4 + i * 0.8
		var hoff := Vector3(hx, 0, -0.25).rotated(Vector3.UP, deg_to_rad(yaw))
		Prims.box(parent, Vector3(0.6, 0.75, 0.04), Surf.color(cols[3 - i], 0.95), pos + hoff + Vector3(0, 1.3, 0), Vector3(0, yaw, 0))
		Prims.box(parent, Vector3(0.6, 0.1, 0.04), Surf.color(cols[3 - i].darkened(0.3), 0.9), pos + hoff + Vector3(0, 1.0, 0), Vector3(0, yaw, 0))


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
## Idris the water-carrier's station. Jars retinted to a glazed
## blue-and-white Khorezmian ceramic instead of plain unglazed clay.
static func water_station(parent: Node3D, pos: Vector3) -> void:
	for i in 3:
		Furnish.jar(parent, pos + Vector3(i * 0.25 - 0.25, 0, randf_range(-0.1, 0.1)), Color(0.3, 0.42, 0.52), 0.32)
	Furnish.barrel(parent, pos + Vector3(0.6, 0, 0.1), 0.55, 0.28, false)


## A fruit and vegetable stall under a green-striped awning, added to fill
## out the souk -- the caravan route still brings fresh produce in from the
## oasis towns even as the city empties.
static func fruit_stall(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> void:
	Furnish.table(parent, pos, yaw, Vector2(1.6, 0.8))
	Buildings.awning(parent, pos + Vector3(0, 0, 0.35).rotated(Vector3.UP, deg_to_rad(yaw)), yaw, 2.2, 1.5, Color(0.35, 0.45, 0.2))
	for i in 3:
		var off := Vector3(-0.5 + i * 0.5, 0.78, -0.1).rotated(Vector3.UP, deg_to_rad(yaw))
		Furnish.cabbage(parent, pos + off, Color(0.3, 0.5, 0.25), 0.8)
	Furnish.sack(parent, pos + Vector3(0.6, 0, -0.5).rotated(Vector3.UP, deg_to_rad(yaw)), Color(0.8, 0.55, 0.15), 0.24)


## A low ashlar curb ring around the public well, so it reads as a built
## wellhead rather than a bare cylinder standing alone in the paving.
## A thin turquoise tile band runs around the rim -- the same glazed-tile
## accent as the citadel's banded minaret, carried down into the souk.
static func well_curb(parent: Node3D, pos: Vector3) -> void:
	var stone := Surf.p("ashlar_pale")
	var turquoise := Surf.color(Color(0.1, 0.45, 0.48), 0.4, 0.0, 0.1)
	Prims.cyl(parent, 1.35, 1.4, 0.18, stone, pos + Vector3(0, 0.09, 0), Vector3.ZERO, 16)
	Prims.cyl(parent, 1.4, 1.41, 0.05, turquoise, pos + Vector3(0, 0.155, 0), Vector3.ZERO, 16)
	for i in 4:
		var ang := TAU * float(i) / 4.0 + 0.4
		var p := pos + Vector3(cos(ang), 0, sin(ang)) * 1.15
		Furnish.jar(parent, p, Color(0.3, 0.42, 0.52), 0.26)


## A potter's/ceramics stall: glazed jars and bowls of varied size and
## colour laid out on a table and spilling onto a mat beside it, under a
## plain awning -- Silk Road caravan goods rather than Mamluk market fare.
static func ceramics_stall(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> void:
	Furnish.table(parent, pos, yaw, Vector2(1.5, 0.75))
	Buildings.awning(parent, pos + Vector3(0, 0, 0.32).rotated(Vector3.UP, deg_to_rad(yaw)), yaw, 2.1, 1.4, Color(0.45, 0.3, 0.15))
	var glazes := [Color(0.25, 0.4, 0.5), Color(0.5, 0.25, 0.15), Color(0.3, 0.45, 0.3), Color(0.55, 0.42, 0.18)]
	for i in 5:
		var off := Vector3(-0.55 + i * 0.28, 0, randf_range(-0.08, 0.08)).rotated(Vector3.UP, deg_to_rad(yaw))
		Furnish.jar(parent, pos + off, glazes[i % glazes.size()], randf_range(0.18, 0.3))
	Furnish.rug(parent, pos + Vector3(0.9, 0, 0.1).rotated(Vector3.UP, deg_to_rad(yaw)), yaw, Vector2(0.8, 0.8), Color(0.4, 0.3, 0.2))
	for i in 3:
		var p := pos + Vector3(0.7 + randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.3)).rotated(Vector3.UP, deg_to_rad(yaw))
		Furnish.jar(parent, p, glazes[(i + 2) % glazes.size()], randf_range(0.14, 0.22))


## A silk merchant's stall: upright bolts of brightly dyed silk standing in
## a rack, with a few loose folded lengths on the table -- the single most
## iconic Silk Road good, and a deliberate contrast with Fatima's heavier
## woven carpets.
static func silk_bolts_stall(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> void:
	Furnish.table(parent, pos, yaw, Vector2(1.3, 0.7))
	Buildings.awning(parent, pos + Vector3(0, 0, 0.3).rotated(Vector3.UP, deg_to_rad(yaw)), yaw, 1.9, 1.3, Color(0.55, 0.15, 0.4))
	var silks := [Color(0.75, 0.15, 0.35), Color(0.15, 0.3, 0.65), Color(0.85, 0.65, 0.1), Color(0.3, 0.6, 0.45), Color(0.55, 0.2, 0.55)]
	for i in 5:
		var off := Vector3(-0.5 + i * 0.25, 0, -0.35).rotated(Vector3.UP, deg_to_rad(yaw))
		var h := randf_range(0.9, 1.15)
		Prims.cyl(parent, 0.05, 0.06, h, Surf.color(silks[i], 0.35, 0.0, 0.15), pos + off + Vector3(0, h * 0.5 + 0.78, 0), Vector3(0, yaw, 0), 8)
	for i in 2:
		var fold_off := Vector3(-0.2 + i * 0.4, 0.86, 0.1).rotated(Vector3.UP, deg_to_rad(yaw))
		Prims.box(parent, Vector3(0.5, 0.08, 0.3), Surf.color(silks[(i + 2) % silks.size()], 0.3, 0.0, 0.12), pos + fold_off, Vector3(0, yaw, 0))


## A simple two-humped Bactrian camel, kneeling and tethered -- decorative
## only (no script, not an NPC), for the souk and caravanserai. Built from
## the same capsule/sphere primitives as `furnish.gd`'s horse, just with a
## longer neck, a double hump, and folded legs.
static func camel(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0, yaw, 0)
	parent.add_child(holder)
	var coat := Surf.color(Color(0.62, 0.5, 0.36), 0.9)
	var dark := Surf.color(Color(0.3, 0.24, 0.17), 0.9)
	# Kneeling body, low to the ground, folded legs tucked beneath.
	Prims.sph(holder, 0.42, coat, Vector3(0, 0.55, 0), Vector3(1.1, 0.85, 2.1))
	for hx in [-0.22, 0.22]:
		Prims.sph(holder, 0.26, coat, Vector3(hx * 0.0, 0.92, hx * 2.2), Vector3(0.9, 1.0, 0.75))
	# Long neck rising from the shoulders to a lowered, grazing head.
	var neck := Node3D.new()
	neck.position = Vector3(0, 0.78, -0.55)
	neck.rotation_degrees = Vector3(35.0, 0, 0)
	holder.add_child(neck)
	Prims.capsule(neck, 0.13, 0.9, coat, Vector3(0, 0.45, 0))
	var head := Node3D.new()
	head.position = Vector3(0, 0.88, -0.1)
	head.rotation_degrees = Vector3(20.0, 0, 0)
	neck.add_child(head)
	Prims.capsule(head, 0.1, 0.42, coat, Vector3(0, 0.08, -0.1), Vector3(80, 0, 0))
	Prims.sph(head, 0.06, dark, Vector3(0, -0.02, -0.34), Vector3(1, 0.9, 1))
	# Folded forelegs, tucked under the kneeling body.
	for sx in [-1.0, 1.0]:
		Prims.cyl(holder, 0.08, 0.08, 0.5, coat, Vector3(sx * 0.2, 0.22, -0.3), Vector3(0, 0, sx * 70.0), 8)
		Prims.cyl(holder, 0.08, 0.08, 0.5, coat, Vector3(sx * 0.2, 0.22, 0.3), Vector3(0, 0, sx * 70.0), 8)
	Prims.solid(holder, Vector3(0.9, 1.1, 2.2), Vector3(0, 0.55, 0))


## A short wooden tether post with a loop of rope -- stand-in hitching
## point for the camel/caravan goods beside the caravanserai.
static func tether_post(parent: Node3D, pos: Vector3) -> void:
	Prims.cyl(parent, 0.05, 0.06, 0.7, Surf.p("oak"), pos + Vector3(0, 0.35, 0), Vector3.ZERO, 8, false, true)
	Prims.torus(parent, 0.03, 0.08, Surf.color(Color(0.45, 0.38, 0.25), 0.9), pos + Vector3(0, 0.55, 0), Vector3(90, 0, 0))
