extends RefCounted
## Per-night villager positions for this level. See night_schedule.gd for the format.
##
## Almaliq, 1345. World coordinates (building-local spots worked out from the
## builders' origin + yaw). Yaw 0 faces +z, 90 faces +x, 180 faces -z, -90 faces -x.
## Every spot below was checked clear of walls and furniture (tests/test_beds_nights.gd).

const DATA: Dictionary = {
	# Imam Rashid: kneeling at the mihrab, then carrying the waqf's alms to a
	# crossed door, then keeping vigil at the minaret's foot.
	"rashid": {
		1: {"pos": Vector3(0, 0, -48.1), "yaw": 180.0},       # inside the mosque, before the mihrab
		2: {"pos": Vector3(2.9, 0, -25.4), "yaw": 170.0},     # at a crossed house on the mosque lane
		3: {"pos": Vector3(6.5, 0, -36.9), "yaw": 180.0},     # at the minaret door, calling the vigil
	},
	# Hakim Butrus: late patients at his bench; summoned toward the Citadel
	# (the sealed summons); at a dying patient's house.
	"butrus": {
		1: {"pos": Vector3(33.8, 0, -6.3), "yaw": 180.0},     # at his bench, lantern lit
		2: {"pos": Vector3(10.0, 0, 0.5), "yaw": 0.0},        # at the foot of the Citadel approach
		3: {"pos": Vector3(15.8, 0, -8.9), "yaw": 165.0},     # at a patient's door
	},
	# Sergeant Qaraja: the gate, the alley patrol, then the guardpost.
	"qaraja": {
		1: {"pos": Vector3(-59.5, 0, 2.5), "yaw": -90.0},     # at the west gate
		2: {"pos": Vector3(-30.0, 0, -3.0), "yaw": 90.0},     # patrolling the caravan lane
		3: {"pos": Vector3(-47.0, 0, 1.4), "yaw": 0.0},       # inside the guardpost barracks
	},
	# Ibrahim: the decree-kiosk office, the mosque registry, the mosque wall.
	"ibrahim": {
		1: {"pos": Vector3(6.0, 0, -8.5), "yaw": 180.0},      # at his desk in the kiosk, lamp lit
		2: {"pos": Vector3(2.8, 0, -38.6), "yaw": -65.0},     # beside the mosque registry
		3: {"pos": Vector3(-3.0, 0, -38.5), "yaw": 180.0},    # copying names onto the mosque wall
	},
	# Yusuf the pilgrim: awake on the caravanserai divans, praying at the
	# shrine door, then packing beside his camel.
	"yusuf": {
		1: {"pos": Vector3(-40.0, 0, 7.0), "yaw": 0.0},       # between the caravanserai divans
		2: {"pos": Vector3(-30.0, 0, -7.3), "yaw": 195.0},    # at the zawiya door
		3: {"pos": Vector3(-37.5, 0, 10.5), "yaw": 90.0},     # by his satchel in the caravan yard
	},
	# Idris: the cellar door on night 1 (Yusuf saw him there), his water round
	# in the plaza lane on night 2, back by the loose paving stone on night 3.
	"idris": {
		1: {"pos": Vector3(46.0, 0, 19.0), "yaw": 180.0},
		2: {"pos": Vector3(0.5, 0, -12.5), "yaw": 0.0},
		3: {"pos": Vector3(41.5, 0, 19.5), "yaw": -120.0},
	},
	# Old Marzuq: the gate, asleep in the guardpost, the gate again.
	"marzuq": {
		1: {"pos": Vector3(-60.0, 0, -1.2), "yaw": -90.0},
		2: {"pos": Vector3(-47.2, 0, 1.9), "yaw": -90.0},     # dozing beside the watchman's divan
		3: {"pos": Vector3(-59.8, 0, 2.8), "yaw": -90.0},
	},
	# Dawud: his unfinished grave, the far path, the doorstep of his hut.
	"dawud": {
		1: {"pos": Vector3(-57.0, 0, -38.0), "yaw": 0.0},
		2: {"pos": Vector3(-45.0, 0, -30.0), "yaw": 90.0},
		3: {"pos": Vector3(-37.8, 0, -13.6), "yaw": 200.0},
	},
	# The four ambient villagers.
	"villager_amb2": {
		2: {"pos": Vector3(-38.0, 0, 12.2)},                   # the porter sleeps rough at the caravanserai
		3: {"present": false},                                  # gone with the last caravan
	},
	"villager_amb6": {
		2: {"pos": Vector3(45.0, 0, 2.0)},                     # the herder drives his goats to the east pen
	},
	"villager_amb7": {
		2: {"pos": Vector3(-8.0, 0, -11.0)},                   # the dyer keeps to the hammam lane
		3: {"pos": Vector3(-3.5, 0, -38.0)},                   # praying in the mosque forecourt
	},
	"villager_amb8": {
		2: {"pos": Vector3(-58.0, 0, 5.0)},                    # the caravan guard stands the west gate
		3: {"pos": Vector3(-44.0, 0, 12.6)},                   # with the tethered camels
	},
}
