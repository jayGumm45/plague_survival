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
const Weather := preload("res://scripts/world/messina_weather.gd")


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
	Weather.rain(self)
	Weather.ground_fog(self)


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

	# Two open-air market stalls, well clear of the cart/crates/woodpile
	# above and of every building and NPC start position nearby, so the
	# square itself reads as crowded, not just the streets around it. The
	# second stall was nudged from (-13,-9) to (-6,-11) during the density
	# pass below -- its old spot now overlaps Donna Isabella's relocated
	# villa footprint.
	Buildings.market_stall(self, Vector3(14, 0, -2), 0.0, Color(0.55, 0.15, 0.12))
	Buildings.market_stall(self, Vector3(-6, 0, -11), 0.0, Color(0.5, 0.42, 0.15))

	# A small roadside shrine, filling the gap between the tavern and the
	# Dogana -- no NPC or clue is anchored to it, so it carries zero risk
	# of orphaning quest content.
	Buildings.wayside_shrine(self, Vector3(15, 0, 1), 180.0)


func _buildings() -> void:
	# Third density pass -- the user still reported the town as "wayyyy
	# too spread out and empty" after the previous (much smaller) nudges,
	# so this round moves most of the buildings, not just the church.
	# Every new position below was verified with a temporary headless
	# script (PhysicsShapeQueryParameters3D-style AABB gap check over every
	# building/stall pair, deleted after use) so nothing overlaps and every
	# pair that actually sits near another keeps at least ~1.2-2.5m of
	# clearance -- a real, if narrow, medieval lane rather than the old
	# tens-of-metres gaps.
	#
	# Buildings with no NPC/clue anchored to their exact position (chandlery,
	# the west warehouse in _harbor()) could just be moved outright. Every
	# building that DOES have NPCs/clues pinned to it (church, villa,
	# dogana, tavern, herbalist hut, infirmary tent, and -- in their own
	# functions below -- the graveyard and lazaretto) was moved by an exact
	# delta, and every entangled NPC/night-position/clue/rest-spot node in
	# Village_Hard.tscn was shifted by that *same* delta, so each
	# NPC-to-building and NPC-to-clue relationship is pixel-for-pixel
	# unchanged, just relocated as a block:
	#   church        (9,-17)  -> (12,-12)   delta (+3,+5)
	#   villa_isabella (-24,-21) -> (-16,-14) delta (+8,+7)
	#   dogana        (15,28)  -> (17,26)    delta (+2,-2)
	#   tavern        (9,18)   -> (8,14)     delta (-1,-4)
	#   herbalist_hut (-18,-2) -> (-12,-5)   delta (+6,-3)
	#   infirmary_tent(-12,24) -> (-8,16)    delta (+4,-8)
	# bakery and dockhands_shed were left in place -- they were already
	# reasonably central/harbor-adjacent and moving them bought nothing.
	Buildings.church(self, Vector3(12, 0, -12), 0.0)
	Buildings.villa_isabella(self, Vector3(-16, 0, -14), 0.0)
	Buildings.dogana(self, Vector3(17, 0, 26), 180.0)
	Buildings.bakery(self, Vector3(-6, 0, 4), 90.0)
	Buildings.tavern(self, Vector3(8, 0, 14), 180.0)
	Buildings.dockhands_shed(self, Vector3(19, 0, 36), 0.0)
	Buildings.herbalist_hut(self, Vector3(-12, 0, -5), 90.0)
	Buildings.infirmary_tent(self, Vector3(-8, 0, 16), 0.0)
	# No NPC/clue is anchored to the chandlery's exact position (Mastro
	# Gino never got an NPC node), so it could simply be pulled in with no
	# other file to touch.
	Buildings.chandlery(self, Vector3(-18, 0, 8), 0.0)


