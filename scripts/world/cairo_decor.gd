extends Node3D
## Procedural world for Almaliq, 1345 -- a Khorezmian Silk Road city on the
## Central Asian steppe, standing in for the Black Death's own path west
## along the caravan routes before it reached the Mediterranean and Europe.
## Flat-roofed mudbrick courtyard houses, a modest mosque, a souk of
## awninged caravan-goods stalls, a caravanserai corner, the city gate, and
## a small graveyard outside the walls. Built entirely from scratch for
## this level -- distinct from both the original timber village and
## Messina's grey ashlar harbor: warm ochre/sand mudbrick tones, flat
## rooflines, mashrabiya-style lattices, and tall slender poplars/mulberries
## instead of oak/cypress or date palms.
##
## This file (decor/props/layout) was reskinned from an earlier Mamluk-
## Cairo pass to the city's new Khorezmian identity in step with a parallel
## rewrite of cairo_buildings.gd/cairo_citadel.gd -- the neighbourhood
## layout, lane network, and spacing those earlier passes worked out by
## hand are kept as-is; only the dressing (trees, market goods, well/jar
## materials) and the NPC population changed here.

const Surf := preload("res://scripts/world/surf.gd")
const Prims := preload("res://scripts/world/prims.gd")
const Furnish := preload("res://scripts/world/furnish.gd")
const Buildings := preload("res://scripts/world/cairo_buildings.gd")
const Boundary := preload("res://scripts/world/boundary.gd")
const Souk := preload("res://scripts/world/cairo_souk.gd")
const Citadel := preload("res://scripts/world/cairo_citadel.gd")


func _ready() -> void:
	_ground()
	_souk()
	_mosque_area()
	_residential()
	_caravanserai_and_gate()
	_lanes()
	_graveyard()
	_lamps()
	_trees()
	_paths()
	_greenery()
	_terrace()
	Boundary.cairo(self)
	Citadel.build(self)


func _ground() -> void:
	# Packed sand/raw-earth for the whole town -- not a grass lawn, not
	# the harbor's cool grey flagstone, and not a stone paving pattern
	# that could be mistaken for either of the other two levels' ground.
	var ground := get_node_or_null("../Ground")
	if ground:
		ground.material = Surf.p("sand_packed")
	var well := get_node_or_null("../Well")
	if well:
		well.material = Surf.p("ashlar_pale")


func _souk() -> void:
	Souk.water_station(self, Vector3(2.0, 0, -2.5))
	Souk.spice_sacks(self, Vector3(-3.6, 0, -0.6))
	# Fatima's cloth stall, nudged 1.5m off the bakery's west wall -- it
	# used to sit only ~1.1m clear of that wall, tight enough to crowd the
	# corner rather than read as its own pitch. FatimaStallLedger and
	# Fatima herself move the same +1.5m so the clue stays on the stall.
	Souk.cloth_stall(self, Vector3(-8.5, 0, -1), 0.0)
	Souk.scribe_kiosk(self, Vector3(10, 0, -1), 0.0)
	Buildings.bakery(self, Vector3(-14, 0, -5), 0.0)
	Souk.well_curb(self, Vector3(0, 0, -2))
	Souk.fruit_stall(self, Vector3(-7, 0, 2), 0.0)
	# Was at (6, 0, 2) facing the gap between the souk and the citadel's
	# new outcrop -- worked out (table footprint, awning poles, all with
	# real collision) to sit almost exactly on the ramp's own foot: the
	# citadel root is at world (10, 0, 17) and the ramp's first flight
	# starts at local (-4, 0, -15.5), i.e. world (6, 0, 1.5), width 3.4
	# (world x 4.3-7.7, or 4.1-7.9 including the parapet rails) climbing
	# through world z 1.5-7.0 -- directly underneath this stall's table
	# (world x 5.2-6.8, z 1.6-2.4) and dead ahead of its awning poles.
	# Moved to (9.5, 0, 3.5): clear of the ramp box (nearest pole at
	# x=8.44, z=2.1, well outside the rail edge at x=7.9), clear of the
	# scribe kiosk's own awning at x=9-11/z=-1.4..0 (z separated by
	# >1.9m), and clear of the crier post's door-approach lane at x=6.
	Souk.fruit_stall(self, Vector3(9.5, 0, 3.5), 180.0)
	# The crier's post gives the sultan's decree an actual wall to be
	# mounted on (see the SultanDecree clue in the level, repositioned to
	# sit flush against this building's south face).
	Buildings.crier_post(self, Vector3(6, 0, -9), 0.0)
	Furnish.crate(self, Vector3(9, 0, -5))
	Furnish.cart(self, Vector3(-4, 0, 4), 15.0, true)
	# Silk Road caravan goods filling out the souk: a potter's stall and a
	# silk merchant's stall, both clear of every existing table/awning
	# footprint and NPC above.
	Souk.ceramics_stall(self, Vector3(-11.5, 0, 3.5), 200.0)
	Souk.silk_bolts_stall(self, Vector3(12.5, 0, 2.0), 0.0)


