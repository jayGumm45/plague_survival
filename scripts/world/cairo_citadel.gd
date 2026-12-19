extends RefCounted
## The Ark: Almaliq's fortress citadel, the dramatic centerpiece for the
## last, hardest level. A Central Asian "Ark" fortress raised on a
## sculpted rammed-earth/mud-brick outcrop in the city's empty north
## quarter (roughly x=-6..26, z=8.5..25.5, comfortably inside the city
## wall and clear of every existing neighbourhood), reached by a switchback
## ramp climbing the outcrop's south face. Styled after Khorezmian forts
## (Bukhara's Ark, Khiva's Kunya-Ark): massive battered, sloped mud-brick
## ramparts with rounded buttress towers rather than Mamluk square towers,
## crenellated only on the curtain wall itself. The khan has fled the
## plague, so this reads as abandoned by its master -- a skeleton watch of
## still, silent guard statues (never real NPCs -- see the hard rule
## below), dead torches turned low, tattered unheraldic banners, and bones
## left at its foot. Built entirely from Prims/Surf primitives, matching
## every other structure in this level -- no new asset dependencies.
##
## HARD RULE: every humanoid figure placed here is pure set-dressing built
## from Prims primitives with no script and no membership in the "npc"
## group. Adding a real npc.gd-based character here would get pulled into
## the suspect/journal system with no dialogue and corrupt the mystery UI.
##
## The approach ramp's geometry (tier heights, flight endpoints, landing
## heights, widths) is UNCHANGED from the prior pass, which fixed two
## confirmed physics bugs here (an unwalkably steep third flight, and a
## vertical lip at the top of every landing) and then fixed a further
## "low bridge" snag between flight 2/3 and their shared landing, all
## confirmed by an actual capsule physics walk-test, not just geometry
## review. Only materials/silhouette were restyled for this pass -- see
## `_outcrop`, `_curtain_wall`, `_gatehouse`, `_corner_towers` and `_keep`
## below for what changed and why it's still safe.

const Surf := preload("res://scripts/world/surf.gd")
const Prims := preload("res://scripts/world/prims.gd")
const Buildings := preload("res://scripts/world/cairo_buildings.gd")
const Furnish := preload("res://scripts/world/furnish.gd")

## World position of the citadel's own local origin (ground level at the
## foot of the outcrop). Centered in the city's unused north strip.
const ORIGIN := Vector3(10, 0, 17)

## Height (local y, i.e. metres above the city floor) of the walkable
## plateau on top of the outcrop, and of each tier below it.
const TIER1_TOP := 2.0
const TIER2_TOP := 4.5
const PLATEAU_Y := 7.0

## Wall thickness used only by the keep's new hollow interior (see `_keep`
## and `_keep_interior` below) -- unrelated to, and not shared with, the
## approach ramp/outcrop geometry above, which stays untouched.
const KEEP_WALL_T := 0.6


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
# The raised ground: three stacked, progressively smaller stone/rammed-
# earth tiers (a battered/scarped profile, not a flat box with a building
# glued on), dressed with jutting boulders so the edges read as rock, not
# masonry. Geometry (tier sizes/heights/boulder placement, including the
# ramp-corridor exclusion) is unchanged from the prior pass -- only the
# two rock materials were retinted warmer/sandier for the Khorezmian
# rammed-earth look.
# ---------------------------------------------------------------------
static func _outcrop(root: Node3D) -> void:
	var rock := Surf.p("mudbrick_almaliq_dark", Color(1.05, 1.0, 0.95))
	var rock_warm := Surf.p("mudbrick_almaliq", Color(1.0, 0.95, 0.85))

	Prims.box(root, Vector3(32, TIER1_TOP, 17), rock, Vector3(0, TIER1_TOP * 0.5, 0), Vector3.ZERO, true, true)
	Prims.box(root, Vector3(24, TIER2_TOP - TIER1_TOP, 13), rock_warm,
			Vector3(0, TIER1_TOP + (TIER2_TOP - TIER1_TOP) * 0.5, 0), Vector3.ZERO, true, true)
	Prims.box(root, Vector3(16, PLATEAU_Y - TIER2_TOP, 9), rock,
			Vector3(0, TIER2_TOP + (PLATEAU_Y - TIER2_TOP) * 0.5, 0), Vector3.ZERO, true, true)

	# Jutting boulders along the tier edges -- irregular, not a clean box.
	# `side == 1` is the south-facing edge (-z) of each tier -- exactly the
	# face the approach ramp climbs; boulders there are skipped within the
	# ramp's own x-corridor so the climb stays clear (unchanged from the
	# prior pass's walk-test fix).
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
# `b` (local coords) -- geometry and orientation math UNCHANGED from the
# prior, physics-walk-test-verified pass. See the approach-ramp comment
# below for what was proven about it and why it must not be touched.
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
	# (no collision).
	var treads := int(slope_len / 0.85)
	for i in range(1, treads):
		var t := float(i) / float(treads)
		var tp := a.lerp(b, t)
		tp.y += 0.02
		Prims.box(parent, Vector3(width - 0.1, 0.03, 0.08), Surf.iron(), tp, Vector3(0, yaw, 0))


