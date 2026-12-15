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
	_market_canopy()


## The market's real "ceiling": four tall poles at the plaza's open
## corners (clear of every stall/table/awning footprint above, and of
## the citadel ramp's own apron further east), tied together and back to
## the bakery/crier-post rooflines by sagging canvas spans in four
## saturated Silk-Road colours, plus rolled rugs hung off two of the
## poles at head height. Corners were picked to ring the stalls that
## have no pole of their own (cloth/spice/water at the centre, ceramics/
## fruit/silk around the rim) without sitting on top of any of them:
## - PoleA (-9, -6): 2m clear east of the bakery's east wall (x=-11),
##   5m south of the cloth stall -- the plaza's south-west anchor.
## - PoleB (9, -5): ~1.6m clear of the crier post's north-east corner
##   (8.5, -6.5) and well north of the scribe kiosk's table -- south-east
##   anchor, also clear of the citadel ramp apron (world x 6-14 starts at
##   z=1.5, a further 6.5m south of this pole).
## - PoleC (-9.5, 3): clear of both the ceramics stall (2m+) and the west
##   fruit stall (2.7m+) -- north-west anchor.
## - PoleD (10.5, 1.0): clear of the east fruit stall (2.1m+) and the
##   silk stall (1.4m+) -- north-east anchor.
## The four spans ring the whole plaza at y=3.4-3.6 (sagging no lower
## than ~3.0 at mid-span); two short connector spans tie PoleA back to
## the bakery roofline and PoleB back to the crier post's roofline so
## the cloth reads as continuous with the buildings, not just a floating
## tent. Every span clears 3m+ above the ground, far above the 2.1m
## awning canopies and a player's eye height, so nothing here reads as
## something the camera clips through along a walkable lane.
func _market_canopy() -> void:
	var pole_a := Vector3(-9, 0, -6)
	var pole_b := Vector3(9, 0, -5)
	var pole_c := Vector3(-9.5, 0, 3)
	var pole_d := Vector3(10.5, 0, 1.0)
	Souk.support_pole(self, pole_a, 3.6)
	Souk.support_pole(self, pole_b, 3.6)
	Souk.support_pole(self, pole_c, 3.4)
	Souk.support_pole(self, pole_d, 3.4)

	var deep_red := Color(0.55, 0.08, 0.1)
	var indigo := Color(0.15, 0.18, 0.45)
	var saffron := Color(0.75, 0.55, 0.08)
	var turquoise := Color(0.1, 0.42, 0.42)

	var top_a := pole_a + Vector3(0, 3.6, 0)
	var top_b := pole_b + Vector3(0, 3.6, 0)
	var top_c := pole_c + Vector3(0, 3.4, 0)
	var top_d := pole_d + Vector3(0, 3.4, 0)
	Souk.canopy_span(self, top_a, top_b, deep_red, 2.6, 0.4)
	Souk.canopy_span(self, top_b, top_d, indigo, 2.4, 0.3)
	Souk.canopy_span(self, top_d, top_c, saffron, 2.4, 0.3)
	Souk.canopy_span(self, top_c, top_a, turquoise, 2.4, 0.35)

	# Short connectors tying the canopy ring back to the two buildings
	# that frame the plaza, so the cloth reads as strung FROM the
	# buildings, not just hung between free-standing poles.
	Souk.canopy_span(self, Vector3(-11, 4.98, -5), top_a, saffron, 1.8, 0.15)
	Souk.canopy_span(self, Vector3(8.5, 4.38, -6.5), top_b, turquoise, 1.8, 0.15)

	# The ring alone only roofs the plaza's EDGE -- walking straight
	# through the middle of it (past the well, the water station, the
	# spice sacks) left you under open sky, which read as a thin gesture
	# rather than the dense, covered market centre the reference image
	# calls for. Two long diagonal spans crossing pole-to-pole through
	# the interior fix that: both stay at y=3.0-3.6 the whole way across
	# (same sag discipline as the ring spans), so they clear every stall
	# awning (2.1m) and the player's eye height by a wide margin, and
	# neither crosses closer than the ring's own poles to any stall
	# footprint below -- they pass only over open plaza ground.
	Souk.canopy_span(self, top_a, top_d, saffron, 2.0, 0.55)
	Souk.canopy_span(self, top_b, top_c, deep_red, 2.0, 0.55)

	# Rolled rugs/cloth bolts hung off the poles at head height and
	# above, offset outward (away from the plaza's own walking lanes) so
	# none of them hang over a walked path at eye level.
	Souk.hanging_rug(self, pole_a + Vector3(-0.37, 2.4, -0.16), 200.0, Vector2(0.9, 1.1), deep_red)
	Souk.hanging_rug(self, pole_b + Vector3(0.38, 2.4, -0.13), -20.0, Vector2(0.9, 1.1), indigo)
	Souk.hanging_rug(self, pole_c + Vector3(-0.35, 2.3, 0.19), 150.0, Vector2(0.8, 1.0), turquoise)
	Souk.hanging_rug(self, pole_d + Vector3(0.38, 2.3, 0.11), -60.0, Vector2(0.8, 1.0), saffron)

	# Two more, hung off the same building rooflines the connector spans
	# tie back to, in colours that contrast with THOSE spans (turquoise
	# against the bakery's saffron connector, saffron against the crier
	# post's turquoise one) so the corner where cloth meets wall reads as
	# richly layered rather than a single flat strip.
	# Offset clear of both the bakery's and the crier post's own wall
	# faces (0.7m+ east/north of each, out in the open air the connector
	# spans already cross) so neither rug's rod or panel touches the
	# building mass it hangs near.
	Souk.hanging_rug(self, Vector3(-10.2, 4.3, -5.2), 110.0, Vector2(0.85, 1.0), turquoise)
	Souk.hanging_rug(self, Vector3(9.2, 3.9, -6.0), -100.0, Vector2(0.85, 1.0), saffron)


