extends Node3D
## Procedural world for Cairo, in the winter of 1347-1348 -- the real
## historical peak of the Black Death there (it reached Alexandria in
## autumn 1347 and hit Cairo worst between October 1348 and January
## 1349; al-Maqrizi records roughly a third of the city dying, and the
## sultan An-Nasir Hasan fled to his residence at Siryaqus for months).
## Flat-roofed mudbrick courtyard houses, a modest mosque, a souk of
## awninged stalls, a caravanserai corner, the city gate, and a small
## graveyard outside the walls. Built entirely from scratch for this
## level -- distinct from both the original timber village and
## Messina's grey ashlar harbor: warm ochre/sand tones, flat rooflines,
## mashrabiya lattices, and palms instead of oak/cypress.

const Surf := preload("res://scripts/world/surf.gd")
const Furnish := preload("res://scripts/world/furnish.gd")
const Buildings := preload("res://scripts/world/cairo_buildings.gd")
const Boundary := preload("res://scripts/world/boundary.gd")
const Souk := preload("res://scripts/world/cairo_souk.gd")


func _ready() -> void:
	_ground()
	_souk()
	_mosque_area()
	_residential()
	_caravanserai_and_gate()
	_lanes()
	_graveyard()
	_lamps()
	_palms()
	Boundary.cairo(self)


func _ground() -> void:
	# Packed sand/dust-coloured stone paving for the whole town, not a
	# grass lawn and not the harbor's cool grey flagstone.
	var ground := get_node_or_null("../Ground")
	if ground:
		ground.material = Surf.p("flagstone_warm")
	var well := get_node_or_null("../Well")
	if well:
		well.material = Surf.p("ashlar_pale")


func _souk() -> void:
	Souk.water_station(self, Vector3(2.0, 0, -2.5))
	Souk.spice_sacks(self, Vector3(-3.6, 0, -0.6))
	Souk.cloth_stall(self, Vector3(-10, 0, -1), 0.0)
	Souk.scribe_kiosk(self, Vector3(10, 0, -1), 0.0)
	Buildings.bakery(self, Vector3(-14, 0, -5), 0.0)
	Souk.well_curb(self, Vector3(0, 0, -2))
	Souk.fruit_stall(self, Vector3(-7, 0, 2), 0.0)
	Souk.fruit_stall(self, Vector3(6, 0, 2), 180.0)
	# The crier's post gives the sultan's decree an actual wall to be
	# mounted on (see the SultanDecree clue in the level, repositioned to
	# sit flush against this building's south face).
	Buildings.crier_post(self, Vector3(6, 0, -9), 0.0)
	Furnish.crate(self, Vector3(9, 0, -5))
	Furnish.cart(self, Vector3(-4, 0, 4), 15.0, true)


func _mosque_area() -> void:
	Buildings.mosque(self, Vector3(0, 0, -45), 0.0)


func _residential() -> void:
	# Pulled closer together than the original spread-out layout -- each
	# move checked by hand against its neighbors' footprints (half-size
	# plus a clearance margin) so nothing overlaps or blocks a doorway.
	# Umm Kulthum's home has a fast-forward rest spot in its courtyard --
	# see the "rest_cairo_divan" entry and the Inspectable node over the
	# Furnish.bed() placed by courtyard_house() below.
	Buildings.courtyard_house(self, Vector3(28, 0, -15), 0.0, Vector3(8, 3.6, 8))
	Buildings.clinic(self, Vector3(37, 0, -10), 0.0)
	Buildings.loom_house(self, Vector3(45, 0, -2), 0.0)
	Buildings.abandoned_house(self, Vector3(36, 0, 7), 0.0)
	# Two more buildings filling the open ground between the clinic and
	# the old grand house, closing up what used to be a wide empty gap.
	Buildings.workshop(self, Vector3(29, 0, -3), 0.0)
	Buildings.courtyard_house(self, Vector3(37, 0, -1.5), 180.0, Vector3(6, 3.4, 6))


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

	# Souk-to-residential gap (scribe kiosk at x=10 to Umm Kulthum's house
	# at x=28).
	Buildings.granary(self, Vector3(18, 0, -4), 0.0)
	Buildings.house(self, Vector3(20, 0, -11.5), 0.0, Vector3(5, 3.4, 5), 1)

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


func _palms() -> void:
	# Hand-placed so each sits clear of every building footprint --
	# worked out against the building coordinates above rather than
	# scattered at random, since there's no way to see a stray
	# overlapping trunk without a GPU.
	var spots := [
		Vector3(-25, 0, -25), Vector3(20, 0, -25), Vector3(15, 0, -20),
		Vector3(60, 0, -5), Vector3(60, 0, 15), Vector3(15, 0, 20),
		Vector3(-20, 0, 20), Vector3(-45, 0, -15), Vector3(-30, 0, -5),
		Vector3(8, 0, -50),
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1347
	for p in spots:
		Buildings.palm(self, p, rng.randf_range(3.8, 5.4))