## The switchback approach: three flights and two landings climbing the
## outcrop's south face, from the open apron at the foot up to the
## gatehouse threshold.
##
## EVERY coordinate, width and thickness below is unchanged from the prior
## pass. That pass fixed two confirmed bugs (an unwalkably steep third
## flight at ~47.6 degrees, steeper than CharacterBody3D's default 45-
## degree floor_max_angle; and a 0.3m vertical lip at the top of every
## landing from the landing slabs sitting proud of the tier height instead
## of flush with it) and then an independent capsule (radius 0.4) physics
## walk-test found and fixed a further "low bridge" snag where flight 3's
## own box swings back low enough over landing 2 to catch a capsule's
## upper body. This pass only restyles materials (mud-brick/rammed-earth
## tones instead of grey ashlar) and keeps every position/size identical,
## so none of that proven walkability is at risk. Comments on the original
## fixes are preserved below for anyone touching this again.
##
## 1. The third flight ran from (2, TIER2_TOP, -5.4) to (0, PLATEAU_Y,
##    -4.3): horizontal run sqrt(2^2 + 1.1^2) = 2.28m over a 2.5m rise,
##    i.e. atan(2.5/2.28) = ~47.6 degrees -- steeper than
##    CharacterBody3D's default 45-degree floor_max_angle. Moving the
##    shared landing between flights 2 and 3 from x=2 to x=4 stretches
##    flight 3 to sqrt(4^2 + 2.7^2) = 4.83m of run, dropping it to ~27.4
##    degrees (flight 2 also gets gentler, ~17 degrees), with every tier
##    height unchanged.
## 2. Each landing's top face is built flush with the tier height it sits
##    on (pos.y = tier - 0.15), so it meets both the flight below and the
##    flight above at the same walkable height with no step.
## 3. Flight 2 now finishes climbing to TIER2_TOP early, at (2, TIER2_TOP,
##    -7.56), with a wide flush landing carrying the player the rest of
##    the way to flight 3's start (x=4), so flight 2 itself is never
##    still-climbing near flight 3's box; and flight 3 is narrowed from
##    2.4m to 1.6m, shrinking how far its own box swings sideways. A
##    residual sub-decimetre graze remains at two seams (flight 2/3's
##    shared landing, and flight 3/landing 3's own seam) -- every discrete
##    sample on both surfaces has solid, clear footing there, so these are
##    bounded corner-clips, not gaps or walls.
static func _approach_ramp(root: Node3D) -> void:
	var stone := Surf.p("mudbrick_almaliq", Color(1.0, 0.95, 0.85))
	var rail := Surf.p("mudbrick_almaliq_dark")

	_ramp_segment(root, Vector3(-4, 0.0, -15.5), Vector3(-4, TIER1_TOP, -10.0), 3.4, stone)
	Prims.box(root, Vector3(4.2, 0.3, 1.8), stone, Vector3(-4, TIER1_TOP - 0.15, -9.2), Vector3.ZERO, false, true)

	_ramp_segment(root, Vector3(-4, TIER1_TOP, -8.4), Vector3(2, TIER2_TOP, -7.56), 2.4, stone)
	_ramp_segment(root, Vector3(4, TIER2_TOP, -7.0), Vector3(0, PLATEAU_Y, -4.6), 1.6, stone)

	Prims.box(root, Vector3(4.0, 0.3, 3.0), stone, Vector3(4, TIER2_TOP - 0.15, -7.2), Vector3.ZERO, false, true)
	Prims.box(root, Vector3(4.2, 0.3, 2.1), stone, Vector3(0, PLATEAU_Y - 0.15, -3.55), Vector3.ZERO, false, true)

	# Low parapet rails flanking each flight, so the climb reads as a built
	# stair path up the rammed-earth rock rather than a bare ramp. Built
	# with no collision (a painted-on parapet read only) -- see the prior
	# pass's notes on why a collidable rail here risked blocking the one
	# path the player must be able to walk.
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
# add height elsewhere. Restyled with a battered (wider-at-base) mud-
# brick profile -- two stacked wall slabs, the lower one wider -- instead
# of a single vertical slab, for the sloped-rampart look Khorezmian forts
# favor. Crenellations are kept (per the style brief, reserved for the
# citadel/wall only).
# ---------------------------------------------------------------------
static func _wall_run(root: Node3D, a: Vector2, b: Vector2, mat: Material, h: float = 3.6) -> void:
	var d := b - a
	var mid := (a + b) * 0.5
	var yaw := -rad_to_deg(d.angle())
	var base_h := h * 0.35
	var upper_h := h - base_h
	# Battered base: a wider lower course the wall narrows out of.
	Prims.box(root, Vector3(d.length(), base_h, 1.5), mat, Vector3(mid.x, PLATEAU_Y + base_h * 0.5, mid.y), Vector3(0, yaw, 0), false, true)
	Prims.box(root, Vector3(d.length(), upper_h, 1.1), mat, Vector3(mid.x, PLATEAU_Y + base_h + upper_h * 0.5, mid.y), Vector3(0, yaw, 0), false, true)
	var count := maxi(1, int(d.length() / 1.6))
	for i in range(count):
		var p := a.lerp(b, (i + 0.5) / count)
		Prims.box(root, Vector3(0.75, 0.6, 1.1), mat, Vector3(p.x, PLATEAU_Y + h + 0.3, p.y), Vector3(0, yaw, 0))