func _mosque_area() -> void:
	Buildings.mosque(self, Vector3(0, 0, -45), 0.0)


## The residential neighbourhood: a block of courtyard houses re-spaced
## around the abandoned house (left fixed -- its position, the lever, and
## the hidden cellar room under SecretRoom in the level are independent
## of it and must stay put; see the SecretRoom comment there). Re-worked
## from a prior pass that had packed these so close a couple of pairs
## shared barely a metre of clearance (one pair only 0.5m). Every building
## here now keeps at least 2.5m clear to its nearest neighbour -- a real,
## if narrow, walkable gap -- while the block as a whole is still pulled
## in tight around the abandoned house rather than spread out. Checked by
## hand with an AABB clearance pass over every pair in the block.
## Umm Kulthum's home keeps its fast-forward rest spot in its courtyard --
## see the "rest_cairo_divan" entry and the Inspectable node over the
## Furnish.bed() placed by courtyard_house() below -- moved by the same
## delta as the house itself.
func _residential() -> void:
	Buildings.courtyard_house(self, Vector3(25, 0, -16), 0.0, Vector3(8, 3.6, 8))
	Buildings.clinic(self, Vector3(35, 0, -12), 0.0)
	Buildings.abandoned_house(self, Vector3(36, 0, 7), 0.0)  # fixed -- do not move
	Buildings.loom_house(self, Vector3(48, 0, -2), 0.0)
	Buildings.workshop(self, Vector3(25, 0, -5), 0.0)
	Buildings.courtyard_house(self, Vector3(44, 0, -11), 180.0, Vector3(6, 3.4, 6))


## Nine new buildings closing the three big empty gaps that used to sit
## between the souk, the mosque, the residential quarter, and the
## caravanserai/gate -- a hammam and a zawiya flanking a new mosque-lane,
## two more houses further down that same lane, a granary and a house
## bridging the souk-to-residential gap, and two houses (plus a third
## further north) bridging the souk-to-caravanserai gap. Each sits clear
## of every existing building, NPC, clue, lamp, and palm footprint (hand
## -checked against cairo_decor.gd's own coordinates above), and every
## door keeps a clear straight approach of several metres since none of
## these back directly onto another wall.
func _lanes() -> void:
	# The mosque lane: souk (around z = -9) to the mosque forecourt
	# (z = -40.5) used to be a bare 28m walk of nothing. Two facing pairs
	# of buildings now line it roughly 3-4m apart, like side streets
	# leading up to a Friday mosque.
	Buildings.hammam(self, Vector3(-4.5, 0, -17), 0.0)
	Buildings.zawiya(self, Vector3(4.5, 0, -17), 0.0)
	Buildings.house(self, Vector3(-4.5, 0, -27), 0.0, Vector3(5, 3.4, 5), 2)
	Buildings.house(self, Vector3(4.5, 0, -27), 0.0, Vector3(5, 3.4, 5), 3)

	# Souk-to-residential gap (scribe kiosk at x=10 to Umm Kulthum's house,
	# now re-centred at x=25). Granary nudged 2m west and the plain house
	# dropped further south-west to clear the re-spaced residential
	# block -- both still bridge the same gap, just with real lanes
	# (>=2.5m) to either side instead of the ~1m pinch the old spot left
	# against the tightened block.
	Buildings.granary(self, Vector3(16, 0, -4), 0.0)
	Buildings.house(self, Vector3(16, 0, -12), 0.0, Vector3(5, 3.4, 5), 1)

	# Souk-to-caravanserai gap (bakery at x=-14 to the caravanserai corner
	# at x=-40).
	Buildings.house(self, Vector3(-22, 0, -2), 0.0, Vector3(5, 3.4, 5), 0)
	Buildings.house(self, Vector3(-30, 0, 4), 180.0, Vector3(5, 3.4, 5), 2)
	Buildings.house(self, Vector3(-22, 0, 8), 0.0, Vector3(5, 3.4, 5), 1)

	# Extra lamps for the new mosque lane -- bright pools between deep
	# shadowed gaps, instead of lighting the whole stretch evenly.
	for p in [Vector3(0, 0, -17), Vector3(0, 0, -27)]:
		Buildings.street_lamp(self, p)


