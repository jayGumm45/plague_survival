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
	Buildings.church(self, Vector3(12, 0, -24), 0.0)
	Buildings.villa_isabella(self, Vector3(-32, 0, -28), 0.0)
	Buildings.dogana(self, Vector3(20, 0, 34), 180.0)
	Buildings.bakery(self, Vector3(-9, 0, 6), 90.0)
	Buildings.tavern(self, Vector3(14, 0, 24), 180.0)
	Buildings.dockhands_shed(self, Vector3(24, 0, 42), 0.0)
	Buildings.herbalist_hut(self, Vector3(-24, 0, -2), 90.0)
	Buildings.infirmary_tent(self, Vector3(-16, 0, 32), 0.0)


func _harbor() -> void:
	Harbor.quay(self, -14.0, 36.0, 52.0)
	Harbor.galley(self, Vector3(8, 0, 60), 0.0, 14.0)
	Harbor.galley(self, Vector3(26, 0, 61), 12.0, 13.0)
	Buildings.watchtower(self, Vector3(33, 0, 50), 0.0)


func _graveyard_area() -> void:
	Buildings.graveyard(self, Vector3(-46, 0, -42), 0.0)


func _lazaretto_area() -> void:
	Buildings.lazaretto(self, Vector3(46, 0, -18), 0.0)
	Buildings.rope_cordon(self, [Vector3(40, 0, -12), Vector3(52, 0, -12)])


func _quarantined_house() -> void:
	Buildings.quarantined_house(self, Vector3(6, 0, -6), 0.0)


func _trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1347
	# A treeline north of the town, and scattered olives near the villa
	# and plague pit.
	for i in range(16):
		var x := rng.randf_range(-55, 55)
		var z := rng.randf_range(-58, -50)
		if rng.randf() > 0.4:
			_cypress(Vector3(x, 0, z), rng)
		else:
			_olive(Vector3(x, 0, z), rng)
	for i in range(6):
		_olive(Vector3(-32 + rng.randf_range(-7, 11), 0, -28 + rng.randf_range(-5, 7)), rng)
	for i in range(5):
		_cypress(Vector3(-46 + rng.randf_range(-7, 7), 0, -42 + rng.randf_range(-7, -3)), rng)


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