static func _curtain_wall(root: Node3D) -> void:
	var stone := Surf.p("mudbrick_almaliq", Color(1.02, 0.95, 0.82))
	_wall_run(root, Vector2(-8, -4.5), Vector2(-2.2, -4.5), stone)
	_wall_run(root, Vector2(2.2, -4.5), Vector2(8, -4.5), stone)
	_wall_run(root, Vector2(8, -4.5), Vector2(8, 4.5), stone)
	_wall_run(root, Vector2(8, 4.5), Vector2(-8, 4.5), stone)
	_wall_run(root, Vector2(-8, 4.5), Vector2(-8, -4.5), stone)


# ---------------------------------------------------------------------
# The gatehouse: two flanking round buttress towers astride the south
# wall opening, a stone lintel, and a decorative iron grille -- raised
# bars the player can walk straight under (no collision on the grille
# itself), since this is the only way up and must stay open. Towers are
# given a heavier batter (wider base, more pronounced taper) than the
# prior pass for the Khorezmian round-buttress-tower look, and their
# corbel cap is restyled with a kungura merlon cresting instead of a
# muqarnas cornice.
# ---------------------------------------------------------------------
static func _gatehouse(root: Node3D) -> void:
	var stone := Surf.p("mudbrick_almaliq", Color(1.0, 0.92, 0.78))
	var pale := Surf.p("plaster_cream")
	var iron := Surf.iron()
	for sx in [-1.0, 1.0]:
		var tx: float = sx * 4.6
		Prims.cyl(root, 1.35, 1.9, 9.0, stone, Vector3(tx, PLATEAU_Y + 4.5, -4.5), Vector3.ZERO, 12, false, true)
		Prims.cyl(root, 1.75, 1.75, 0.3, pale, Vector3(tx, PLATEAU_Y + 8.95, -4.5), Vector3.ZERO, 12)
		Prims.cyl(root, 1.9, 1.9, 0.5, stone, Vector3(tx, PLATEAU_Y + 9.25, -4.5), Vector3.ZERO, 12)
		for a in range(6):
			var ang := TAU * float(a) / 6.0
			Prims.box(root, Vector3(0.55, 0.55, 0.9), stone, Vector3(tx + cos(ang) * 1.5, PLATEAU_Y + 9.8, -4.5 + sin(ang) * 1.5))
	# Lintel/arch over the opening, well above head height.
	Prims.box(root, Vector3(5.6, 1.0, 1.3), stone, Vector3(0, PLATEAU_Y + 4.1, -4.5), Vector3.ZERO, false, true)
	# A kungura merlon cresting over the lintel, facing out toward the
	# approach ramp (south, local -z), so the citadel's grandest entrance
	# doesn't read as a plain earthen slab.
	Buildings.kungura_cresting(root, Vector3(0, PLATEAU_Y + 4.65, -4.5), 5.6, pale, 180.0, 0.6)
	# Iron grille: vertical bars hanging from the underside of the arch,
	# raised to just above the doorway so the passage stays open.
	for i in range(8):
		var bx := -1.8 + i * 0.52
		Prims.box(root, Vector3(0.08, 1.0, 0.08), iron, Vector3(bx, PLATEAU_Y + 3.4, -4.5))
	Prims.box(root, Vector3(4.2, 0.12, 0.12), iron, Vector3(0, PLATEAU_Y + 2.9, -4.5))