func _caravanserai_and_gate() -> void:
	Buildings.caravanserai_corner(self, Vector3(-40, 0, 6))
	Buildings.guardpost(self, Vector3(-47, 0, 1), 0.0)
	Buildings.gate(self, Vector3(-63, 0, 0), 0.0, 4.0)
	# A couple of tethered, kneeling camels and a water trough at the
	# caravanserai's own open corner -- the resting point for caravan
	# traffic the whole quarter's named after, clear of the rug/crate
	# footprint already there and of the traveler's rest mat.
	Souk.camel(self, Vector3(-44.5, 0, 8.5), 60.0)
	Souk.tether_post(self, Vector3(-44.8, 0, 9.4))
	Souk.camel(self, Vector3(-32.0, 0, 13.0), -40.0)
	Furnish.trough(self, Vector3(-42.5, 0, 0.5), 20.0)


func _graveyard() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1348
	for i in range(14):
		var gx := -55.0 + rng.randf_range(-10.0, 10.0)
		var gz := -35.0 + rng.randf_range(-8.0, 8.0)
		Buildings.grave_marker(self, Vector3(gx, 0, gz), rng.randf_range(0, 360), i)


func _lamps() -> void:
	for p in [Vector3(-6, 0, 2), Vector3(8, 0, 4), Vector3(-45, 0, 1)]:
		Buildings.street_lamp(self, p)


## A tall, slender poplar: a straight single-piece trunk and a narrow
## columnar stack of flattened canopy lobes, instead of the date palm's
## leaning trunk and fanned frond crown -- the look of a Central Asian
## oasis/irrigation-ditch poplar row rather than an Egyptian date grove.
static func poplar_tree(parent: Node3D, pos: Vector3, h: float = 6.0) -> void:
	var trunk_mat := Surf.color(Color(0.45, 0.4, 0.33), 0.85)
	var leaf_mat := Surf.color(Color(0.3, 0.4, 0.2), 0.75)
	var lean := randf_range(-3.0, 3.0)
	Prims.cyl(parent, 0.07, 0.13, h * 0.45, trunk_mat, pos + Vector3(0, h * 0.225, 0), Vector3(0, 0, lean), 7, false, true)
	# A narrow, columnar stack of overlapping canopy lobes, tapering toward
	# the top -- the Lombardy-poplar silhouette, much narrower than the
	# palm's wide frond fan.
	for i in 5:
		var t := float(i) / 4.0
		var r := lerpf(0.62, 0.22, t)
		var cy := h * 0.42 + t * h * 0.52
		Prims.sph(parent, r, leaf_mat, pos + Vector3(sin(deg_to_rad(lean)) * cy * 0.3, cy, 0), Vector3(1.0, 1.7, 1.0))


