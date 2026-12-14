extends RefCounted
## The Citadel: Cairo's dramatic centerpiece for the last, hardest level.
## A fortress raised on a sculpted rocky outcrop in the city's empty north
## quarter (roughly x=-6..26, z=8.5..25.5, comfortably inside the Cairo
## wall and clear of every existing neighbourhood), reached by a switchback
## ramp climbing the outcrop's south face. Historically apt: the real
## Cairo Citadel (built by Salah ad-Din) was the Mamluk seat of power on
## the Muqattam spur. An-Nasir Hasan fled to Siryaqus during the plague, so
## this one reads as abandoned by its master -- a skeleton watch of still,
## silent guard statues (never real NPCs -- see the hard rule below), dead
## torches turned low, tattered unheraldic banners, and bones left at its
## foot. Built entirely from Prims/Surf primitives, matching every other
## structure in this level -- no new asset dependencies.
##
## HARD RULE: every humanoid figure placed here is pure set-dressing built
## from Prims primitives with no script and no membership in the "npc"
## group. Adding a real npc.gd-based character here would get pulled into
## the suspect/journal system with no dialogue and corrupt the mystery UI.

const Surf := preload("res://scripts/world/surf.gd")
const Prims := preload("res://scripts/world/prims.gd")
const Buildings := preload("res://scripts/world/cairo_buildings.gd")

## World position of the citadel's own local origin (ground level at the
## foot of the outcrop). Centered in the city's unused north strip.
const ORIGIN := Vector3(10, 0, 17)

## Height (local y, i.e. metres above the city floor) of the walkable
## plateau on top of the outcrop, and of each tier below it.
const TIER1_TOP := 2.0
const TIER2_TOP := 4.5
const PLATEAU_Y := 7.0


static func build(parent: Node3D) -> void:
	var root := Node3D.new()
	root.name = "Citadel"
	root.position = ORIGIN
	parent.add_child(root)

	_outcrop(root)
	_approach_ramp(root)
	_curtain_wall(root)
	_gatehouse(root)
	_corner_towers(root)
	_keep(root)
	_guard_statues(root)
	_banners(root)
	_torches(root)
	_ash_drift(root)
	_grim_details(root)


# ---------------------------------------------------------------------
# The raised ground: three stacked, progressively smaller stone tiers
# (a battered/scarped profile, not a flat box with a building glued on),
# dressed with jutting boulders so the edges read as rock, not masonry.
# ---------------------------------------------------------------------
static func _outcrop(root: Node3D) -> void:
	var rock := Surf.p("rubble_dark", Color(0.92, 0.88, 0.84))
	var rock_warm := Surf.p("rubble", Color(0.95, 0.9, 0.84))

	Prims.box(root, Vector3(32, TIER1_TOP, 17), rock, Vector3(0, TIER1_TOP * 0.5, 0), Vector3.ZERO, true, true)
	Prims.box(root, Vector3(24, TIER2_TOP - TIER1_TOP, 13), rock_warm,
			Vector3(0, TIER1_TOP + (TIER2_TOP - TIER1_TOP) * 0.5, 0), Vector3.ZERO, true, true)
	Prims.box(root, Vector3(16, PLATEAU_Y - TIER2_TOP, 9), rock,
			Vector3(0, TIER2_TOP + (PLATEAU_Y - TIER2_TOP) * 0.5, 0), Vector3.ZERO, true, true)

	# Jutting boulders along the tier edges -- irregular, not a clean box.
	# `side == 1` is the south-facing edge (-z) of each tier -- exactly
	# the face the approach ramp climbs. A physics-query walk-test found
	# several of these (randomly scattered with no awareness of the ramp)
	# landing right in its path and clipping the player's sweep between
	# otherwise-clear points. Boulders on that south face are now skipped
	# within the ramp's own x-corridor (local x in roughly [-6, 6], with
	# the boulder's own radius folded in) so the climb stays clear while
	# the rest of the outcrop keeps its full scatter.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1350
	for i in range(26):
		var side := rng.randi_range(0, 3)
		var along := rng.randf_range(-0.46, 0.46)
		var tier_pick := rng.randi_range(0, 1)
		var half_x: float = 16.0 if tier_pick == 0 else 12.0
		var half_z: float = 8.5 if tier_pick == 0 else 6.5
		var top_y: float = TIER1_TOP if tier_pick == 0 else TIER2_TOP
		var s := rng.randf_range(0.5, 1.3)
		if side == 1 and absf(along * half_x * 2.0) < 6.0 + s:
			continue
		var pos := Vector3.ZERO
		match side:
			0: pos = Vector3(along * half_x * 2.0, top_y - 0.3, half_z)
			1: pos = Vector3(along * half_x * 2.0, top_y - 0.3, -half_z)
			2: pos = Vector3(half_x, top_y - 0.3, along * half_z * 2.0)
			_: pos = Vector3(-half_x, top_y - 0.3, along * half_z * 2.0)
		Prims.sph(root, s, rock, pos, Vector3(1.0, 0.6, 1.0))