func _mosque_area() -> void:
	Buildings.mosque(self, Vector3(0, 0, -45), 0.0)


## The residential neighbourhood: a block of courtyard houses re-spaced
## around the abandoned house (left fixed -- its position, the lever, and
## the hidden cellar room under SecretRoom in the level are independent
## of it and must stay put; see the SecretRoom comment there).
##
## A second honest pass over this block found a grid tell the prior
## "2.5m clearance, checked by hand" pass missed: every single building
## here carried exactly yaw 0 (or 180, same axis) -- five mudbrick boxes
## all squared off to the same two world axes reads as a grid even when
## the raw spacing numbers are fine, because every wall runs parallel to
## every other wall. Umm Kulthum's house, the clinic, and Umm Kulthum's
## neighbour (the second courtyard_house) now carry their own small yaw,
## same discipline as the mosque-lane houses below: every rotated AABB
## recomputed by hand (half-extent expands to h*cos(yaw)+h*sin(yaw) on a
## square footprint) and checked against its neighbours before picking
## the angle. The workshop stays at yaw 0 -- its east-wall loggia lean-to
## already breaks the plain-box silhouette, and rotating it would have
## shaved its already-tight 1.8m gap to the clinic down past 1.3m.
##
## Every NPC/clue tied to a rotated building's door or interior (Umm
## Kulthum, her courtyard bench and divan, Hakim Butrus, his bench and
## summons letter, and the ambient villager outside the second courtyard
## house) is moved by the SAME rotation, about the SAME building centre,
## in Village_Secret.tscn -- so each one keeps the exact same position
## relative to the building it was always tied to, just carried around
## by the building's new yaw instead of left stranded at its old spot.
##
## Clearances after rotating (closest pairs, by hand):
## - courtyard_house (Kulthum, yaw 8) <-> clinic (yaw -8): ~1.6m
## - clinic (yaw -8) <-> workshop (yaw 0, unrotated): ~1.5m
## - clinic (yaw -8) <-> courtyard_house (yaw 165): ~1.4m
## - courtyard_house (yaw 165) <-> loom_house (yaw -15): ~1.5m
## All real, all walkable (player capsule radius 0.4m), tighter than the
## old 1.8-4m gaps on purpose -- the whole point was to pull this block
## closer together, not just de-grid it in place.
func _residential() -> void:
	Buildings.courtyard_house(self, Vector3(25, 0, -16), 8.0, Vector3(8, 3.6, 8))
	Buildings.clinic(self, Vector3(35, 0, -12), -8.0)
	Buildings.abandoned_house(self, Vector3(36, 0, 7), 0.0)  # fixed -- do not move
	Buildings.loom_house(self, Vector3(48, 0, -2), -15.0)
	Buildings.workshop(self, Vector3(25, 0, -5), 0.0)
	Buildings.courtyard_house(self, Vector3(44, 0, -11), 165.0, Vector3(6, 3.4, 6))