# ---------------------------------------------------------------------
# Two round corner towers behind the gatehouse, flanking the keep --
# rounded buttress towers (not Mamluk square towers), with the same
# heavier batter as the gatehouse towers.
# ---------------------------------------------------------------------
static func _corner_towers(root: Node3D) -> void:
	var stone := Surf.p("mudbrick_almaliq", Color(0.98, 0.9, 0.76))
	var pale := Surf.p("plaster_cream")
	for sx in [-1.0, 1.0]:
		var p := Vector3(sx * 7.3, 0, 3.9)
		Prims.cyl(root, 1.5, 2.3, 10.0, stone, p + Vector3(0, PLATEAU_Y + 5.0, 0), Vector3.ZERO, 12, false, true)
		Prims.cyl(root, 2.1, 2.1, 0.3, pale, p + Vector3(0, PLATEAU_Y + 9.95, 0), Vector3.ZERO, 12)
		Prims.cyl(root, 2.3, 2.3, 0.5, stone, p + Vector3(0, PLATEAU_Y + 10.25, 0), Vector3.ZERO, 12)
		for a in range(7):
			var ang := TAU * float(a) / 7.0
			Prims.box(root, Vector3(0.6, 0.6, 0.95), stone,
					p + Vector3(cos(ang) * 1.8, PLATEAU_Y + 10.8, sin(ang) * 1.8))


# ---------------------------------------------------------------------
# The keep: the tallest structure in the level, set toward the north edge
# of the plateau so its silhouette rises over the whole city. Restyled as
# a tapering mud-brick tower (wider base, narrower top, via two stacked
# boxes) with a turquoise-banded crown echoing the mosque's minaret, in
# place of the previous pale-ashlar Mamluk tower-house. Footprint and
# total height (14m) kept the same as the prior pass -- same silhouette
# budget against the city skyline (plateau 7m + keep 14m = 21m, looms over
# the souk; still clears the far graveyard corner's rooftops).
# ---------------------------------------------------------------------
static func _keep(root: Node3D) -> void:
	var stone := Surf.p("mudbrick_almaliq", Color(1.0, 0.92, 0.78))
	var turquoise := Buildings.turquoise_mat()
	var terracotta := Buildings.terracotta_mat()
	var keep_h := 14.0
	var pos := Vector3(0, 0, 2.2)
	var base_h := keep_h * 0.8
	var crown_h := keep_h - base_h
	# The base mass is now a real CSGBox3D (rather than a plain solid
	# BoxMesh) so a genuine walk-through doorway and window openings can be
	# subtracted out of it -- same technique as cairo_buildings.gd's
	# shell(), just built independently here since this file owns no
	# dependency on that helper's fixed single-door layout. Footprint,
	# height and material are unchanged from the prior pass.
	_keep_base_shell(root, pos, base_h, stone, turquoise)
	Prims.box(root, Vector3(7.0, crown_h, 7.0), stone, pos + Vector3(0, PLATEAU_Y + base_h + crown_h * 0.5, 0), Vector3.ZERO, true, true)
	Prims.box(root, Vector3(7.7, 0.4, 7.7), stone, pos + Vector3(0, PLATEAU_Y + keep_h + 0.2, 0))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Prims.box(root, Vector3(0.7, 0.9, 0.7), stone,
					pos + Vector3(sx * 3.1, PLATEAU_Y + keep_h + 0.85, sz * 3.1))
	# A turquoise/terracotta band wrapping the crown just under the roof
	# line, echoing the minaret's banding so the keep reads as the same
	# building language rather than a bare earthen block. Set proud of the
	# crown box's own half-depth (3.5), not the base box's (4.0).
	Buildings.tile_band(root, 7.0, PLATEAU_Y + base_h + crown_h - 0.3, 3.53, turquoise, terracotta, 0.55)
	for i in range(3):
		var mx := -2.3 + i * 2.3
		Prims.box(root, Vector3(0.7, 0.8, 0.7), stone, pos + Vector3(mx, PLATEAU_Y + keep_h + 0.75, 3.6))
		Prims.box(root, Vector3(0.7, 0.8, 0.7), stone, pos + Vector3(mx, PLATEAU_Y + keep_h + 0.75, -3.6))
	# A single dark, empty window slit -- no light inside; the keep is
	# unoccupied. Sits on the base box (half-depth 4.0), since 0.6*keep_h
	# falls within base_h, not the narrower crown above it.
	Prims.box(root, Vector3(0.45, 1.4, 0.3), Surf.color(Color(0.04, 0.03, 0.03), 0.9),
			pos + Vector3(0, PLATEAU_Y + keep_h * 0.6, 4.01))
	_keep_interior(root, pos, base_h, stone, turquoise, terracotta)