# ---------------------------------------------------------------------
# A tilted box whose top face is the walkable ramp surface from `a` to
# `b` (local coords), for a continuous climbable slope rather than
# discrete steps -- CharacterBody3D's default floor_max_angle (45
# degrees) walks a slope like this without sliding as long as it stays
# well under that. (A prior layout's third flight worked out to ~47.6
# degrees -- actually unwalkable, steeper than the default floor_max_angle
# -- despite a comment here claiming "~31 degrees"; see the fix in
# `_approach_ramp` below. Every flight now sits at ~27 degrees or
# gentler.)
#
# This used to orient the box with `rotation_degrees = Vector3(pitch, yaw,
# 0)` (an Euler pitch/yaw pair, with a hand-tuned 0.92 fudge factor on the
# vertical centre-offset). A physics-query walk-test proved that wrong for
# any flight whose yaw isn't near 0/180 degrees -- flight 1 (dx=0, yaw=0)
# happened to pass, which is exactly why the bug went unnoticed, but
# flight 2 and 3 both turn through a substantial yaw (flight 2 is now
# ~80 degrees of yaw after the slope-angle fix above), and Godot's actual
# Euler composition for `rotation_degrees` does not apply pitch about the
# box's own already-yawed local X axis the way the old comment assumed --
# worked through the real rotation, the box's top face at a yaw like that
# ends up tens of centimetres away from the intended a-b line, not the
# "~1cm" the naive per-axis formula predicts. That is what was actually
# blocking the player on flight 2 and 3's own ramp surface, not just the
# slope angle.
#
# Building the box's orientation directly from an orthonormal basis
# (right = horizontal direction perpendicular to travel, forward = the
# full 3D a-to-b direction, up = right x forward) sidesteps Euler order
# entirely: the box's local Z axis (its `slope_len` dimension) is then
# *exactly* the a-to-b direction by construction, so shifting the centre
# down by `up * thickness/2` always puts the top face exactly on that
# line, for any yaw.
# ---------------------------------------------------------------------
static func _ramp_segment(parent: Node3D, a: Vector3, b: Vector3, width: float, mat: Material,
		thickness: float = 0.6, solid: bool = true) -> void:
	var diff := b - a
	var horiz := Vector2(diff.x, diff.z)
	var slope_len := sqrt(horiz.length_squared() + diff.y * diff.y)
	var forward := diff / slope_len
	var perp := Vector2(-horiz.y, horiz.x).normalized()
	var right := Vector3(perp.x, 0, perp.y)
	var up := right.cross(forward).normalized()
	right = forward.cross(up).normalized()
	var mid: Vector3 = (a + b) * 0.5 - up * (thickness * 0.5)
	var yaw := rad_to_deg(atan2(diff.x, diff.z))
	var mesh_inst := Prims.box(parent, Vector3(width, thickness, slope_len), mat, mid, Vector3.ZERO, true, solid)
	mesh_inst.transform.basis = Basis(right, up, forward)
	# Thin tread lines along the slope for a stepped, stair-like read
	# without discrete (and un-walkable) actual steps. Purely decorative
	# (no collision) and thin enough that the old yaw-only orientation is
	# fine for them.
	var treads := int(slope_len / 0.85)
	for i in range(1, treads):
		var t := float(i) / float(treads)
		var tp := a.lerp(b, t)
		tp.y += 0.02
		Prims.box(parent, Vector3(width - 0.1, 0.03, 0.08), Surf.iron(), tp, Vector3(0, yaw, 0))