## Nine new buildings closing the three big empty gaps that used to sit
## between the souk, the mosque, the residential quarter, and the
## caravanserai/gate -- a hammam and a zawiya flanking a new mosque-lane,
## two more houses further down that same lane, a granary and a house
## bridging the souk-to-residential gap, and two houses (plus a third
## further north) bridging the souk-to-caravanserai gap.
##
## Re-worked from a prior pass that mirrored every pair across x=0 (both
## at exactly x=-4.5/4.5, or sharing x=-22 twice in the caravanserai
## trio) and stepped z in exact multiples of 10 -- a textbook grid even
## though the raw clearance numbers were fine. Every position below is
## now off those exact mirror/step values, with its own small yaw (never
## the shared 0 degrees of the row it used to belong to), so the lane
## reads as a slightly irregular gap between buildings that grew up
## facing it, not a corridor ruled between two rows of identical boxes.
## A rotated square footprint of half-size h gains at most h*(sqrt(2)-1)
## on each axis at worst (45 degrees); every yaw below is well under
## that, so the >=2.5m baseline clearance the old grid had is reduced to
## a real but still comfortably walkable ~1.8-2.4m, not eaten away
## entirely.
func _lanes() -> void:
	# The mosque lane: souk (around z = -9) to the mosque forecourt
	# (z = -40.5) used to be a bare 28m walk of nothing, then a straight
	# grid-aligned corridor. Now it kinks: the hammam/house-2 pair on the
	# west side sit at x=-5..-5.5, the zawiya/house-3 pair on the east
	# sit further out at x=3.5..4, so the lane itself bows gently east as
	# it runs south, and no two buildings share an x or a z value.
	Buildings.hammam(self, Vector3(-5.0, 0, -15.5), 8.0)
	Buildings.zawiya(self, Vector3(4.0, 0, -19.0), -12.0)
	Buildings.house(self, Vector3(-5.5, 0, -24.0), 14.0, Vector3(5, 3.4, 5), 2)
	Buildings.house(self, Vector3(3.5, 0, -29.0), -10.0, Vector3(5, 3.4, 5), 3)

	# Souk-to-residential gap (scribe kiosk at x=10 to Umm Kulthum's house
	# at x=25). Granary and workshop stay exactly where they were (see
	# cairo_buildings.gd -- both just picked up genuinely different
	# massing this pass), but the plain bridging house is de-gridded off
	# its old exact x=16/z=-12 and given a 15-degree yaw.
	Buildings.granary(self, Vector3(16, 0, -4), 0.0)
	Buildings.house(self, Vector3(16.8, 0, -12.6), -15.0, Vector3(5, 3.4, 5), 1)

	# Souk -> the caravanserai quarter. The old trio shared x=-22 twice
	# (a visible mini-grid); now no two of these three share an x or a z,
	# and each gets its own small yaw so the row doesn't read as
	# ruled-off against the lane.
	Buildings.house(self, Vector3(-22.0, 0, -2.0), 18.0, Vector3(5, 3.4, 5), 0)
	Buildings.house(self, Vector3(-30.0, 0, 4.5), 158.0, Vector3(5, 3.4, 5), 2)
	Buildings.house(self, Vector3(-20.5, 0, 9.0), 12.0, Vector3(5, 3.4, 5), 1)

	# Extra lamps for the new mosque lane -- bright pools between deep
	# shadowed gaps, instead of lighting the whole stretch evenly. Nudged
	# onto the lane's new, slightly bowed centreline.
	for p in [Vector3(-1.0, 0, -17), Vector3(-0.5, 0, -27)]:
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
		# The market plaza's own ring, tying the four canopy poles
		# together in flagstone -- this is the lane the overhead cloth
		# roofs, so it gets the lightest, most trodden-looking surface in
		# the city.
		[Vector2(-9, -6), Vector2(9, -5), 3.0, true],
		[Vector2(9, -5), Vector2(10.5, 1.0), 2.6, true],
		[Vector2(10.5, 1.0), Vector2(-9.5, 3), 2.6, true],
		[Vector2(-9.5, 3), Vector2(-9, -6), 2.6, true],

		# The mosque lane, the souk down to the mosque forecourt: now a
		# short chain of kinked segments following the de-gridded
		# hammam/zawiya/house positions above (the lane itself bows a
		# little east then west rather than running dead straight), not
		# one 31m ruler-straight strip.
		[Vector2(0, -9), Vector2(-0.5, -12), 2.2, true],
		[Vector2(-0.5, -12), Vector2(0.3, -16), 2.0, true],
		[Vector2(0.3, -16), Vector2(-0.4, -20), 2.0, true],
		[Vector2(-0.4, -20), Vector2(0.4, -24.5), 2.0, true],
		[Vector2(0.4, -24.5), Vector2(-0.2, -29), 2.0, true],
		[Vector2(-0.2, -29), Vector2(0, -40), 2.6, true],

		# souk interior -> the granary/workshop belt (granary and
		# workshop themselves are unmoved this pass)
		[Vector2(10.7, -1.4), Vector2(13.5, -1.4), 1.6, false],
		[Vector2(16, -6.5), Vector2(16, -9.5), 2.0, false],
		[Vector2(18.5, -4.25), Vector2(21.5, -4.25), 1.8, false],
		# into the residential block -- the courtyard-house approach
		# (originally a dead-straight run to (25,-12), the house's old
		# yaw-0 door) now ends at (25.56,-12.04), that door's own new
		# position after the house picked up its 8-degree yaw below.
		[Vector2(18.5, -13.0), Vector2(21.0, -13.0), 1.8, false],
		[Vector2(25, -8), Vector2(25.56, -12.04), 1.8, false],
		[Vector2(29, -13.5), Vector2(31.5, -13.5), 1.8, false],
		[Vector2(38.5, -11.5), Vector2(41.0, -11.5), 1.8, false],
		[Vector2(45.75, -8), Vector2(45.75, -5), 1.8, false],

		# souk -> the caravanserai quarter: re-threaded through the
		# de-gridded house trio (now at roughly (-22,-2), (-30,4.5),
		# (-20.5,9) -- no longer two of them sharing x=-22) with a short
		# spur lane up to the north-easternmost house instead of a
		# single straight run.
		[Vector2(-18.0, -3.0), Vector2(-20.5, -1.5), 1.8, false],
		[Vector2(-20.5, -1.5), Vector2(-24.0, 1.0), 1.8, false],
		[Vector2(-24.0, 1.0), Vector2(-22.5, 5.5), 1.6, false],
		[Vector2(-24.0, 1.0), Vector2(-28.0, 4.0), 1.8, false],
		[Vector2(-28.0, 4.0), Vector2(-33.0, 5.0), 1.8, true],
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
	# The two spots by the second courtyard house's door and the loom
	# house's door (originally (44.9,-14.4) and (48.9,1.4)) are carried
	# around by the same rotation as their buildings below -- re-derived
	# from the building centre + original local offset, same as every
	# NPC/clue tied to those two houses.
	for spot in [
		Vector3(25.9, 0, -1.6), Vector3(16.9, 0, -1.1), Vector3(16.9, 0, -9.1),
		Vector3(45.75, 0, -14.05), Vector3(47.99, 0, 1.52), Vector3(-3.6, 0, -13.6),
		Vector3(5.4, 0, -14.1), Vector3(-3.6, 0, -24.1), Vector3(5.4, 0, -24.1),
	]:
		Buildings.potted_plant(self, spot)

	# A walled garden corner in each of the two courtyard houses --
	# positions and yaw both carried around by the same rotation as the
	# houses themselves (originally (27,-14)/yaw 0 and (42,-13)/yaw 90).
	Buildings.garden_plot(self, Vector3(27.26, 0, -14.30), Vector2(1.4, 1.0), 8.0)
	Buildings.garden_plot(self, Vector3(42.59, 0, -13.45), Vector2(1.2, 0.9), 75.0)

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
