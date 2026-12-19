extends RefCounted
## Per-night villager positions for this level. See night_schedule.gd for the format.
##
## The Port of Messina, 1347. Night 1: the San Giorgio has just landed, so
## people keep to their usual posts. Night 2: the dead are mounting and
## everyone is on the move -- rites, rounds, hiding. Night 3: the last night,
## people go where they feel they must (church, the sea, the sick).
##
## Building frames (world = origin + local, rotated by yaw), for reference:
##   church (12,-12) yaw 0       villa (-16,-14) yaw 0     dogana (17,26) yaw 180
##   bakery (-6,4) yaw 90        tavern (8,14) yaw 180     dockhands' shed (19,36) yaw 0
##   herbalist (-12,-5) yaw 90   infirmary tent (-8,16)    lazaretto (33,-15) yaw 0
##   east warehouse (36,40)      west warehouse (-24,34)   quay edge z = 52
## yaw 0 faces north (-z); yaw 180 faces the sea (+z).

const DATA: Dictionary = {
	# The harbor priest: the brazier vigil by the church; the altar; the sealed
	# house with the sacrament.
	"padre_costantino": {
		1: {"pos": Vector3(14, 0, -21)},
		2: {"pos": Vector3(11.3, 0, -15.2)},
		3: {"pos": Vector3(4.6, 0, -3.0)},
	},
	# Her villa; kneeling in the church; the quay, watching for a ship that
	# might take her away.
	"donna_isabella": {
		1: {"pos": Vector3(-17.8, 0, -12.2)},
		2: {"pos": Vector3(9.2, 0, -10.2)},
		3: {"pos": Vector3(-5, 0, 50), "yaw": 180.0},
	},
	# Quay at his gangplank; standing before the notary at the customs house;
	# the quay edge at the end of the night, staring at his ship.
	"capitano_grimaldi": {
		1: {"pos": Vector3(10, 0, 50)},
		2: {"pos": Vector3(16.8, 0, 24.2)},
		3: {"pos": Vector3(18, 0, 50.5), "yaw": 180.0},
	},
	# Outside the Dogana; at his desk inside; burning paper in the plaza.
	"notaio_ruggero": {
		1: {"pos": Vector3(22, 0, 29)},
		2: {"pos": Vector3(19.4, 0, 25.5)},
		3: {"pos": Vector3(3.2, 0, 1.0)},
	},
	# Bakery; leaving the loaves on the doorstep; at the church door.
	"cecco": {
		1: {"pos": Vector3(-7, 0, 6)},
		2: {"pos": Vector3(-1.9, 0, 4.0), "yaw": 270.0},
		3: {"pos": Vector3(12, 0, -4.6)},
	},
	# His satchel by the tent; on the lazaretto floor with the sisters; at the
	# tent among his own patients.
	"fra_benedetto": {
		1: {"pos": Vector3(-12, 0, 22.5)},
		2: {"pos": Vector3(34.5, 0, -13)},
		3: {"pos": Vector3(-8, 0, 14.9)},
	},
	# Outside her hut; inside among the drying herbs; on the road toward the pit, gathering roots.
	"agata": {
		1: {"pos": Vector3(-16.5, 0, -5)},
		2: {"pos": Vector3(-11.7, 0, -4.4)},
		3: {"pos": Vector3(-22, 0, -24)},
	},
	# The tavern keeper: outside; behind his hearth; barring the door.
	"pino": {
		1: {"pos": Vector3(13, 0, 17)},
		2: {"pos": Vector3(8, 0, 16.2)},
		3: {"pos": Vector3(8, 0, 8.7), "yaw": 180.0},
	},
	# Always in the tavern until curfew, but never in the same corner.
	"nino": {
		1: {"pos": Vector3(7.8, 0, 13.8)},
		2: {"pos": Vector3(6.8, 0, 12.6)},
		3: {"pos": Vector3(9.8, 0, 8.8), "yaw": 180.0},
	},
	# The secret healer: the quay edge; the shed door; the infirmary yard.
	"turi": {
		1: {"pos": Vector3(24, 0, 49)},
		2: {"pos": Vector3(19, 0, 41.5)},
		3: {"pos": Vector3(-8, 0, 20.5)},
	},
	# The gravedigger: the pit; hauling carts at the lazaretto cordon; resting
	# at the pit's near edge.
	"cola": {
		1: {"pos": Vector3(-30, 0, -31)},
		2: {"pos": Vector3(28, 0, -6.5)},
		3: {"pos": Vector3(-26, 0, -26)},
	},
	# The nun: inside the lazaretto; at the cordon handing out gruel; at the
	# bedside of the dying.
	"suor_maria": {
		1: {"pos": Vector3(33, 0, -17)},
		2: {"pos": Vector3(33.5, 0, -7.6)},
		3: {"pos": Vector3(34.5, 0, -16.5)},
	},
	# Santuzza gets stronger as the nights pass.
	"santuzza": {
		1: {"pos": Vector3(32.3, 0, -16.5)},
		2: {"pos": Vector3(32.3, 0, -16.5)},
		3: {"pos": Vector3(34, 0, -14.7)},
	},
	# The beaked healer's rounds: the sealed house; the lazaretto's far side;
	# the lane by the tavern.
	"masked_figure": {
		1: {"pos": Vector3(6, 0, -3)},
		2: {"pos": Vector3(37.5, 0, -7.2)},
		3: {"pos": Vector3(3.2, 0, 11.5)},
	},
	# Ambient harbor folk.
	"enzo": {
		1: {"pos": Vector3(12, 0, 48)},
		2: {"pos": Vector3(9.8, 0, 11.5)},
		3: {"pos": Vector3(34.8, 0, 38.5)},
	},
	"rizzo": {
		1: {"pos": Vector3(2, 0, 49)},
		2: {"pos": Vector3(-4, 0, 46)},
		3: {"pos": Vector3(17, 0, 46)},
	},
	"peppe": {
		1: {"pos": Vector3(-10, 0, 48)},
		2: {"pos": Vector3(-14, 0, 44)},
		3: {"pos": Vector3(-22.8, 0, 32.8)},
	},
	"micheli": {
		1: {"pos": Vector3(2, 0, -3)},
		2: {"pos": Vector3(-1.5, 0, 6.5)},
		3: {"pos": Vector3(17.2, 0, 36.1)},
	},
	"bando": {
		1: {"pos": Vector3(-3.5, 0, -3.5)},
		2: {"pos": Vector3(24.5, 0, -5.5)},
		3: {"pos": Vector3(-13, 0, 1)},
	},
	# Donna Pietra's party walks inland and is gone by the third night.
	"donna_pietra": {
		1: {"pos": Vector3(-58, 0, 5)},
		2: {"pos": Vector3(-48, 0, 10)},
		3: {"present": false},
	},
}