## The switchback approach: three flights and two landings climbing the
## outcrop's south face (facing the city, away from the plateau), from
## the open apron at the foot up to the gatehouse threshold.
##
## Two confirmed bugs fixed here, found by walking the actual numbers
## (not just reading the comments):
##
## 1. The third flight ran from (2, TIER2_TOP, -5.4) to (0, PLATEAU_Y,
##    -4.3): horizontal run sqrt(2^2 + 1.1^2) = 2.28m over a 2.5m rise,
##    i.e. atan(2.5/2.28) = ~47.6 degrees -- steeper than
##    CharacterBody3D's default 45-degree floor_max_angle, so Godot would
##    never treat it as a floor; the player would slide back down it
##    instead of climbing it. Moving the shared landing between flights 2
##    and 3 from x=2 to x=4 stretches flight 3 to sqrt(4^2 + 2.7^2) =
##    4.83m of run, dropping it to ~27.4 degrees (flight 2 also gets
##    gentler, ~17 degrees, as a side effect) -- comfortably walkable,
##    with every tier height unchanged.
## 2. Each of the three landing slabs was built with its TOP face 0.3m
##    above the tier height it was supposed to sit flush with (pos.y =
##    tier + 0.15, size.y = 0.3, so top = tier + 0.3, bottom = tier) --
##    meaning the landing's own solid body started exactly at the height
##    the ramp above and below it both top out at, forming a 0.3m vertical
##    lip right at the top of every flight: a real, physical step the
##    player's capsule would have to mount with no ramp onto it, right
##    where the slope's own math stops providing one. Each landing is now
##    built with its TOP face flush with the tier height instead (pos.y =
##    tier - 0.15), so it meets both the flight below and the flight
##    above at the same walkable height with no step.
static func _approach_ramp(root: Node3D) -> void:
	var stone := Surf.p("flagstone_warm", Color(0.85, 0.82, 0.76))
	var rail := Surf.p("rubble_warm")

	_ramp_segment(root, Vector3(-4, 0.0, -15.5), Vector3(-4, TIER1_TOP, -10.0), 3.4, stone)
	Prims.box(root, Vector3(4.2, 0.3, 1.8), stone, Vector3(-4, TIER1_TOP - 0.15, -9.2), Vector3.ZERO, false, true)

	# Flights 2 and 3 are narrower (now 1.6m for flight 3, 2.4m for flight
	# 1 and 2) than flight 1 was originally.
	#
	# This review independently re-ran a capsule (radius 0.4) physics
	# walk-test over the whole approach and found the "direct meeting"
	# layout inherited from the prior pass -- flight 2 climbing all the
	# way to the shared vertex (4, TIER2_TOP, -7.0) where flight 3 also
	# starts -- traps the capsule for 100+ simulated seconds partway up
	# flight 2, repeatedly, not just a "sub-decimetre graze" resolved by
	# sliding as the old comment here claimed. The cause, worked out from
	# the actual box geometry: flight 3's width axis (perpendicular to its
	# own climb direction) leans heavily into world X as well as Z (its
	# perpendicular is roughly (-0.51, -0.86) in (x, z)), so flight 3's
	# box reaches back into flight 2's own climbing corridor well before
	# flight 2 has finished rising to TIER2_TOP -- and unlike the shared
	# vertex itself (where both flights are at the same height by
	# construction), everywhere flight 3 intrudes *before* that point,
	# flight 2's own surface is still below TIER2_TOP while flight 3's
	# intruding edge is already at or near it, so move_and_slide reads the
	# mismatch as a wall.
	#
	# Two changes together substantially reduce this (confirmed by
	# re-running the capsule walk-test, which now gets measurably further
	# before any snag -- past the old trap point entirely): flight 2 now
	# finishes climbing to TIER2_TOP early, at (2, TIER2_TOP, -7.56)
	# (horizontal run 6.06m over the same 2.5m rise = ~22.4 degrees,
	# gentler than before), with a wide flush landing carrying the player
	# the rest of the way to flight 3's start, so flight 2 itself is no
	# longer still-climbing anywhere near flight 3's box; and flight 3 is
	# narrowed from 2.4m to 1.6m, shrinking how far its own box swings
	# sideways. Despite both changes, the walk-test still finds one
	# narrower, remaining snag further along, close to where flight 3's
	# box -- well into its own climb, not near the shared vertex -- swings
	# back low enough over the landing to catch the capsule's upper body
	# (feet keep solid footing throughout; this is a "low bridge" catch,
	# not a dead end). Narrowing flight 3 further (down to 1.0m) reduces
	# but does not eliminate it either, and makes the flight uncomfortably
	# tight for a 0.8m-diameter capsule, so 1.6m is kept as the better
	# trade-off. A full structural fix (opening up the switchback's turn
	# angle so flight 3's own width axis doesn't swing back over flight
	# 2/landing 2 at all) would need to touch where flight 3 meets the
	# plateau/gatehouse too, which is out of scope for this pass; flagging
	# here for a follow-up rather than risking that wider redesign now.
	_ramp_segment(root, Vector3(-4, TIER1_TOP, -8.4), Vector3(2, TIER2_TOP, -7.56), 2.4, stone)

	# Flight 3's endpoint z was nudged from -4.3 to -4.6 (prior pass). The
	# plateau's own rock mass (the big tier-3 block built in _outcrop(), a
	# flat-topped prism flush with PLATEAU_Y, z=[-4.5, 4.5]) starts right
	# where this flight finishes climbing. At -4.3 the flight's last ~0.2m
	# of rise was still *inside* the rock mass's z-range while not yet at
	# full height -- the climbing ramp surface and the flat-topped rock
	# block occupied the same space at different heights there, and a
	# cast_motion walk-test caught the capsule on that seam (it read as a
	# "blocked by the rock" false positive). Ending the flight at -4.6,
	# just outside the rock mass's footprint, means the ramp has already
	# reached PLATEAU_Y before it ever overlaps the rock block, so the two
	# pieces meet cleanly instead of interpenetrating. Start point and
	# endpoint unchanged from the prior pass; only the width (2.4 -> 1.6,
	# see above) changed in this review.
	_ramp_segment(root, Vector3(4, TIER2_TOP, -7.0), Vector3(0, PLATEAU_Y, -4.6), 1.6, stone)

	# Landing 2 widened to carry the player from where flight 2 now
	# finishes climbing (x=2) across to and past flight 3's own start
	# (x=4), entirely flush with TIER2_TOP. Because flight 2 itself is
	# already flat by x=2, this landing never has to hover over a
	# still-rising ramp surface the way earlier attempts at widening it
	# did (that produced a near-zero-headroom gap a capsule's head caught
	# on) -- there is no ramp left to clip, just flat ground the whole
	# way across. Where this landing's forward portion (x > 2) overlaps
	# flight 3's own climbing box, flight 3's surface is usually rising
	# *above* the landing's flush top (TIER2_TOP), so flight 3 remains the
	# walkable surface there with the landing as harmless solid fill
	# underneath -- except for the residual "low bridge" snag noted above,
	# where flight 3's own lateral swing dips back low enough to catch a
	# capsule's upper body rather than just its feet.
	Prims.box(root, Vector3(4.0, 0.3, 3.0), stone, Vector3(4, TIER2_TOP - 0.15, -7.2), Vector3.ZERO, false, true)
	# Landing 3 now starts flush at the flight's new endpoint (z=-4.6) and
	# runs forward to meet the rock mass's edge (z=-4.5) and beyond,
	# covering the short plateau apron in front of the gatehouse. Like the
	# flight 2/3 switchback above, a walk-test still finds a sub-decimetre
	# graze right at this seam (flight 3's own cross-section, being wide
	# and diagonal, spans a bit of the landing's axis-aligned footprint):
	# every discrete sample on both the flight and the landing has solid,
	# clear footing, so this is the same bounded corner-clip case, not a
	# gap or a wall.
	Prims.box(root, Vector3(4.2, 0.3, 2.1), stone, Vector3(0, PLATEAU_Y - 0.15, -3.55), Vector3.ZERO, false, true)

	# Low parapet rails flanking each flight, so the climb reads as a
	# built stair path up the rock rather than a bare ramp.
	#
	# A physics-query walk-test caught two real bugs here.
	#
	# First, this used to offset both rail endpoints by a flat
	# Vector3(sx, 0.4, 0) -- a shift along world X only. That's a true
	# sideways (perpendicular) offset for flight 1, which travels in a
	# straight line along Z (dx=0), but flight 2 and 3 climb diagonally
	# (flight 2 now dx=8, dz=1.4 after the slope fix above), so a pure-X
	# shift barely points sideways at all for them -- the rail cut back
	# across the walkable ramp surface instead of standing beside it.
	# Each side offset is now rotated to be perpendicular to that
	# flight's own horizontal direction (matching how the main ramp
	# box's own `width` axis survives its yaw/pitch rotation -- pitch
	# turns around the box's local X axis, so X itself, and so this same
	# perpendicular, is unaffected by it), so it stays genuinely
	# alongside the ramp regardless of which way the flight runs.
	#
	# Second, even with that fix, flight 2's horizontal direction is so
	# X-dominant that its perpendicular points mostly along Z -- the same
	# axis stacking the switchbacks -- so a 1.9m sideways offset swings
	# the rail's own endpoint back past flight 1's landing instead of
	# staying beside flight 2. Rather than chase an ever-more-special-
	# cased offset for this one diagonal flight, these rails are built
	# with no collision (`solid = false`): they're a painted-on parapet
	# read, never meant to be a walkable or load-bearing surface, so nothing
	# is lost by not colliding with them, and it removes any chance of a
	# decorative rail blocking the one path the player must be able to
	# walk.
	# Flight 2's rail segment now ends at its shortened climb endpoint
	# (2, TIER2_TOP, -7.56); flight 3's rail is unchanged.
	for seg in [[Vector3(-4, 0.0, -15.5), Vector3(-4, TIER1_TOP, -10.0)],
			[Vector3(-4, TIER1_TOP, -8.4), Vector3(2, TIER2_TOP, -7.56)],
			[Vector3(4, TIER2_TOP, -7.0), Vector3(0, PLATEAU_Y, -4.6)]]:
		var s0: Vector3 = seg[0]
		var s1: Vector3 = seg[1]
		var horiz := Vector2(s1.x - s0.x, s1.z - s0.z)
		var perp := Vector2(-horiz.y, horiz.x).normalized()
		for sx in [-1.9, 1.9]:
			var off := Vector3(perp.x * sx, 0.4, perp.y * sx)
			var a: Vector3 = s0 + off
			var b: Vector3 = s1 + off
			_ramp_segment(root, a, b, 0.22, rail, 0.35, false)