func _trees() -> void:
	# Hand-placed so each sits clear of every building footprint --
	# worked out against the building coordinates above rather than
	# scattered at random, since there's no way to see a stray
	# overlapping trunk without a GPU. The two easternmost spots were
	# pulled in from x=60 to x=53 so they still stand well inside the
	# re-sized city wall (now x=58 on the east, down from x=66) instead
	# of ending up outside it; four more spots added along the new lanes
	# and courtyards for part of an earlier pass's "more greenery" ask.
	# One further spot (originally x=15, z=20) was pulled south to z=4 --
	# the citadel on its raised outcrop occupies the city's north strip
	# (see cairo_citadel.gd) and that trunk would have stood inside its
	# plateau footprint. Reskinned from date palms to poplars in step with
	# the city's move from Mamluk Cairo to Khorezmian Almaliq; positions
	# kept as-is since they were already worked out clear of every
	# building, and a poplar's canopy is if anything narrower than a
	# palm's frond fan, so nothing that used to clear a palm here can now
	# clip a tree.
	var spots := [
		Vector3(-25, 0, -25), Vector3(20, 0, -25), Vector3(15, 0, -20),
		Vector3(53, 0, -5), Vector3(53, 0, 15), Vector3(15, 0, 4),
		Vector3(-20, 0, 20), Vector3(-45, 0, -15), Vector3(-30, 0, -5),
		Vector3(8, 0, -50),
		# Along the mosque lane, the souk-residential lane, and the
		# souk-caravanserai lane.
		Vector3(1.8, 0, -13), Vector3(14, 0, -7.5), Vector3(-35, 0, -1),
		Vector3(50, 0, -8),
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1347
	for p in spots:
		poplar_tree(self, p, rng.randf_range(5.0, 7.2))


## Simple straight packed-earth (or, near the market and the caravanserai
## approach, flagstone) strips along the lanes connecting one neighbourhood
## to the next -- the souk/market, the mosque quarter, the residential
## block, and the caravanserai/gate quarter. Each segment is drawn through
## a gap already confirmed clear of every building AABB (see the spacing
## pass in _residential() and _lanes()), narrower than the real gap so it
## never touches a wall. A much simpler, purpose-built equivalent of the
## original village's dirt-trail network (read only for inspiration, not
## reused -- that system belongs to a different part of the game).
func _paths() -> void:
	var segs := [
		# the mosque lane: the souk down to the mosque forecourt
		[Vector2(0, -9), Vector2(0, -40), 3.0, true],
		# souk interior -> the granary/workshop belt
		[Vector2(10.7, -1.4), Vector2(13.5, -1.4), 1.6, false],
		[Vector2(16, -6.5), Vector2(16, -9.5), 2.0, false],
		[Vector2(18.5, -4.25), Vector2(21.5, -4.25), 1.8, false],
		# into the residential block
		[Vector2(18.5, -13.0), Vector2(21.0, -13.0), 1.8, false],
		[Vector2(25, -8), Vector2(25, -12), 1.8, false],
		[Vector2(29, -13.5), Vector2(31.5, -13.5), 1.8, false],
		[Vector2(38.5, -11.5), Vector2(41.0, -11.5), 1.8, false],
		[Vector2(45.75, -8), Vector2(45.75, -5), 1.8, false],
		# souk -> the caravanserai quarter
		[Vector2(-19.5, -3.5), Vector2(-17.0, -3.5), 1.8, false],
		[Vector2(-24.5, 0.5), Vector2(-27.5, 1.5), 1.6, false],
		[Vector2(-27.5, 6.0), Vector2(-24.5, 6.0), 1.8, false],
		[Vector2(-37.7, 5.0), Vector2(-32.5, 5.0), 1.8, true],
		[Vector2(-45.5, 3.6), Vector2(-42.3, 3.6), 1.6, true],
	]
	for s in segs:
		Buildings.lane_strip(self, s[0], s[1], s[2], s[3])


## Almaliq greenery beyond the poplars above: potted plants by several
## ordinary doorways, two small walled garden plots in the two courtyard
## houses, a couple of broadleaf (mulberry-like) trees, and climbing vines
## on two long-untended walls. Kept modest and a little sparse -- this is a
## famine-and-plague winter in a dense city quarter, not a park.
func _greenery() -> void:
	for spot in [
		Vector3(25.9, 0, -1.6), Vector3(16.9, 0, -1.1), Vector3(16.9, 0, -9.1),
		Vector3(44.9, 0, -14.4), Vector3(48.9, 0, 1.4), Vector3(-3.6, 0, -13.6),
		Vector3(5.4, 0, -14.1), Vector3(-3.6, 0, -24.1), Vector3(5.4, 0, -24.1),
	]:
		Buildings.potted_plant(self, spot)

	# A walled garden corner in each of the two courtyard houses.
	Buildings.garden_plot(self, Vector3(27, 0, -14), Vector2(1.4, 1.0), 0.0)
	Buildings.garden_plot(self, Vector3(42, 0, -13), Vector2(1.2, 0.9), 90.0)

	# Broadleaf (mulberry-like) trees: one by the caravanserai quarter, one
	# just outside Umm Kulthum's courtyard (clear of her door's approach
	# lane).
	Buildings.fig_tree(self, Vector3(-36, 0, 2), 3.4)
	Buildings.fig_tree(self, Vector3(20, 0, -9), 3.0)

	# Vines climbing the abandoned house's long-empty east wall and the
	# workshop's west wall.
	Buildings.vine_wall(self, Vector3(41, 0, 7), 90.0, 2.4, 3.0)
	Buildings.vine_wall(self, Vector3(21.5, 0, -5), 270.0, 2.0, 2.0)


## A little elevation variety away from the citadel too, so the rest of
## the city doesn't read as perfectly flat: a low stepped/ramped stone
## dais in open ground between the residential block and the graveyard,
## clear of every building, path, palm, and lamp placed above.
func _terrace() -> void:
	Buildings.terrace_dais(self, Vector3(33, 0, -22), 20.0)