func _harbor() -> void:
	Harbor.quay(self, -14.0, 36.0, Boundary.MESSINA_SHORE, Boundary.MESSINA_WEST, Boundary.MESSINA_EAST)
	Harbor.galley(self, Vector3(8, 0, 60), 0.0, 14.0)
	Harbor.galley(self, Vector3(26, 0, 61), 12.0, 13.0)
	Buildings.watchtower(self, Vector3(28, 0, 44), 0.0)

	# Two new harbor warehouses, well clear of the dockhands' shed, the
	# watchtower, the Archive lectern cluster, and every harbor NPC/clue
	# position hand-placed in Village_Hard.tscn (all checked by hand
	# against this pair's footprints), so the quay no longer reads as
	# two lonely sheds either side of a lot of empty stone. The west
	# warehouse has no NPC/clue anchored to it, so this density pass pulls
	# it in from (-30,38) to (-24,34) with no other file to touch; the
	# east one keeps its WarehouseBerth rest-spot's position (below) and
	# so stays put.
	var east_warehouse := Buildings.warehouse(self, Vector3(36, 0, 40), 0.0)
	Buildings.warehouse(self, Vector3(-24, 0, 34), 0.0)

	# A fishmonger's stall and a net-mending stall, filling the stretch of
	# quay between the Dogana and the east warehouse that used to be bare
	# stone -- neither has an NPC or clue tied to its position.
	Buildings.market_stall(self, Vector3(30, 0, 32), 0.0, Color(0.2, 0.35, 0.42))
	Buildings.market_stall(self, Vector3(30, 0, 36), 0.0, Color(0.42, 0.38, 0.3))

	# A sailor's pallet in the east warehouse -- a second, new rest spot
	# (Messina already has the tavern cot and church pew; this is a third,
	# additive one, not a replacement) so dockhands have somewhere of
	# their own to sleep off a watch. Wired up in Village_Hard.tscn as
	# "WarehouseBerth" with tree_id "rest_messina_warehouse".
	# The WarehouseBerth rest spot sits right here, so this one is a plain
	# (non-interactive) pallet to rest on; the warehouse's own sleepable
	# straw pallet (built in Buildings.warehouse) is in the corner beside it.
	_plain_pallet(east_warehouse, Vector3(0, 0, -4.3))


## A bare straw pallet with no collider of its own -- the visual for a rest
## spot that is already wired up as an interactable in the scene.
func _plain_pallet(parent: Node3D, pos: Vector3) -> void:
	var holder := Node3D.new()
	holder.position = pos
	parent.add_child(holder)
	var wood := Surf.p("oak_light")
	Prims.box(holder, Vector3(0.85, 0.12, 1.7), wood, Vector3(0, 0.3, 0))
	Prims.box(holder, Vector3(0.79, 0.12, 1.64), Surf.p("straw"), Vector3(0, 0.42, 0))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Prims.box(holder, Vector3(0.09, 0.3, 0.09), wood, Vector3(sx * 0.375, 0.15, sz * 0.8))


func _graveyard_area() -> void:
	# Pulled in from (-46,-42) to (-33,-30) -- delta (+13,+12). Cola and
	# the ColaTally clue in Village_Hard.tscn were shifted by the same
	# delta so the tally board stays exactly where it was relative to
	# both Cola and the pit.
	Buildings.graveyard(self, Vector3(-33, 0, -30), 0.0)


func _lazaretto_area() -> void:
	# Pulled in from (46,-18) to (33,-15) -- delta (-13,+3). Suor Maria,
	# Santuzza, and the SantuzzaLoaf clue in Village_Hard.tscn, plus the
	# cordon points below, were all shifted by the same delta.
	Buildings.lazaretto(self, Vector3(33, 0, -15), 0.0)
	Buildings.rope_cordon(self, [Vector3(27, 0, -9), Vector3(39, 0, -9)])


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
	# and loggia. Base position follows the villa's density-pass move
	# from (-24,-21) to (-16,-14) so they stay planted around it, not
	# left behind in open ground.
	for off in [Vector3(-8, 0, 0), Vector3(8, 0, -2), Vector3(0, 0, -7),
			Vector3(-7, 0, -6), Vector3(5, 0, -7), Vector3(-9, 0, 6)]:
		_olive(Vector3(-16, 0, -14) + off, rng)

	# A thinner backdrop treeline on the northern skyline -- still visible
	# from the villa and the graveyard, unlike the original's far-off strip.
	for i in range(6):
		var x := rng.randf_range(-40, 40)
		_cypress(Vector3(x, 0, -48), rng)

	# A few more olives near the plague pit, where Cola keeps watch. Base
	# follows the graveyard's density-pass move (same (+13,+12) delta as
	# _graveyard_area()) so they stay at the same offset from the pit.
	for i in range(4):
		_olive(Vector3(-33 + rng.randf_range(-6, 6), 0, -26 + rng.randf_range(-3, 3)), rng)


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