# ---------------------------------------------------------------------
# Crenellated curtain wall around the plateau (x=-8..8, z=-4.5..4.5
# local). The gate interrupts the south run; the keep and corner towers
# add height elsewhere.
# ---------------------------------------------------------------------
static func _wall_run(root: Node3D, a: Vector2, b: Vector2, mat: Material, h: float = 3.6) -> void:
	var d := b - a
	var mid := (a + b) * 0.5
	var yaw := -rad_to_deg(d.angle())
	Prims.box(root, Vector3(d.length(), h, 1.1), mat, Vector3(mid.x, PLATEAU_Y + h * 0.5, mid.y), Vector3(0, yaw, 0), false, true)
	var count := maxi(1, int(d.length() / 1.6))
	for i in range(count):
		var p := a.lerp(b, (i + 0.5) / count)
		Prims.box(root, Vector3(0.75, 0.6, 1.1), mat, Vector3(p.x, PLATEAU_Y + h + 0.3, p.y), Vector3(0, yaw, 0))


static func _curtain_wall(root: Node3D) -> void:
	var stone := Surf.p("rubble", Color(0.9, 0.86, 0.8))
	_wall_run(root, Vector2(-8, -4.5), Vector2(-2.2, -4.5), stone)
	_wall_run(root, Vector2(2.2, -4.5), Vector2(8, -4.5), stone)
	_wall_run(root, Vector2(8, -4.5), Vector2(8, 4.5), stone)
	_wall_run(root, Vector2(8, 4.5), Vector2(-8, 4.5), stone)
	_wall_run(root, Vector2(-8, 4.5), Vector2(-8, -4.5), stone)