# ---------------------------------------------------------------------
# The keep's hollow base mass: a CSGBox3D wall (same footprint/height/
# material the old solid BoxMesh had) with a real walk-through doorway cut
# through its south (-z) face -- reachable directly off the approach
# ramp's own landing, which ends at local (0, PLATEAU_Y, -4.6) just south
# of the gatehouse (unchanged, see `_approach_ramp`) -- plus two tall
# window openings cut through the east/west faces. All three cuts are
# ordinary CSG subtractions, exactly the technique cairo_buildings.gd's
# shell() uses for its own doorways, so the resulting collision mesh has a
# genuine opening rather than a stray blocking collider.
# ---------------------------------------------------------------------
static func _keep_base_shell(root: Node3D, pos: Vector3, base_h: float, stone: Material, turquoise: Material) -> void:
	var half := 4.0  # half of the unchanged 8.0 footprint
	var wall := CSGBox3D.new()
	wall.name = "KeepBase"
	wall.size = Vector3(8.0, base_h, 8.0)
	wall.position = pos + Vector3(0, PLATEAU_Y + base_h * 0.5, 0)
	wall.use_collision = true
	wall.material = stone
	root.add_child(wall)

	# Hollow interior cavity -- leaves KEEP_WALL_T of solid wall all round
	# and KEEP_WALL_T of solid roof above, same margin formula
	# cairo_buildings.gd's shell() uses (bottom overshoots the box's own
	# bottom face by 0.1 so the floor cut is clean, with no sliver).
	var hollow := CSGBox3D.new()
	hollow.name = "Hollow"
	hollow.operation = CSGShape3D.OPERATION_SUBTRACTION
	var hollow_h := base_h - KEEP_WALL_T + 0.1
	hollow.size = Vector3(8.0 - KEEP_WALL_T * 2.0, hollow_h, 8.0 - KEEP_WALL_T * 2.0)
	hollow.position = Vector3(0, (-0.1 + base_h - KEEP_WALL_T) * 0.5 - base_h * 0.5, 0)
	wall.add_child(hollow)

	# The south doorway: centred on x=0, dead in line with the ramp's own
	# approach axis (every ramp flight and both landings sit on x=0..4,
	# finishing the final landing at x=0), through the gatehouse (also
	# x=0) and straight on into the bailey up to this door -- so the
	# player's natural walking line off the ramp lands exactly here with
	# no sidestep needed.
	var door_w := 1.8
	var door_h := 2.6
	var dh := door_h + 0.15
	var door := CSGBox3D.new()
	door.name = "Door"
	door.operation = CSGShape3D.OPERATION_SUBTRACTION
	door.size = Vector3(door_w, dh, KEEP_WALL_T + 0.8)
	door.position = Vector3(0, dh * 0.5 - base_h * 0.5, -half)
	wall.add_child(door)

	# Two tall window openings on the east/west faces, well clear of the
	# door and deep enough in the hall to light the hearth end without
	# touching the dais at the north wall.
	var win_w := 1.0
	var win_h := 2.8
	var win_sill := 1.0  # metres above the interior floor
	var win_local_y := -base_h * 0.5 + win_sill + win_h * 0.5
	for sx in [-1.0, 1.0]:
		var win := CSGBox3D.new()
		win.name = "Window"
		win.operation = CSGShape3D.OPERATION_SUBTRACTION
		win.size = Vector3(KEEP_WALL_T + 0.8, win_h + 0.1, win_w)
		win.position = Vector3(sx * half, win_local_y, 0)
		wall.add_child(win)

	# Exterior dressing for the new openings -- a pointed-arch iwan trim
	# (the same decorative function the gatehouse/minaret already use),
	# set proud of the actual cutout rather than coincident with its
	# edges, so there's no flush-zero jamb to z-fight.
	var door_arch_w := door_w + 0.3
	Buildings.iwan_portal(root, pos + Vector3(0, PLATEAU_Y + dh, -half), door_arch_w, stone, 0.65, 0.14, turquoise)
	var win_arch_w := win_w + 0.3
	for sx in [-1.0, 1.0]:
		var holder := Node3D.new()
		holder.position = pos + Vector3(sx * half, 0, 0)
		holder.rotation_degrees = Vector3(0, 90.0, 0)
		root.add_child(holder)
		Buildings.iwan_portal(holder, Vector3(0, PLATEAU_Y + win_sill + win_h, 0), win_arch_w, stone, 0.5, 0.14, turquoise)


