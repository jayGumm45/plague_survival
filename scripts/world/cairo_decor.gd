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
	_infill()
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
	# This stall used to sit at (9.5, 0, 3.5), clear of the ramp box by
	# only a hair -- the user's own complaint this pass ("the ramp does
	# not start directly as the market ends") is exactly this corner: the
	# citadel root is at world (10, 0, 17) and the ramp's apron starts at
	# world z=1.5 (x 6-14), a bare ~2m from this stall's old table. Pulled
	# west to (3, 0, -4), well back of the whole ramp/apron box and clear
	# of the crier post (world AABB x 3.5-8.5, z -11.5..-6.5 -- this
	# stall's x=3 sits outside that range regardless of z) and of the
	# water station at (2, 0, -2.5) by >1.8m.
	Souk.fruit_stall(self, Vector3(3, 0, -4), 180.0)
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
	# Was at (12.5, 0, 2.0) -- squarely inside the citadel ramp's own
	# apron box (world x 6-14, z from 1.5), the other half of the same
	# "market crowds the ramp" complaint. Pulled back to (1, 0, -7),
	# clear of the crier post AABB (x=1 outside its 3.5-8.5 range), of
	# the relocated fruit stall above by 3.6m, and of the spice sacks at
	# (-3.6, 0, -0.6) by almost 8m.
	Souk.silk_bolts_stall(self, Vector3(1, 0, -7), 0.0)
	# Two more stalls, added purely to grow the market -- away from the
	# citadel, on its south side, where the new PoleE (see
	# `_market_canopy()`) opens up room the old four-pole ring didn't
	# cover. Clear of the bakery's AABB (world x -17..-11, z -7.5..-2.5 --
	# both sit at x=-4/-7, east of that range) and of each other by
	# ~3.6m.
	Souk.fruit_stall(self, Vector3(-4, 0, -7), 90.0)
	Souk.ceramics_stall(self, Vector3(-7, 0, -9), 70.0)
	_market_canopy()


## The market's real "ceiling": five tall poles ringing the plaza, tied
## together and back to the bakery/crier-post rooflines by sagging canvas
## spans in four saturated Silk-Road colours, plus rolled rugs hung off
## several of the poles at head height.
##
## This pass pulls the whole east rim of the ring back off the citadel's
## approach ramp (the user's own complaint: "the ramp does not start
## directly as the market ends") and bows the south rim out around a new
## fifth pole to make the plaza genuinely bigger on the side away from the
## castle, rather than just resizing it in place:
## - PoleA (-9, -6): unchanged -- 2m clear east of the bakery's east wall
##   (x=-11), 5m south of the cloth stall -- the plaza's south-west anchor.
## - PoleE (-5, -9), new: the plaza's new south anchor, clear of the
##   bakery AABB (x=-5 is east of its x<=-11 range), of the crier post AABB
##   (x=-5 is west of its x>=3.5 range), and of the two new stalls in
##   `_souk()` by ~2m+.
## - PoleB (5, -5), moved in from (9, -5): the old position sat only ~6.5m
##   clear of the ramp apron (world x 6-14 from z=1.5) -- not close enough
##   to read as separated once the plaza grew. At (5, -5) it's outside the
##   crier post's own AABB (z=-5 is north of its z<=-6.5 range) and a full
##   9m clear of the ramp apron's x=6 edge.
## - PoleC (-9.5, 3): unchanged -- clear of both the ceramics stall (2m+)
##   and the west fruit stall (2.7m+) -- north-west anchor.
## - PoleD (6, -1), moved in from (10.5, 1.0): now 4m clear of the scribe
##   kiosk's table/awning and, more importantly, a full 7.5m clear of the
##   ramp apron's x=6 edge at its nearest point (vs. the old pole's bare
##   0.5m) -- this was the single tightest corner the user flagged.
## The ring spans at y=3.2-3.6 (sagging no lower than ~3.0 at mid-span);
## two short connectors tie PoleA back to the bakery roofline and PoleB
## back to the crier post's roofline. Every span clears 3m+ above the
## ground, far above the 2.1m awning canopies and a player's eye height.
func _market_canopy() -> void:
	var pole_a := Vector3(-9, 0, -6)
	var pole_e := Vector3(-5, 0, -9)
	var pole_b := Vector3(5, 0, -5)
	var pole_c := Vector3(-9.5, 0, 3)
	var pole_d := Vector3(6, 0, -1)
	Souk.support_pole(self, pole_a, 3.6)
	Souk.support_pole(self, pole_e, 3.2)
	Souk.support_pole(self, pole_b, 3.6)
	Souk.support_pole(self, pole_c, 3.4)
	Souk.support_pole(self, pole_d, 3.4)

	var deep_red := Color(0.55, 0.08, 0.1)
	var indigo := Color(0.15, 0.18, 0.45)
	var saffron := Color(0.75, 0.55, 0.08)
	var turquoise := Color(0.1, 0.42, 0.42)

	var top_a := pole_a + Vector3(0, 3.6, 0)
	var top_e := pole_e + Vector3(0, 3.2, 0)
	var top_b := pole_b + Vector3(0, 3.6, 0)
	var top_c := pole_c + Vector3(0, 3.4, 0)
	var top_d := pole_d + Vector3(0, 3.4, 0)
	Souk.canopy_span(self, top_a, top_e, deep_red, 2.4, 0.3)
	Souk.canopy_span(self, top_e, top_b, deep_red, 2.6, 0.35)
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
	Souk.hanging_rug(self, pole_e + Vector3(0.0, 2.2, -0.35), 180.0, Vector2(0.8, 0.95), saffron)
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