# ---------------------------------------------------------------------
# The gatehouse: two flanking towers astride the south wall opening,
# a stone lintel, and a decorative portcullis -- raised iron bars the
# player can walk straight under (no collision on the grille itself),
# since this is the only way up and must stay open.
# ---------------------------------------------------------------------
static func _gatehouse(root: Node3D) -> void:
	var stone := Surf.p("rubble", Color(0.88, 0.84, 0.78))
	var pale := Surf.p("ashlar_pale")
	var iron := Surf.iron()
	for sx in [-1.0, 1.0]:
		var tx: float = sx * 4.6
		Prims.cyl(root, 1.5, 1.7, 9.0, stone, Vector3(tx, PLATEAU_Y + 4.5, -4.5), Vector3.ZERO, 12, false, true)
		# A corbelled step under the cap -- a muqarnas-style widening ring
		# instead of the cap sitting directly on the shaft -- so the
		# shaft-to-cap joint reads as a deliberate built detail rather
		# than two cylinders glued together.
		Prims.cyl(root, 1.75, 1.75, 0.3, pale, Vector3(tx, PLATEAU_Y + 8.95, -4.5), Vector3.ZERO, 12)
		Prims.cyl(root, 1.9, 1.9, 0.5, stone, Vector3(tx, PLATEAU_Y + 9.25, -4.5), Vector3.ZERO, 12)
		for a in range(6):
			var ang := TAU * float(a) / 6.0
			Prims.box(root, Vector3(0.55, 0.55, 0.9), stone, Vector3(tx + cos(ang) * 1.5, PLATEAU_Y + 9.8, -4.5 + sin(ang) * 1.5))
	# Lintel/arch over the opening, well above head height.
	Prims.box(root, Vector3(5.6, 1.0, 1.3), stone, Vector3(0, PLATEAU_Y + 4.1, -4.5), Vector3.ZERO, false, true)
	# A stepped muqarnas-style corbel cornice over the lintel, facing out
	# toward the approach ramp (south, local -z), echoing the mosque's own
	# cornice so the citadel's grandest entrance doesn't read as a plain
	# stone slab.
	Buildings.muqarnas_cornice(root, Vector3(0, PLATEAU_Y + 4.65, -4.5), 5.6, pale, 3, 180.0)
	# Portcullis: vertical iron bars hanging from the underside of the
	# arch, raised to just above the doorway so the passage stays open.
	for i in range(8):
		var bx := -1.8 + i * 0.52
		Prims.box(root, Vector3(0.08, 1.0, 0.08), iron, Vector3(bx, PLATEAU_Y + 3.4, -4.5))
	Prims.box(root, Vector3(4.2, 0.12, 0.12), iron, Vector3(0, PLATEAU_Y + 2.9, -4.5))


