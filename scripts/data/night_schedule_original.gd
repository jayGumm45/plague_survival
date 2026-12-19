extends RefCounted
## Per-night villager positions for this level. See night_schedule.gd for the format.
##
## The village of the original level, night by night. World coordinates (y is
## always 0); yaw is in degrees, 0 = facing south (+Z), 180 = facing north.
##
##   night 1: early and wary. Aldric keeps his vigil, Tomas digs, Edgar makes
##            his house call, Mira and Hal keep the tavern as usual.
##   night 2: deaths mounting. Aldric goes door to door, Tomas shuts himself in
##            his shed, Edgar slinks along the west road, the tavern's regulars
##            move closer to the walls.
##   night 3: the last night. Aldric tolls for the dying, Tomas and Hal sit
##            vigil in the church, Edgar goes to count his customers' graves.
##
## Beatrice is deliberately absent every night (she's DAY_ONLY in the scene:
## her oven is cold every night). Agnes never leaves her pallet. Brother Anselm never
## leaves the library -- he only moves about inside it.

const DATA: Dictionary = {
	# Never visible after dark ("present": false on all three nights: her oven
	# stays cold, and the bird is out). The positions record the secret
	# rounds she walks, one crossed house a night.
	"beatrice": {
		1: {"present": false, "pos": Vector3(-4.0, 0.0, 28.5)},     # Agnes's house, south road
		2: {"present": false, "pos": Vector3(-41.0, 0.0, 10.5)},    # the crossed hovel, west road
		3: {"present": false, "pos": Vector3(-12.0, 0.0, -2.0)},    # back by her own door at dawn
	},
	"aldric": {
		1: {"pos": Vector3(2.0, 0.0, -36.6), "yaw": 180.0},       # church: kneeling before the chancel
		2: {"pos": Vector3(-38.6, 0.0, 11.0), "yaw": 195.0},      # the crossed hovel on the west road
		3: {"pos": Vector3(6.0, 0.0, -20.0), "yaw": 0.0},         # by the bell tower, hand-bell in fist
	},
	"mira": {
		1: {"pos": Vector3(-28.0, 0.0, -8.2)},                    # tavern: by the fire
		2: {"pos": Vector3(-31.3, 0.0, -5.8)},                    # tavern: at the window table
		3: {"pos": Vector3(-31.8, 0.0, -6.7)},                    # tavern: beside the cot, Hal being away
	},
	"tomas": {
		1: {"pos": Vector3(-2.0, 0.0, -43.0)},                    # graveyard, at his open grave
		2: {"pos": Vector3(18.1, 0.0, -37.4)},                    # his shed, by a candle
		3: {"pos": Vector3(4.4, 0.0, -29.2), "yaw": 180.0},       # church pew, keeping vigil
	},
	"edgar": {
		1: {"pos": Vector3(-38.3, 0.0, 7.3)},                     # inside the crossed hovel: the house call
		2: {"pos": Vector3(-44.5, 0.0, 4.0)},                     # out on the west road
		3: {"pos": Vector3(-6.0, 0.0, -48.2)},                    # the graveyard
	},
	"anselm": {
		1: {"pos": Vector3(21.0, 0.0, -13.5)},                    # library: by his reading candle
		2: {"pos": Vector3(23.0, 0.0, -19.2)},                    # library: feeling along the herbal shelf
		3: {"pos": Vector3(24.2, 0.0, -15.6)},                    # library: praying by the east shelves
	},
	"hal": {
		1: {"pos": Vector3(-31.5, 0.0, -9.8)},                    # tavern: end of the bar
		2: {"pos": Vector3(-28.1, 0.0, -5.7)},                    # tavern: by the door he is about to bar
		3: {"pos": Vector3(-0.4, 0.0, -30.9), "yaw": 180.0},      # church pew: the tavern left to Mira
	},
	"masked_figure": {
		1: {"pos": Vector3(-2.6, 0.0, 30.2)},                     # Agnes's doorstep (the loaf)
		2: {"pos": Vector3(-5.6, 0.0, 24.9), "yaw": 90.0},        # at the window of Agnes's house
		3: {"pos": Vector3(1.2, 0.0, 28.6), "yaw": 200.0},        # the far side of the doorstep
	},
}
