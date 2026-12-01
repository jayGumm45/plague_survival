extends RefCounted
## Appearance and personality for each villager, keyed by npc_id. The rig
## itself (character_rig.gd) turns these into a body, a face and an idle
## animation. body_color and height_scale still come from the NPC node in
## Village.tscn.
##
## Heights deliberately stay as set in the scene: Beatrice and the Beaked
## Figure are both slight and short, which is a clue (see the dialogue).

const LOOKS: Dictionary = {
	# Gaunt, weary priest: black cassock, tonsure, hands folded in prayer.
	"aldric": {
		"outfit": "cassock", "build": "slim",
		"skin": Color(0.9, 0.78, 0.68), "trim_color": Color(0.3, 0.27, 0.25),
		"hair": "tonsure", "hair_color": Color(0.6, 0.57, 0.54),
		"cross": true, "brow": -0.6, "mouth": -0.1, "eyes": "tired",
		"idle": "pray",
	},
	# Kind herbalist: green dress, straw hat, a braid and a basket of herbs.
	"mira": {
		"outfit": "dress", "build": "slim",
		"skin": Color(0.9, 0.73, 0.6), "trim_color": Color(0.35, 0.27, 0.14),
		"hair": "braid", "hair_color": Color(0.47, 0.29, 0.15),
		"headwear": "straw_hat", "headwear_color": Color(0.35, 0.5, 0.3),
		"apron": true, "apron_color": Color(0.6, 0.55, 0.38),
		"prop": "basket", "brow": -0.2, "mouth": 0.4, "blush": true,
		"idle": "sway",
	},
	# Grizzled gravedigger: broad hat, wild white hair, long beard, shovel.
	"tomas": {
		"outfit": "tunic", "build": "average",
		"skin": Color(0.78, 0.6, 0.47), "legs_color": Color(0.22, 0.2, 0.17),
		"trim_color": Color(0.2, 0.16, 0.12),
		"hair": "wild", "hair_color": Color(0.76, 0.75, 0.72),
		"beard": "long", "beard_color": Color(0.7, 0.69, 0.66),
		"headwear": "broad_hat", "headwear_color": Color(0.24, 0.19, 0.14),
		"prop": "shovel", "brow": 0.35, "mouth": -0.3, "eyes": "tired",
		"carries_lantern": true, "idle": "lean",
	},
	# Warm, floury baker: white coif and apron, rosy cheeks, kneading dough.
	"beatrice": {
		"outfit": "dress", "build": "slim",
		"skin": Color(0.94, 0.77, 0.66), "trim_color": Color(0.5, 0.38, 0.22),
		"hair": "bun", "hair_color": Color(0.42, 0.26, 0.12),
		"headwear": "coif", "headwear_color": Color(0.95, 0.93, 0.88),
		"apron": true, "apron_color": Color(0.96, 0.94, 0.88),
		"flour": true, "blush": true, "prop": "dough",
		"brow": -0.1, "mouth": 0.75, "idle": "knead",
	},
	# Sharp, shifty apothecary: long coat, goatee, darting eyes, a flask.
	"edgar": {
		"outfit": "coat", "build": "slim",
		"skin": Color(0.84, 0.72, 0.6), "legs_color": Color(0.13, 0.13, 0.14),
		"trim_color": Color(0.12, 0.1, 0.09),
		"hair": "short", "hair_color": Color(0.12, 0.1, 0.1),
		"beard": "goatee", "beard_color": Color(0.12, 0.1, 0.1), "mustache": true,
		"headwear": "cap", "headwear_color": Color(0.13, 0.2, 0.17),
		"prop": "flask", "brow": 0.65, "mouth": -0.3, "eyes": "tired",
		"carries_lantern": true, "idle": "fidget",
	},
	# Nearly blind old monk: white tonsure and beard, stooped over a book.
	"anselm": {
		"outfit": "robe", "build": "slim",
		"skin": Color(0.89, 0.76, 0.65), "trim_color": Color(0.82, 0.77, 0.62),
		"hair": "tonsure", "hair_color": Color(0.88, 0.88, 0.86),
		"beard": "long", "beard_color": Color(0.9, 0.9, 0.88),
		"eyes": "milky", "prop": "book", "brow": -0.35, "mouth": 0.1,
		"idle": "read", "turn_speed": 1.5, "gaze_offset": 0.35,
	},
	# Round, jovial tavern keeper: ginger moustache, apron, wiping a mug.
	"hal": {
		"outfit": "tunic", "build": "stout",
		"skin": Color(0.93, 0.68, 0.55), "legs_color": Color(0.3, 0.24, 0.2),
		"trim_color": Color(0.28, 0.18, 0.1),
		"hair": "short", "hair_color": Color(0.58, 0.33, 0.12),
		"beard": "short", "beard_color": Color(0.58, 0.33, 0.12), "mustache": true,
		"apron": true, "apron_color": Color(0.88, 0.85, 0.78),
		"prop": "mug", "brow": -0.15, "mouth": 0.85, "blush": true,
		"idle": "wipe",
	},
	# Frail patient sitting up on a straw pallet, wringing her hands.
	"agnes": {
		"outfit": "dress", "build": "slim", "seated": true,
		"skin": Color(0.91, 0.83, 0.77), "trim_color": Color(0.5, 0.45, 0.38),
		"hair": "long", "hair_color": Color(0.5, 0.44, 0.38),
		"headwear": "kerchief", "headwear_color": Color(0.72, 0.7, 0.62),
		"brow": -0.75, "mouth": -0.4, "eyes": "tired",
		"idle": "wring", "turn_speed": 2.0,
	},
	# The beaked plague doctor: waxed black coat, hat, glass eyes, a wand.
	"masked_figure": {
		"outfit": "coat", "build": "slim",
		"legs_color": Color(0.06, 0.06, 0.07), "trim_color": Color(0.14, 0.12, 0.1),
		"skin": Color(0.1, 0.09, 0.08), "hand_color": Color(0.1, 0.08, 0.07),
		"hair": "none", "mask": true, "headwear": "plague_hat",
		"prop": "wand", "carries_lantern": true,
		"idle": "still", "turn_speed": 1.0,
	},
}

const DEFAULT_LOOK: Dictionary = {"idle": "sway"}


static func get_look(npc_id: String) -> Dictionary:
	return LOOKS.get(npc_id, DEFAULT_LOOK).duplicate()