# ---------------------------------------------------------------------
# The keep's interior: the single most opulent room in the level -- a
# double-height great hall standing empty where the Khan once held court,
# now just a grand, abandoned shell. Reached straight through the new
# south door (see `_keep_base_shell`); the dais and throne sit at the
# north end, the far wall from the entrance. All positions below are
# expressed relative to `pos` (the keep's footprint centre) and
# PLATEAU_Y (the bailey floor height the door sits flush with), matching
# this file's existing idiom elsewhere.
# ---------------------------------------------------------------------
static func _keep_interior(root: Node3D, pos: Vector3, base_h: float, stone: Material,
		turquoise: Material, terracotta: Material) -> void:
	var half_in := 4.0 - KEEP_WALL_T          # 3.4 -- inner hollow half-extent
	var ceiling_y := PLATEAU_Y + base_h - KEEP_WALL_T

	# Floor: a flagstone fill over the whole hall (the actual walkable
	# surface underneath is the solid plateau tier from `_outcrop`, same
	# as every other building in this level standing on the bailey floor).
	Prims.floor_quad(root, Vector2(half_in * 2.0 - 0.15, half_in * 2.0 - 0.15),
			Surf.p("flagstone_warm"), pos + Vector3(0, PLATEAU_Y + 0.025, 0))

	# Turquoise/terracotta tile dado along the three walls away from the
	# entrance (the south/door wall is left bare so the band doesn't run
	# through the doorway cut).
	var dado_y := PLATEAU_Y + 0.9
	Buildings.tile_band(root, half_in * 2.0 - 0.2, dado_y, pos.z + half_in - 0.03, turquoise, terracotta, 0.6)
	for sx in [-1.0, 1.0]:
		var dholder := Node3D.new()
		dholder.position = pos + Vector3(sx * (half_in - 0.03), 0, 0)
		dholder.rotation_degrees = Vector3(0, 90.0, 0)
		root.add_child(dholder)
		Buildings.tile_band(dholder, half_in * 2.0 - 0.2, dado_y, 0.0, turquoise, terracotta, 0.6)

	# Coffered ceiling: a simple grid of dark cross-beams standing just
	# proud of the ceiling plane -- a legible, low-risk stand-in for a full
	# muqarnas vault.
	var beam_mat := Surf.p("oak")
	for gx in [-half_in * 0.5, 0.0, half_in * 0.5]:
		Prims.box(root, Vector3(0.22, 0.3, half_in * 2.0 - 0.3), beam_mat,
				pos + Vector3(gx, ceiling_y - 0.18, 0))
	for gz in [-half_in * 0.5, half_in * 0.5]:
		Prims.box(root, Vector3(half_in * 2.0 - 0.3, 0.3, 0.22), beam_mat,
				pos + Vector3(0, ceiling_y - 0.18, gz))

	# Three hanging lantern-chandeliers down the hall's centreline, warm
	# and lit, for the "grand but empty" read -- light without anyone left
	# to tend it.
	for gz in [-2.0, 0.0, 2.0]:
		_keep_chandelier(root, pos + Vector3(0, 0, gz), ceiling_y)

	# Rugs underfoot: one large central rug plus a smaller one at the foot
	# of the dais.
	Furnish.rug(root, pos + Vector3(0, PLATEAU_Y + 0.03, 0.4), 0.0, Vector2(5.2, 5.6), Color(0.42, 0.08, 0.1))
	Furnish.rug(root, pos + Vector3(0, PLATEAU_Y + 0.035, 2.5), 0.0, Vector2(2.8, 1.6), Color(0.1, 0.3, 0.34))

	# Freestanding tattered banner-standards along the east/west walls
	# (reusing the citadel's own banner silhouette), set well clear of the
	# walls and the walking line down the centre of the hall.
	for sx in [-1.0, 1.0]:
		_banner(root, pos + Vector3(sx * (half_in - 0.25), PLATEAU_Y, -1.0), 0.0, 2.4)
		_banner(root, pos + Vector3(sx * (half_in - 0.25), PLATEAU_Y, 1.6), 0.0, 2.4)

	# A guard's divan along the west side of the hall, between the banner
	# standards -- where the last of the watch slept before the khan fled.
	Furnish.divan(root, pos + Vector3(-2.2, PLATEAU_Y, 0.3), 0.0, Color(0.42, 0.08, 0.1), Vector2(0.9, 1.8))

	# A pair of torches flanking the inside of the doorway.
	Prims.flame(root, pos + Vector3(-1.1, PLATEAU_Y + 2.0, -half_in + 0.5), 0.6, 4.5, 0.05, "night_lights")
	Prims.flame(root, pos + Vector3(1.1, PLATEAU_Y + 2.0, -half_in + 0.5), 0.6, 4.5, 0.05, "night_lights")

	# The raised dais and the Khan's empty throne at the hall's far (north)
	# end -- the room's focal point, grand but conspicuously vacant. Kept
	# low (0.18m) so it reads as a step up rather than a ledge that could
	# snag a walking player.
	var dais_h := 0.18
	var dais_center := pos + Vector3(0, PLATEAU_Y + dais_h * 0.5 + 0.02, 2.7)
	Prims.box(root, Vector3(4.0, dais_h, 1.2), Surf.p("flagstone_warm"), dais_center, Vector3.ZERO, false, true)
	Buildings.tile_band(root, 4.0, PLATEAU_Y + 0.02 + dais_h * 0.5, 2.1, turquoise, terracotta, 0.5)
	_keep_throne(root, pos + Vector3(0, PLATEAU_Y + dais_h + 0.02, 2.55), stone, turquoise)