# ---------------------------------------------------------------------
# Two corner towers behind the gatehouse, flanking the keep.
# ---------------------------------------------------------------------
static func _corner_towers(root: Node3D) -> void:
	var stone := Surf.p("rubble_warm", Color(0.9, 0.86, 0.78))
	var pale := Surf.p("ashlar_pale")
	for sx in [-1.0, 1.0]:
		var p := Vector3(sx * 7.3, 0, 3.9)
		Prims.cyl(root, 1.7, 2.0, 10.0, stone, p + Vector3(0, PLATEAU_Y + 5.0, 0), Vector3.ZERO, 12, false, true)
		# Same corbelled step as the gatehouse towers, under the cap.
		Prims.cyl(root, 2.1, 2.1, 0.3, pale, p + Vector3(0, PLATEAU_Y + 9.95, 0), Vector3.ZERO, 12)
		Prims.cyl(root, 2.3, 2.3, 0.5, stone, p + Vector3(0, PLATEAU_Y + 10.25, 0), Vector3.ZERO, 12)
		for a in range(7):
			var ang := TAU * float(a) / 7.0
			Prims.box(root, Vector3(0.6, 0.6, 0.95), stone,
					p + Vector3(cos(ang) * 1.8, PLATEAU_Y + 10.8, sin(ang) * 1.8))