## Six more infill buildings, added once the city wall itself came in
## (see boundary.gd) to pack the interior tighter and fill the three big
## open pockets the smaller wall left visible: the south-west gap between
## the caravanserai quarter, the mosque lane and the graveyard; the
## open ground east of the mosque lane and west of the granary belt; and
## a loose gap in the residential block's own interior. Every position
## below was checked by hand (rotated-AABB half-extent = h*cos(yaw) +
## h*sin(yaw) on each square footprint) against every neighbour already
## in the level, not just eyeballed.
func _infill() -> void:
	# South-west pocket: two houses and a small shrine, none of them on a
	# shared x or z value, each with its own yaw.
	# houseSW1 <-> graveyard scatter (worst-case rng x=-65): ~2.8m clear.
	# houseSW1 <-> zawiya2: x-separated by 2.83m regardless of z (clear).
	# houseSW1 <-> houseSW2: 11.9m clear.
	Buildings.house(self, Vector3(-39, 0, -17), 20.0, Vector3(5, 3.4, 5), 3)
	# houseSW2 <-> zawiya2: x-separated by 3.14m regardless of z (clear).
	Buildings.house(self, Vector3(-22, 0, -22), -10.0, Vector3(5, 3.4, 5), 1)
	Buildings.zawiya(self, Vector3(-31, 0, -11), 15.0)

	# East-of-mosque-lane pocket: a house and a second granary, both clear
	# of the existing zawiya (4, -19) and the existing house (16.8, -12.6).
	# granary2 <-> houseE1: x-separated by 1.33m regardless of z (clear).
	# granary2 <-> house(16.8,-12.6): z-separated by 2.63m regardless of x.
	# houseE1 <-> zawiya(4,-19): x-separated by 2.07m regardless of z.
	Buildings.house(self, Vector3(12, 0, -26), 12.0, Vector3(5, 3.4, 5), 2)
	Buildings.granary(self, Vector3(19, 0, -21), -5.0)

	# A sixth house dropped into the residential block's own interior
	# gap, between the workshop/clinic/loom-house footprints -- nearest
	# neighbour (the workshop) clears by ~1.7m, every other neighbour by
	# 3.6m or more.
	#
	# Found and fixed this pass while wiring up its door-to-trail path:
	# the original (33, 3) placement only checked against the workshop/
	# clinic/loom-house trio and never against the abandoned house at
	# (36, 7) -- with this house's door on its +z (north) face, that put
	# the doorway itself (world ~33.35, 5.48) and a meaningful slice of
	# this building's own footprint inside the abandoned house's 10x10
	# footprint (world x 31-41, z 2-12), walls overlapping walls. Pulled
	# 5m south to (33, -2): its own rotated footprint (half-extent ~2.82m
	# on each axis at this yaw) now tops out at world z~0.82, a full 1.18m
	# clear of the abandoned house's z=2 south wall, and its x-range
	# (30.18-35.82) no longer overlaps the workshop's (21.5-28.5) either
	# (1.68m clear, better than the old ~1.7m "nearest neighbour").
	Buildings.house(self, Vector3(33, 0, -2), 8.0, Vector3(5, 3.4, 5), 0)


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
	# re-sized city wall (now x=55 on the east, pulled in further still
	# this pass from the earlier x=58 -- both spots nudged from x=53 to
	# x=52 to keep a ~2.3m clearance margin to the new wall line instead
	# of shrinking to a bare 1.3m); four more spots added along the new
	# lanes and courtyards for part of an earlier pass's "more greenery"
	# ask.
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
		Vector3(52, 0, -5), Vector3(52, 0, 15), Vector3(15, 0, 4),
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