## A hanging ring chandelier: a chain from the ceiling to a turquoise-
## trimmed iron ring carrying several small flames and a warm light.
static func _keep_chandelier(root: Node3D, pos_xz: Vector3, ceiling_y: float) -> void:
	var fixture_y := ceiling_y - 2.6
	Prims.cyl(root, 0.015, 0.015, ceiling_y - fixture_y, Surf.iron(), pos_xz + Vector3(0, (fixture_y + ceiling_y) * 0.5, 0))
	Prims.torus(root, 0.06, 0.4, Surf.iron(), pos_xz + Vector3(0, fixture_y, 0))
	for k in range(5):
		var a := TAU * float(k) / 5.0
		Prims.flame(root, pos_xz + Vector3(cos(a) * 0.4, fixture_y - 0.03, sin(a) * 0.4), 0.5, 4.0, 0.045, "night_lights")
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.76, 0.46)
	l.light_energy = 1.1
	l.omni_range = 6.0
	l.position = pos_xz + Vector3(0, fixture_y, 0)
	root.add_child(l)


## The Khan's throne: a raised, high-backed seat built up from plain
## primitives, grander in scale than `Furnish.chair` and left conspicuously
## empty on its dais.
static func _keep_throne(root: Node3D, pos: Vector3, stone: Material, turquoise: Material) -> void:
	var wood := Surf.p("oak")
	var gold := Surf.color(Color(0.72, 0.58, 0.24), 0.35, 0.65)
	var cushion := Surf.color(Color(0.5, 0.1, 0.12), 0.9)
	Prims.box(root, Vector3(1.1, 0.5, 1.0), wood, pos + Vector3(0, 0.25, 0), Vector3.ZERO, false, true)
	Prims.box(root, Vector3(1.0, 0.1, 0.9), cushion, pos + Vector3(0, 0.55, 0))
	Prims.box(root, Vector3(1.1, 1.8, 0.14), wood, pos + Vector3(0, 1.4, -0.45), Vector3.ZERO, false, true)
	Prims.box(root, Vector3(0.9, 1.6, 0.04), cushion, pos + Vector3(0, 1.35, -0.37))
	for sx in [-1.0, 1.0]:
		Prims.box(root, Vector3(0.12, 0.65, 0.9), wood, pos + Vector3(sx * 0.52, 0.55, 0), Vector3.ZERO, false, true)
		Prims.sph(root, 0.09, gold, pos + Vector3(sx * 0.52, 0.88, 0.4), Vector3(1.0, 1.0, 1.0))
		Prims.sph(root, 0.1, gold, pos + Vector3(sx * 0.52, 2.35, -0.45), Vector3(1.1, 1.3, 1.1))
	Buildings.tile_band(root, 1.1, 2.0, -0.45 + 0.08, turquoise, Buildings.terracotta_mat(), 0.37)