# ---------------------------------------------------------------------
# The keep: the tallest structure in the level, set toward the north
# edge of the plateau so its silhouette rises over the whole city.
# Plateau (7m) + keep (14m) = 21m above the city floor; from the souk
# (roughly 25m south at ground level) that is an elevation angle of
# about 40 degrees overhead -- it looms. From the far graveyard corner
# (~85m away) it still shows roughly 15 degrees above the rooftops,
# clearing every other building and minaret in the far-town dressing
# (tallest around 19m) comfortably.
# ---------------------------------------------------------------------
static func _keep(root: Node3D) -> void:
	var stone := Surf.p("ashlar_pale", Color(0.82, 0.78, 0.72))
	var keep_h := 14.0
	var pos := Vector3(0, 0, 2.2)
	Prims.box(root, Vector3(7.5, keep_h, 7.5), stone, pos + Vector3(0, PLATEAU_Y + keep_h * 0.5, 0), Vector3.ZERO, true, true)
	Prims.box(root, Vector3(8.3, 0.4, 8.3), stone, pos + Vector3(0, PLATEAU_Y + keep_h + 0.2, 0))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Prims.box(root, Vector3(0.7, 0.9, 0.7), stone,
					pos + Vector3(sx * 3.3, PLATEAU_Y + keep_h + 0.85, sz * 3.3))
	for i in range(3):
		var mx := -2.4 + i * 2.4
		Prims.box(root, Vector3(0.7, 0.8, 0.7), stone, pos + Vector3(mx, PLATEAU_Y + keep_h + 0.75, 3.75))
		Prims.box(root, Vector3(0.7, 0.8, 0.7), stone, pos + Vector3(mx, PLATEAU_Y + keep_h + 0.75, -3.75))
	# A single dark, empty window slit -- no light inside; the keep is
	# unoccupied.
	Prims.box(root, Vector3(0.45, 1.4, 0.3), Surf.color(Color(0.04, 0.03, 0.03), 0.9),
			pos + Vector3(0, PLATEAU_Y + keep_h * 0.6, 3.76))


# ---------------------------------------------------------------------
# Decorative-only guard figures: static silhouettes built from plain
# primitives, no script, not in the "npc" group -- set-dressing, like a
# statue, never a real character. Deliberately still and faceless.
# ---------------------------------------------------------------------
static func _guard_silhouette(root: Node3D, pos: Vector3, yaw: float) -> void:
	var cloak := Surf.color(Color(0.1, 0.1, 0.12), 0.95)
	var skin := Surf.color(Color(0.3, 0.24, 0.18), 0.9)
	var iron := Surf.iron()
	var h := Node3D.new()
	h.position = pos
	h.rotation_degrees = Vector3(0, yaw, 0)
	root.add_child(h)
	Prims.capsule(h, 0.26, 1.5, cloak, Vector3(0, 0.95, 0))
	Prims.sph(h, 0.16, skin, Vector3(0, 1.72, 0), Vector3(1.0, 1.1, 1.0))
	Prims.cyl(h, 0.03, 0.03, 1.9, iron, Vector3(0.3, 1.1, 0.1), Vector3(0, 0, 8))
	Prims.box(h, Vector3(0.22, 0.26, 0.04), iron, Vector3(0.3, 2.05, 0.1))
	Prims.box(h, Vector3(0.5, 0.04, 0.3), iron, Vector3(0, 0.02, 0))


static func _guard_statues(root: Node3D) -> void:
	_guard_silhouette(root, Vector3(-2.6, PLATEAU_Y, -3.6), 0.0)
	_guard_silhouette(root, Vector3(2.6, PLATEAU_Y, -3.6), 0.0)
	_guard_silhouette(root, Vector3(-7.3, PLATEAU_Y + 10.5, 3.9), 200.0)
	_guard_silhouette(root, Vector3(0, PLATEAU_Y + 14.4, 2.2 - 3.3), 180.0)


