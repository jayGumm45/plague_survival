extends Node3D
## Procedural world for "The Port of Messina, 1347": a Genoese galley has
## just made landfall and the harbor is unraveling. Built entirely from
## scratch for this level -- sun-bleached plaster and ashlar, low
## terracotta roofs, a working stone quay with moored galleys, cypress
## and olive trees -- instead of reusing the original village's look.

const Surf := preload("res://scripts/world/surf.gd")
const Prims := preload("res://scripts/world/prims.gd")
const Furnish := preload("res://scripts/world/furnish.gd")
const Buildings := preload("res://scripts/world/messina_buildings.gd")
const Boundary := preload("res://scripts/world/boundary.gd")
const Harbor := preload("res://scripts/world/messina_harbor.gd")


func _ready() -> void:
	_ground()
	_square()
	_buildings()
	_harbor()
	_graveyard_area()
	_lazaretto_area()
	_quarantined_house()
	_trees()
	Boundary.messina(self)


func _ground() -> void:
	# Sun-baked stone paving for the whole town, not a grass lawn.
	var ground := get_node_or_null("../Ground")
	if ground:
		ground.material = Surf.p("flagstone_warm")


func _square() -> void:
	# A paler cobbled plaza around the cistern, and the everyday clutter
	# of a market square where order is starting to fray.
	Prims.floor_quad(self, Vector2(18, 16), Surf.p("cobble"), Vector3(0, 0.02, 1))
	Furnish.cart(self, Vector3(4, 0, -9), 20.0, true)
	Furnish.crate(self, Vector3(-5.0, 0, -1.0))
	Furnish.crate(self, Vector3(-5.6, 0, -0.2))
	Furnish.barrel(self, Vector3(6.0, 0, 3.0))
	Furnish.sack(self, Vector3(5.2, 0, 3.6), Color(0.72, 0.6, 0.4), 0.3)
	Furnish.woodpile(self, Vector3(7.5, 0, -3.0), 20.0)


func _buildings() -> void:
	# Pulled in noticeably from the original, sprawled-out layout -- this
	# is the level that got the biggest spacing complaint, so these moves
	# are bigger than Village's or Cairo's. Every new position was checked
	# by hand against every other building's footprint (half-size plus a
	# clearance margin for the player capsule) so nothing overlaps.
	Buildings.church(self, Vector3(10, 0, -20), 0.0)
	Buildings.villa_isabella(self, Vector3(-24, 0, -21), 0.0)
	Buildings.dogana(self, Vector3(15, 0, 28), 180.0)
	Buildings.bakery(self, Vector3(-6, 0, 4), 90.0)
	Buildings.tavern(self, Vector3(9, 0, 18), 180.0)
	Buildings.dockhands_shed(self, Vector3(19, 0, 36), 0.0)
	Buildings.herbalist_hut(self, Vector3(-18, 0, -2), 90.0)
	Buildings.infirmary_tent(self, Vector3(-12, 0, 24), 0.0)


func _harbor() -> void:
	Harbor.quay(self, -14.0, 36.0, Boundary.MESSINA_SHORE, Boundary.MESSINA_WEST, Boundary.MESSINA_EAST)
	Harbor.galley(self, Vector3(8, 0, 60), 0.0, 14.0)
	Harbor.galley(self, Vector3(26, 0, 61), 12.0, 13.0)
	Buildings.watchtower(self, Vector3(28, 0, 44), 0.0)


func _graveyard_area() -> void:
	Buildings.graveyard(self, Vector3(-46, 0, -42), 0.0)


func _lazaretto_area() -> void:
	Buildings.lazaretto(self, Vector3(46, 0, -18), 0.0)
	Buildings.rope_cordon(self, [Vector3(40, 0, -12), Vector3(52, 0, -12)])


func _quarantined_house() -> void:
	Buildings.quarantined_house(self, Vector3(5, 0, -7), 0.0)


## The original layout put the 16-tree bulk of the treeline at z -58..-50,
## which is 8-16 units north of every NPC and building in the level (the
## northernmost of either is Cola/the graveyard at z=-42) -- the trees
## weren't broken, they were just placed well outside the area the player
## ever actually walks into. Re-placed here along the paths between
## buildings, around the square, and near the harbor plaza/villa/graveyard
## where the player will actually pass them, with every spot checked by
## hand against the (now-tighter) building footprints above so none of
## them end up buried in a wall.
func _trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1347

	# Cypress along the paths linking the square to the church, the
	# quarantined house, the harbor plaza, and the villa/herbalist corner.
	var cypress_spots := [
		Vector3(2, 0, -16), Vector3(-2, 0, 14), Vector3(18, 0, 10),
		Vector3(-18, 0, 16), Vector3(28, 0, 28), Vector3(-6, 0, 38),
		Vector3(31, 0, 47), Vector3(15, 0, 43), Vector3(38, 0, 36),
		Vector3(-28, 0, -14), Vector3(0, 0, -30),
	]
	for p in cypress_spots:
		_cypress(p + Vector3(rng.randf_range(-1.0, 1.0), 0, rng.randf_range(-1.0, 1.0)), rng)

	# Olive trees around Donna Isabella's villa, kept clear of its walls
	# and loggia.
	for off in [Vector3(-8, 0, 0), Vector3(8, 0, -2), Vector3(0, 0, -7),
			Vector3(-7, 0, -6), Vector3(5, 0, -7), Vector3(-9, 0, 6)]:
		_olive(Vector3(-24, 0, -21) + off, rng)

	# A thinner backdrop treeline on the northern skyline -- still visible
	# from the villa and the graveyard, unlike the original's far-off strip.
	for i in range(6):
		var x := rng.randf_range(-40, 40)
		_cypress(Vector3(x, 0, -48), rng)

	# A few more olives near the plague pit, where Cola keeps watch.
	for i in range(4):
		_olive(Vector3(-46 + rng.randf_range(-6, 6), 0, -38 + rng.randf_range(-3, 3)), rng)


## A tall, thin, dark cypress -- a tapering cone instead of the original
## village's round oak canopy.
func _cypress(pos: Vector3, rng: RandomNumberGenerator) -> void:
	var mat := Surf.color(Color(0.1, 0.22, 0.14), 0.9)
	var h := rng.randf_range(5.5, 8.0)
	Prims.cyl(self, 0.0, 0.5, h, mat, pos + Vector3(0, h * 0.5, 0), Vector3.ZERO, 8, false, true)
	Prims.cyl(self, 0.12, 0.2, 0.6, Surf.p("oak"), pos + Vector3(0, 0.3, 0), Vector3.ZERO, 8)


## A shorter, gnarled, silvery-green olive tree.
func _olive(pos: Vector3, rng: RandomNumberGenerator) -> void:
	var trunk := Surf.p("oak")
	var canopy := Surf.color(Color(0.55, 0.58, 0.46), 0.85)
	var h := rng.randf_range(1.6, 2.2)
	Prims.cyl(self, 0.1, 0.16, h, trunk, pos + Vector3(0, h * 0.5, 0), Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6)), 7, false, true)
	for i in range(4):
		var off := Vector3(rng.randf_range(-0.5, 0.5), h + rng.randf_range(0.2, 0.6), rng.randf_range(-0.5, 0.5))
		Prims.sph(self, rng.randf_range(0.6, 0.9), canopy, pos + off, Vector3(1.3, 0.8, 1.3))