# ---------------------------------------------------------------------
# Decorative-only guard figures: static silhouettes built from plain
# primitives, no script, not in the "npc" group -- set-dressing, like a
# statue, never a real character. Deliberately still and faceless.
# Restyled with a pointed felt-cap silhouette (a cone) instead of a bare
# round head, and a deep indigo/rust cloak in place of plain black, for a
# Central Asian steppe-garrison read.
# ---------------------------------------------------------------------
static func _guard_silhouette(root: Node3D, pos: Vector3, yaw: float) -> void:
	var cloak := Surf.color(Color(0.14, 0.14, 0.28), 0.95)
	var skin := Surf.color(Color(0.3, 0.24, 0.18), 0.9)
	var cap := Surf.color(Color(0.32, 0.12, 0.1), 0.9)
	var iron := Surf.iron()
	var h := Node3D.new()
	h.position = pos
	h.rotation_degrees = Vector3(0, yaw, 0)
	root.add_child(h)
	Prims.capsule(h, 0.26, 1.5, cloak, Vector3(0, 0.95, 0))
	Prims.sph(h, 0.16, skin, Vector3(0, 1.72, 0), Vector3(1.0, 1.1, 1.0))
	Prims.cyl(h, 0.0, 0.17, 0.22, cap, Vector3(0, 1.93, 0), Vector3.ZERO, 10)
	Prims.cyl(h, 0.03, 0.03, 1.9, iron, Vector3(0.3, 1.1, 0.1), Vector3(0, 0, 8))
	Prims.box(h, Vector3(0.22, 0.26, 0.04), iron, Vector3(0.3, 2.05, 0.1))
	Prims.box(h, Vector3(0.5, 0.04, 0.3), iron, Vector3(0, 0.02, 0))


static func _guard_statues(root: Node3D) -> void:
	_guard_silhouette(root, Vector3(-2.6, PLATEAU_Y, -3.6), 0.0)
	_guard_silhouette(root, Vector3(2.6, PLATEAU_Y, -3.6), 0.0)
	_guard_silhouette(root, Vector3(-7.3, PLATEAU_Y + 10.5, 3.9), 200.0)
	_guard_silhouette(root, Vector3(0, PLATEAU_Y + 14.4, 2.2 - 3.3), 180.0)


# ---------------------------------------------------------------------
# Tattered banners -- faded, torn cloth instead of proud heraldry, to read
# as a citadel abandoned by its master rather than defended. Recolored
# from blood-red to a faded indigo/turquoise to match the Khorezmian
# palette rather than the previous Mamluk red.
# ---------------------------------------------------------------------
static func _banner(root: Node3D, pos: Vector3, yaw: float, h: float = 2.2) -> void:
	var cloth := Surf.color(Color(0.12, 0.26, 0.32), 0.95)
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


## Thin drifting dust/ash over the bailey -- the "juice" of a dead,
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
	mat.albedo_color = Color(0.68, 0.6, 0.46, 0.55)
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
		Color(0.68, 0.6, 0.46, 0.0), Color(0.68, 0.6, 0.46, 0.45),
		Color(0.6, 0.53, 0.4, 0.4), Color(0.6, 0.53, 0.4, 0.0),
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