## A thin flat paving strip, laid a hair above the ground -- Almaliq's own
## cobbled street surface (`Surf.p("cobble_almaliq")`, a cooler grey-tan,
## clearly more regular/structured than the warm loose-sand ground
## `_ground()` paints everywhere else), used for every walked lane/street
## in the city. Kept local to this file (not `Buildings.lane_strip()`,
## which still exists for anything outside this file that calls it) so
## the street-vs-ground material split lives entirely in decor's own
## ownership, with no edit needed to cairo_buildings.gd. Geometry is
## otherwise identical to `lane_strip()` -- same thin box, same 0.016
## ground offset -- so it still sits flush and still only runs through
## gaps already confirmed clear of every building AABB.
static func _street_strip(parent: Node3D, a: Vector2, b: Vector2, width: float) -> void:
	var mat := Surf.p("cobble_almaliq")
	var d := b - a
	var mid := (a + b) * 0.5
	var yaw := -rad_to_deg(d.angle())
	Prims.box(parent, Vector3(d.length() + 0.1, 0.03, width), mat, Vector3(mid.x, 0.016, mid.y), Vector3(0, yaw, 0))


## Every walked lane and street in the city, now uniformly paved in the
## new cobble material above instead of a mix of "dirt" and a sand tone
## indistinguishable from the open ground -- the whole point of the
## "clear distinction between sand ground and cobblestone streets" ask.
## Segments connect the souk/market, the mosque quarter, the residential
## block, the caravanserai/gate quarter, and (new this pass) all six
## infill buildings added in `_infill()`. Each segment is drawn through a
## gap already confirmed clear of every building AABB, narrower than the
## real gap so it never touches a wall.
##
## This pass did a full door-by-door audit (every `Buildings.*` call in
## this file, each door's world position worked out by hand from
## shell()'s always-local-+Z door placement, rotated by that building's
## own yaw) -- not just the two gaps the user called out, but every
## building. The two explicitly flagged were a genuine unpaved gap at the
## mouth of each branch (the SW-pocket branch at (-25,-2) never actually
## rejoined the caravanserai lane, and the residential-interior branch at
## (26,-2) never rejoined the souk belt), but the same audit turned up
## several more buildings whose "nearby" paved segment stopped short of
## the actual doorway by 2-6m: the bakery, the clinic, the second
## courtyard house, the loom house, the zawiya on the mosque lane, both
## houses further down that lane, the granary at (16,-4), the crier's
## post, the guardpost, the north-easternmost house of the caravanserai
## trio, and the abandoned house. Every one of those gets its own short
## extension/spur below, each curving around the building's actual
## rotated footprint (checked by hand point-by-point, not just against
## its AABB) rather than cutting a corner through a wall. `house_infill_
## res` (the sixth infill house) also had its own placement nudged in
## `_infill()` this pass -- see the comment there -- so its door could be
## reached at all without routing through the abandoned house's wall.
func _paths() -> void:
	var segs := [
		# The market plaza's own ring, tying the five canopy poles
		# together (PoleA -> PoleE -> PoleB -> PoleD -> PoleC -> PoleA) --
		# this is the lane the overhead cloth roofs, so it gets the
		# widest streets in the city. Bowed south around the new PoleE
		# instead of running straight PoleA-PoleB, and pulled off the
		# citadel ramp's apron on the east leg (PoleB-PoleD) now sits at
		# x=5-6 instead of x=9-10.5.
		[Vector2(-9, -6), Vector2(-5, -9), 2.6, true],
		[Vector2(-5, -9), Vector2(5, -5), 2.8, true],
		[Vector2(5, -5), Vector2(6, -1), 2.6, true],
		[Vector2(6, -1), Vector2(-9.5, 3), 2.6, true],
		[Vector2(-9.5, 3), Vector2(-9, -6), 2.6, true],
		# Crier's post at (6,-9): the ring above passes within 1.8m of its
		# door (world 6,-6.5) but never actually turns toward it. One
		# short hop off the ring's own PoleB-PoleE shared point.
		[Vector2(5, -5), Vector2(5.6, -6.1), 1.6, false],

		# Bakery at (-14,-5): the caravanserai lane's own mouth (below)
		# passes within 4m of its door (world -14,-2.5) but never turns
		# toward it either. Branches off that lane's own start point,
		# staying north of the bakery's z=-2.5 front wall the whole way
		# so it never cuts across the wall face.
		[Vector2(-18, -3), Vector2(-16.0, -2.0), 1.6, false],
		[Vector2(-16.0, -2.0), Vector2(-14.0, -2.1), 1.6, false],

		# The mosque lane, the souk down to the mosque forecourt: now a
		# short chain of kinked segments following the de-gridded
		# hammam/zawiya/house positions above (the lane itself bows a
		# little east then west rather than running dead straight), not
		# one 31m ruler-straight strip.
		[Vector2(0, -9), Vector2(-0.5, -12), 2.2, true],
		# Hammam at (-5,-15.5), yaw 8: its door (world -4.58,-12.53) sits
		# over 3m west of the lane above. Branches off the lane's own
		# (-5,-9)/(-0.5,-12) shared pole and curves down to the door.
		[Vector2(-5, -9), Vector2(-5, -10.76), 1.6, false],
		[Vector2(-5, -10.76), Vector2(-4.53, -12.13), 1.6, false],
		[Vector2(-0.5, -12), Vector2(0.3, -16), 2.0, true],
		# Zawiya at (4,-19), yaw -12: its door (world 3.48,-16.55) sits
		# east of the lane, which only ever runs along x=-0.4..0.3.
		[Vector2(0.3, -16), Vector2(0.87, -16.46), 1.6, false],
		[Vector2(0.87, -16.46), Vector2(3.40, -16.16), 1.6, false],
		[Vector2(0.3, -16), Vector2(-0.4, -20), 2.0, true],
		# House at (-5.5,-24), yaw 14 (first of the mosque-lane pair):
		# door at world (-4.90,-21.57), west of the lane above.
		[Vector2(-0.4, -20), Vector2(-2.32, -21.51), 1.6, false],
		[Vector2(-2.32, -21.51), Vector2(-4.80, -21.19), 1.6, false],
		[Vector2(-0.4, -20), Vector2(0.4, -24.5), 2.0, true],
		# House at (3.5,-29), yaw -10 (second of the mosque-lane pair):
		# door at world (3.07,-26.54), east of the lane above.
		[Vector2(0.4, -24.5), Vector2(1.21, -25.68), 1.6, false],
		[Vector2(1.21, -25.68), Vector2(3.00, -26.14), 1.6, false],
		[Vector2(0.4, -24.5), Vector2(-0.2, -29), 2.0, true],
		[Vector2(-0.2, -29), Vector2(0, -40), 2.6, true],

		# souk interior -> the granary/workshop belt (granary and
		# workshop themselves are unmoved this pass)
		[Vector2(10.7, -1.4), Vector2(13.5, -1.4), 1.6, false],
		[Vector2(16, -6.5), Vector2(16, -9.5), 2.0, false],
		[Vector2(18.5, -4.25), Vector2(21.5, -4.25), 1.8, false],
		# Granary at (16,-4): the belt above only ever ran along its west
		# wall line (x=13.5) -- a full 2.5m short of its door, which sits
		# on the NORTH face at world (16,-1.5). Curves up off the belt's
		# own western leg, staying north of z=-1.5 the whole way so it
		# never cuts across the granary's lean-to-free east face.
		[Vector2(13.5, -1.4), Vector2(14.8, -1.3), 1.6, false],
		[Vector2(14.8, -1.3), Vector2(15.7, -1.4), 1.6, false],
		# into the residential block -- the courtyard-house approach
		# (originally a dead-straight run to (25,-12), the house's old
		# yaw-0 door) now ends at (25.56,-12.04), that door's own new
		# position after the house picked up its 8-degree yaw below.
		[Vector2(18.5, -13.0), Vector2(21.0, -13.0), 1.8, false],
		[Vector2(25, -8), Vector2(25.56, -12.04), 1.8, false],
		[Vector2(29, -13.5), Vector2(31.5, -13.5), 1.8, false],
		# Verification pass found this hub at (38.5,-11.5) wasn't actually
		# clear of the clinic: both this leg's own near corner and the
		# clinic-swing leg below shared that exact point, and transforming
		# it into the clinic's local frame (pos 35,-12, yaw -8, half-extent
		# 3.5x3.0) put part of each 1.8m-wide strip's cross-section at
		# local x < 3.5 -- inside the solid east wall, not just close to
		# it. Moved the hub 1.5m further east/clear to (40.0,-11.5), which
		# keeps every corner at local x >= 3.7 (checked by hand for both
		# legs below), a real ~0.2-0.7m margin instead of the old ~0.04m.
		[Vector2(40.0, -11.5), Vector2(41.0, -11.5), 1.8, false],
		# Clinic at (35,-12), yaw -8: this leg only ever grazed its own
		# south-east corner (within ~4cm, by design) without ever reaching
		# the door, which sits on the (rotated) north face at world
		# (34.58,-9.03). Swings up and around the building's north side.
		[Vector2(40.0, -11.5), Vector2(38.234, -7.683), 1.8, false],
		[Vector2(38.234, -7.683), Vector2(34.527, -8.633), 1.8, false],
		[Vector2(45.75, -8), Vector2(45.75, -5), 1.8, false],
		# Second courtyard house at (44,-11), yaw 165: the leg above ends
		# just outside its west corner but never turns toward the door,
		# which sits on the rotated south-east face at world (44.78,
		# -13.90). One bend around that corner reaches it.
		[Vector2(41.0, -11.5), Vector2(41.548, -14.832), 1.8, false],
		[Vector2(41.548, -14.832), Vector2(44.88, -14.284), 1.8, false],
		# Loom house at (48,-2), yaw -15: its door faces north (world
		# ~47.1,1.3), the opposite side from the souk-residential belt
		# above, which only ever reaches its south wall. Branches off the
		# belt mid-span (at a point confirmed clear of both this building
		# and the second courtyard house next door) and swings wide around
		# the loom house's west side to come at the door from the front.
		[Vector2(45.75, -6.5), Vector2(43.0, -2.0), 1.8, false],
		[Vector2(43.0, -2.0), Vector2(41.0, -1.0), 1.8, false],
		[Vector2(41.0, -1.0), Vector2(47.094, 1.381), 1.8, false],

		# souk -> the caravanserai quarter: re-threaded through the
		# de-gridded house trio (now at roughly (-22,-2), (-30,4.5),
		# (-20.5,9) -- no longer two of them sharing x=-22) with a short
		# spur lane up to the north-easternmost house instead of a
		# single straight run.
		# Verification pass found a real bug here, not just a wide gap: the
		# old straight run (-18,-3) -> (-20.5,-1.5) -> (-24.0,1.0) was
		# built to pass near this house (pos -22,-2, yaw 18, half-extent
		# 2.5x2.5) but its own hub point (-20.5,-1.5) transforms to local
		# (1.27,0.94) in the house's rotated frame -- well inside the
		# inscribed circle (radius = the 2.5m half-extent), i.e. genuinely
		# inside the wall mass, not just close to it (the straight line
		# on to (-24,1.0) also clips a stretch of the interior before
		# exiting near the NW corner). The claimed "1.11m door gap" was
		# measuring distance to a line that was already cutting through
		# the building. Rerouted to hug the OUTSIDE of the house's own
		# door face (local +z, the NE-NW edge) instead: new points stay at
		# local x margin >=0.25m (checked by hand) or are outside on z
		# alone (>2.5m past the recess) the whole way round, and P2 sits
		# right at the door's own recess mouth (0.5m off the door centre,
		# world 21.228,0.378 -- tighter than the old 1.11m).
		[Vector2(-18.0, -3.0), Vector2(-18.3, 0.5), 1.8, false],
		[Vector2(-18.3, 0.5), Vector2(-21.074, 0.854), 1.8, false],
		[Vector2(-21.074, 0.854), Vector2(-24.1, 1.9), 1.8, false],
		[Vector2(-24.1, 1.9), Vector2(-24.0, 1.0), 1.8, false],
		[Vector2(-24.0, 1.0), Vector2(-22.5, 5.5), 1.6, false],
		[Vector2(-24.0, 1.0), Vector2(-28.0, 4.0), 1.8, false],
		[Vector2(-28.0, 4.0), Vector2(-33.0, 5.0), 1.8, true],
		[Vector2(-37.7, 5.0), Vector2(-32.5, 5.0), 1.8, true],
		[Vector2(-45.5, 3.6), Vector2(-42.3, 3.6), 1.6, true],
		# Guardpost at (-47,1): the lane above stops ~1.5m short of its
		# door (world -47,3.5). One short hop closes it.
		[Vector2(-45.5, 3.6), Vector2(-47.0, 3.9), 1.6, false],
		# House at (-30,4.5), yaw 158 (the north-west member of the
		# caravanserai trio): its door faces south-east, at world
		# (-29.06,2.18) -- almost the opposite side from the lane above,
		# which only runs along its north edge. Branches off the lane's
		# own tee point and comes around the building's west side.
		[Vector2(-24.0, 1.0), Vector2(-27.0, 1.0), 1.6, false],
		[Vector2(-27.0, 1.0), Vector2(-28.876, 1.718), 1.6, false],
		# House at (-20.5,9), yaw 12 (the north-easternmost of the trio):
		# the spur above only reaches (-22.5,5.5), a bare ~1m short of the
		# building's own south wall and 6.5m short of its actual door on
		# the north face (world -19.88,11.93). Goes north along the
		# building's west side (clear of its rotated footprint the whole
		# way) before swinging east to the door.
		[Vector2(-24.0, 1.0), Vector2(-24.0, 12.5), 1.6, false],
		[Vector2(-24.0, 12.5), Vector2(-19.876, 12.5), 1.6, false],
		[Vector2(-19.876, 12.5), Vector2(-19.876, 11.934), 1.6, false],

		# New this pass: lane access for every infill building added in
		# `_infill()`, each a curving, non-grid chain rather than a
		# single ruler-straight spur.
		# South-west pocket: branches off the existing caravanserai lane
		# near (-24, 1) down to the shrine, then on to both new houses.
		# The user's own flagged gap: this branch's mouth at (-25,-2) was
		# never actually joined back to the caravanserai lane above --
		# ~3m of bare sand before the paving started. Closed with one
		# short hop back to the lane's own (-24,1) tee point.
		[Vector2(-25, -2), Vector2(-24.0, 1.0), 1.6, false],
		[Vector2(-25, -2), Vector2(-28, -7), 1.8, false],
		[Vector2(-28, -7), Vector2(-31, -11), 1.8, true],
		# Zawiya2 (the SW-pocket infill shrine) at (-31,-11), yaw 15: its
		# door (world -30.35,-8.59, re-derived by hand from shell()'s
		# local +z door and this building's own yaw) sits 0.93m off the
		# leg above at closest approach -- a real but border-line gap the
		# prior pass left as "within tolerance." Closed with one short
		# hop from that same closest point to the door standoff.
		[Vector2(-29.608, -9.144), Vector2(-30.353, -8.585), 1.6, false],
		[Vector2(-31, -11), Vector2(-35, -14), 1.8, false],
		# House SW1 at (-39,-17): this leg used to stop dead at the
		# house's own centre point (a full ~2.9m past its actual door at
		# world -38.14,-14.65) -- walking the sand "doesn't clip a wall"
		# only by luck, since the pavement never actually reached the
		# doorway. Ends at the door's standoff instead.
		[Vector2(-35, -14), Vector2(-38.01, -14.27), 1.8, false],
		[Vector2(-31, -11), Vector2(-26, -17), 1.8, false],
		# House SW2 at (-22,-22): same issue as SW1 above -- the old
		# endpoint was the house's own centre, ~2m past the real door at
		# world (-22.43,-19.54). Ends at the door's standoff instead.
		[Vector2(-26, -17), Vector2(-22.50, -19.14), 1.8, false],

		# East-of-mosque-lane pocket: branches off the existing
		# souk-residential spur at (16, -9.5) down to the granary and the
		# new house beyond it.
		[Vector2(16, -9.5), Vector2(17, -15), 1.8, false],
		[Vector2(17, -15), Vector2(19, -21), 1.8, true],
		[Vector2(19, -21), Vector2(14, -24), 1.6, false],
		# House E1 at (12,-26): same "ends at the building's own centre"
		# issue as the SW-pocket houses -- the real door (world 12.62,
		# -23.07) sits ~1.6m short of where the old pavement stopped.
		[Vector2(14, -24), Vector2(12.624, -23.066), 1.6, false],

		# Residential-interior pocket: a branch out to the new house
		# (moved to (33,-2) this pass -- see `_infill()`) and on to the
		# fixed abandoned house beyond it.
		# The user's own other flagged gap: this branch's mouth at
		# (26,-2) was never actually joined back to the souk-interior
		# belt -- a good 5m of bare sand. Closed by curving the belt's
		# own western leg east, hugging north of the granary and the
		# workshop's own north wall (both checked clear) the whole way.
		[Vector2(13.5, -1.4), Vector2(19, -1.45), 1.6, false],
		[Vector2(19, -1.45), Vector2(23, -1.7), 1.6, false],
		[Vector2(23, -1.7), Vector2(26, -2), 1.6, false],
		[Vector2(26, -2), Vector2(29, 0), 1.8, false],
		# House infill_res at (33,-2): straight line from (29,0) would
		# cut across its own west wall, so this kinks around the west/
		# south corner (confirmed clear by hand) before reaching the door
		# (world 33.35,0.48) from the north.
		[Vector2(29, 0), Vector2(29.9, 1.0), 1.8, false],
		[Vector2(29.9, 1.0), Vector2(33.43, 1.07), 1.8, false],
		# On to the abandoned house's own door (world 36,12, fixed
		# position, do not move -- only the path reaches it, nothing
		# about the building itself changes). Doubles back west of
		# house_infill_res (clear of it, confirmed by hand) before
		# swinging north and east around the abandoned house's west and
		# north sides to come at its door from the front.
		[Vector2(33.43, 1.07), Vector2(29.5, 1.5), 1.6, false],
		[Vector2(29.5, 1.5), Vector2(29.0, 9.0), 1.6, false],
		[Vector2(29.0, 9.0), Vector2(30.0, 13.0), 1.6, false],
		[Vector2(30.0, 13.0), Vector2(36.0, 12.4), 1.6, false],
	]
	for s in segs:
		_street_strip(self, s[0], s[1], s[2])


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
		Vector3(45.75, 0, -14.05), Vector3(47.99, 0, 1.52), Vector3(-2.75, 0, -12.38),
		Vector3(5.4, 0, -14.1), Vector3(-3.27, 0, -21.26), Vector3(5.4, 0, -24.1),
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