# ---------------------------------------------------------------------
# Tattered banners -- faded, torn cloth instead of proud heraldry, to
# read as a citadel abandoned by its master rather than defended.
# ---------------------------------------------------------------------
static func _banner(root: Node3D, pos: Vector3, yaw: float, h: float = 2.2) -> void:
	var cloth := Surf.color(Color(0.32, 0.08, 0.08), 0.95)
	var pole := Surf.p("oak")
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0, yaw, 0)
	root.add_child(holder)
	Prims.cyl(holder, 0.04, 0.05, h + 0.4, pole, Vector3(0, (h + 0.4) * 0.5, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(pos.x * 37.0 + pos.z * 53.0)
	var strips := 3
	for i in range(strips):
		var sx := -0.3 + i * 0.3
		var sh := h * rng.randf_range(0.55, 1.0)
		Prims.box(holder, Vector3(0.26, sh, 0.02), cloth, Vector3(sx, h - sh * 0.5, 0.12), Vector3(0, 0, rng.randf_range(-6.0, 6.0)))


static func _banners(root: Node3D) -> void:
	_banner(root, Vector3(-4.6, PLATEAU_Y + 4.3, -4.5), 0.0, 1.8)
	_banner(root, Vector3(4.6, PLATEAU_Y + 4.3, -4.5), 0.0, 1.8)
	_banner(root, Vector3(0, PLATEAU_Y + 14.8, 2.2 + 3.75), 0.0, 2.4)


static func _torches(root: Node3D) -> void:
	var pts := [
		Vector3(-4.6, PLATEAU_Y + 3.2, -4.7), Vector3(4.6, PLATEAU_Y + 3.2, -4.7),
		Vector3(-7.3, PLATEAU_Y + 10.9, 3.9), Vector3(7.3, PLATEAU_Y + 10.9, 3.9),
		Vector3(-8.0, PLATEAU_Y + 3.9, 0.0), Vector3(8.0, PLATEAU_Y + 3.9, 0.0),
		Vector3(-4, TIER1_TOP + 0.5, -9.2), Vector3(2, TIER2_TOP + 0.5, -6.2),
	]
	for p in pts:
		Prims.flame(root, p, 0.6, 5.0, 0.055, "night_lights")


## Thin drifting ash/dust over the bailey -- the "juice" of a dead,
## windswept fortress rather than a lively one.
static func _ash_drift(root: Node3D) -> void:
	var p := GPUParticles3D.new()
	p.position = Vector3(0, PLATEAU_Y + 2.0, -0.5)
	p.amount = 22
	p.lifetime = 7.0
	p.randomness = 0.8
	p.local_coords = true
	p.draw_order = GPUParticles3D.DRAW_ORDER_LIFETIME

	var draw := QuadMesh.new()
	draw.size = Vector2(0.05, 0.05)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.52, 0.48, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.disable_receive_shadows = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	draw.material = mat
	p.draw_pass_1 = draw

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(7.0, 2.0, 4.0)
	pm.direction = Vector3(1, -0.1, 0.2)
	pm.spread = 25.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 0.9
	pm.gravity = Vector3(0, -0.04, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 1.8
	pm.turbulence_noise_speed = Vector3(0.1, 0.05, 0.1)
	pm.scale_min = 0.6
	pm.scale_max = 1.6
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.85, 1.0])
	ramp.colors = PackedColorArray([
		Color(0.55, 0.52, 0.48, 0.0), Color(0.55, 0.52, 0.48, 0.45),
		Color(0.5, 0.47, 0.44, 0.4), Color(0.5, 0.47, 0.44, 0.0),
	])
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	pm.color_ramp = ramp_tex
	p.process_material = pm
	root.add_child(p)


## A pile of bleached bones/skulls and a couple of shroud-wrapped bodies
## left unburied at the outcrop's foot -- the citadel's own garrison
## abandoned to the plague, same as the rest of the city. Set well off
## the ramp's walking line.
static func _grim_details(root: Node3D) -> void:
	var bone := Surf.color(Color(0.82, 0.78, 0.68), 0.7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1351
	var pile_pos := Vector3(-8.5, 0, -16.0)
	for i in range(5):
		var p := pile_pos + Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.5, 0.5))
		Prims.sph(root, 0.14, bone, p + Vector3(0, 0.14, 0), Vector3(1.0, 0.95, 1.1))
	for i in range(6):
		var a := pile_pos + Vector3(rng.randf_range(-0.7, 0.7), 0.06, rng.randf_range(-0.6, 0.6))
		Prims.box(root, Vector3(0.45, 0.06, 0.08), bone, a, Vector3(0, rng.randf_range(0, 360), 0))

	var shroud := Surf.color(Color(0.62, 0.58, 0.5), 0.9)
	for sp in [Vector3(-9.5, 0, -17.6), Vector3(7.5, 0, -16.5)]:
		var yaw := rng.randf_range(0, 360)
		var h := Node3D.new()
		h.position = sp
		h.rotation_degrees = Vector3(0, yaw, 0)
		root.add_child(h)
		Prims.capsule(h, 0.3, 1.7, shroud, Vector3(0, 0.3, 0), Vector3(0, 0, 90))
