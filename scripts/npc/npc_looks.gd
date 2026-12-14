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

	# -------------------------------------------- "The Port of Messina" level
	# Weary harbor priest: black cassock, tonsure, hands clasped in prayer.
	"padre_costantino": {
		"outfit": "cassock", "build": "slim",
		"skin": Color(0.86, 0.72, 0.6), "trim_color": Color(0.28, 0.25, 0.23),
		"hair": "tonsure", "hair_color": Color(0.55, 0.52, 0.5),
		"cross": true, "brow": -0.5, "mouth": -0.2, "eyes": "tired",
		"idle": "pray",
	},
	# Haughty noblewoman: fine dress, kept well apart from the sickness.
	"donna_isabella": {
		"outfit": "dress", "build": "slim",
		"skin": Color(0.95, 0.85, 0.76), "trim_color": Color(0.5, 0.15, 0.2),
		"hair": "long", "hair_color": Color(0.15, 0.1, 0.08),
		"headwear": "kerchief", "headwear_color": Color(0.6, 0.1, 0.15),
		"brow": 0.4, "mouth": -0.35, "idle": "sway",
	},
	# Weathered Genoese captain: dark coat, stern, arms-crossed stance.
	"capitano_grimaldi": {
		"outfit": "coat", "build": "stout",
		"skin": Color(0.78, 0.6, 0.47), "legs_color": Color(0.12, 0.12, 0.13),
		"trim_color": Color(0.1, 0.1, 0.12),
		"hair": "short", "hair_color": Color(0.3, 0.28, 0.26),
		"beard": "short", "beard_color": Color(0.3, 0.28, 0.26),
		"headwear": "cap", "headwear_color": Color(0.1, 0.1, 0.12),
		"brow": 0.5, "mouth": -0.3, "idle": "lean",
	},
	# Fussy notary: a long coat, always with a ledger under one arm.
	"notaio_ruggero": {
		"outfit": "coat", "build": "slim",
		"skin": Color(0.88, 0.76, 0.64), "legs_color": Color(0.2, 0.18, 0.16),
		"trim_color": Color(0.22, 0.18, 0.12),
		"hair": "short", "hair_color": Color(0.4, 0.37, 0.33),
		"headwear": "cap", "headwear_color": Color(0.22, 0.18, 0.12),
		"prop": "book", "brow": 0.2, "mouth": -0.1, "eyes": "tired",
		"idle": "fidget",
	},
	# Floury baker: coif and apron, kneading dough same as any village baker.
	"cecco": {
		"outfit": "tunic", "build": "stout",
		"skin": Color(0.92, 0.75, 0.64), "trim_color": Color(0.5, 0.38, 0.22),
		"hair": "short", "hair_color": Color(0.3, 0.26, 0.2),
		"headwear": "coif", "headwear_color": Color(0.95, 0.93, 0.88),
		"apron": true, "apron_color": Color(0.96, 0.94, 0.88),
		"flour": true, "prop": "dough", "brow": -0.1, "mouth": 0.6,
		"idle": "knead",
	},
	# Exhausted ship's surgeon: a plain coat, a flask always close at hand.
	"fra_benedetto": {
		"outfit": "robe", "build": "average",
		"skin": Color(0.82, 0.68, 0.56), "trim_color": Color(0.3, 0.27, 0.22),
		"hair": "tonsure", "hair_color": Color(0.5, 0.47, 0.44),
		"beard": "short", "beard_color": Color(0.5, 0.47, 0.44),
		"prop": "flask", "brow": -0.2, "mouth": -0.2, "eyes": "tired",
		"idle": "fidget",
	},
	# Harbor herb-woman: plain dress, apron, a basket always at her hip.
	"agata": {
		"outfit": "dress", "build": "slim",
		"skin": Color(0.84, 0.68, 0.55), "trim_color": Color(0.35, 0.3, 0.18),
		"hair": "braid", "hair_color": Color(0.38, 0.3, 0.2),
		"headwear": "straw_hat", "headwear_color": Color(0.4, 0.42, 0.26),
		"apron": true, "apron_color": Color(0.55, 0.5, 0.36),
		"prop": "basket", "brow": -0.15, "mouth": 0.3, "idle": "sway",
	},
	# Jovial harbor tavern keeper: apron, mug in hand, same trade anywhere.
	"pino": {
		"outfit": "tunic", "build": "stout",
		"skin": Color(0.9, 0.66, 0.52), "legs_color": Color(0.28, 0.22, 0.18),
		"trim_color": Color(0.26, 0.16, 0.08),
		"hair": "short", "hair_color": Color(0.2, 0.15, 0.1),
		"beard": "short", "beard_color": Color(0.2, 0.15, 0.1), "mustache": true,
		"apron": true, "apron_color": Color(0.85, 0.82, 0.74),
		"prop": "mug", "brow": -0.1, "mouth": 0.8, "idle": "wipe",
	},
	# Sweat-soaked dockhand, loud and visible by nature.
	"nino": {
		"outfit": "tunic", "build": "stout",
		"skin": Color(0.76, 0.56, 0.42), "legs_color": Color(0.3, 0.26, 0.2),
		"trim_color": Color(0.25, 0.2, 0.15),
		"hair": "wild", "hair_color": Color(0.25, 0.2, 0.15),
		"brow": 0.3, "mouth": 0.4, "idle": "fidget",
	},
	# The secret healer: a plain dockhand's tunic, deliberately unremarkable.
	"turi": {
		"outfit": "tunic", "build": "average",
		"skin": Color(0.72, 0.54, 0.4), "legs_color": Color(0.26, 0.22, 0.18),
		"trim_color": Color(0.2, 0.17, 0.14),
		"hair": "short", "hair_color": Color(0.22, 0.17, 0.13),
		"brow": -0.2, "mouth": -0.15, "eyes": "tired",
		"carries_lantern": true, "idle": "lean",
	},
	# Grizzled fossore: broad hat, bent back, a shovel never far away.
	"cola": {
		"outfit": "tunic", "build": "average",
		"skin": Color(0.7, 0.55, 0.42), "legs_color": Color(0.2, 0.18, 0.15),
		"trim_color": Color(0.18, 0.15, 0.12),
		"hair": "wild", "hair_color": Color(0.65, 0.63, 0.6),
		"beard": "long", "beard_color": Color(0.6, 0.58, 0.55),
		"headwear": "broad_hat", "headwear_color": Color(0.22, 0.18, 0.13),
		"prop": "shovel", "brow": 0.3, "mouth": -0.3, "eyes": "tired",
		"carries_lantern": true, "idle": "lean",
	},
	# Nursing sister: plain habit, quick and practiced hands.
	"suor_maria": {
		"outfit": "robe", "build": "slim",
		"skin": Color(0.88, 0.76, 0.66), "trim_color": Color(0.85, 0.82, 0.78),
		"hair": "none", "headwear": "kerchief", "headwear_color": Color(0.9, 0.88, 0.84),
		"brow": -0.1, "mouth": 0.1, "idle": "wring",
	},
	# Quarantined refugee, thin but breathing, sitting up on her pallet.
	"santuzza": {
		"outfit": "dress", "build": "slim", "seated": true,
		"skin": Color(0.88, 0.78, 0.7), "trim_color": Color(0.45, 0.4, 0.34),
		"hair": "long", "hair_color": Color(0.3, 0.22, 0.16),
		"headwear": "kerchief", "headwear_color": Color(0.65, 0.6, 0.5),
		"brow": -0.6, "mouth": -0.2, "eyes": "tired", "idle": "wring",
	},

	# -------------------------------------------- "The Bazaars of Almaliq" level
	# Dignified imam: plain robe, a short white beard, a book always close.
	"rashid": {
		"outfit": "robe", "build": "average",
		"skin": Color(0.68, 0.5, 0.38), "trim_color": Color(0.75, 0.7, 0.55),
		"hair": "short", "hair_color": Color(0.85, 0.83, 0.8),
		"beard": "short", "beard_color": Color(0.85, 0.83, 0.8),
		"headwear": "cap", "headwear_color": Color(0.85, 0.82, 0.7),
		"prop": "book", "brow": -0.3, "mouth": 0.1, "eyes": "tired",
		"idle": "read",
	},
	# Public physician: a plain robe, a flask, weighing doses in the open.
	"butrus": {
		"outfit": "robe", "build": "average",
		"skin": Color(0.72, 0.56, 0.42), "trim_color": Color(0.3, 0.27, 0.22),
		"hair": "short", "hair_color": Color(0.2, 0.17, 0.14),
		"beard": "goatee", "beard_color": Color(0.2, 0.17, 0.14),
		"headwear": "cap", "headwear_color": Color(0.25, 0.22, 0.18),
		"prop": "flask", "brow": 0.3, "mouth": -0.2, "eyes": "tired",
		"idle": "fidget",
	},
	# Capable midwife: plain dress, kerchief, a basket always close at hand.
	"kulthum": {
		"outfit": "dress", "build": "stout",
		"skin": Color(0.66, 0.48, 0.36), "trim_color": Color(0.4, 0.3, 0.2),
		"hair": "braid", "hair_color": Color(0.2, 0.16, 0.12),
		"headwear": "kerchief", "headwear_color": Color(0.5, 0.35, 0.25),
		"apron": true, "apron_color": Color(0.6, 0.55, 0.42),
		"prop": "basket", "brow": -0.1, "mouth": 0.3, "idle": "sway",
	},
	# Floury baker, same honest trade as any village baker, flour and all.
	"khalil": {
		"outfit": "tunic", "build": "stout",
		"skin": Color(0.74, 0.55, 0.4), "trim_color": Color(0.5, 0.38, 0.22),
		"hair": "short", "hair_color": Color(0.22, 0.17, 0.13),
		"headwear": "coif", "headwear_color": Color(0.9, 0.87, 0.78),
		"apron": true, "apron_color": Color(0.92, 0.88, 0.78),
		"flour": true, "prop": "dough", "brow": -0.1, "mouth": 0.55,
		"idle": "knead",
	},
	# Sharp-eyed cloth merchant: fine dress, a bundle of cloth at her hip.
	"fatima": {
		"outfit": "dress", "build": "slim",
		"skin": Color(0.7, 0.52, 0.4), "trim_color": Color(0.45, 0.2, 0.3),
		"hair": "long", "hair_color": Color(0.18, 0.14, 0.11),
		"headwear": "kerchief", "headwear_color": Color(0.5, 0.2, 0.32),
		"prop": "basket", "brow": 0.2, "mouth": -0.1, "idle": "sway",
	},
	# Stern garrison soldier: a heavy coat, cap, always watching the gate.
	"qaraja": {
		"outfit": "coat", "build": "stout",
		"skin": Color(0.62, 0.46, 0.34), "legs_color": Color(0.16, 0.16, 0.17),
		"trim_color": Color(0.15, 0.15, 0.17),
		"hair": "short", "hair_color": Color(0.14, 0.12, 0.1),
		"beard": "short", "beard_color": Color(0.14, 0.12, 0.1),
		"headwear": "cap", "headwear_color": Color(0.17, 0.17, 0.19),
		"brow": 0.55, "mouth": -0.3, "idle": "lean",
	},
	# Hunched scribe: plain tunic, cap, a ledger and reed pen always in hand.
	"ibrahim": {
		"outfit": "tunic", "build": "slim",
		"skin": Color(0.68, 0.5, 0.38), "trim_color": Color(0.3, 0.25, 0.18),
		"hair": "short", "hair_color": Color(0.25, 0.2, 0.16),
		"headwear": "cap", "headwear_color": Color(0.3, 0.26, 0.2),
		"prop": "book", "brow": 0.15, "mouth": -0.1, "eyes": "tired",
		"idle": "read",
	},
	# Road-worn pilgrim: a travel-stained robe, hood, a satchel of books.
	"yusuf": {
		"outfit": "robe", "build": "slim",
		"skin": Color(0.6, 0.45, 0.34), "trim_color": Color(0.35, 0.3, 0.22),
		"hair": "short", "hair_color": Color(0.3, 0.26, 0.22),
		"beard": "long", "beard_color": Color(0.35, 0.3, 0.26),
		"headwear": "hood", "headwear_color": Color(0.4, 0.34, 0.24),
		"prop": "book", "brow": -0.1, "mouth": 0.2, "eyes": "tired",
		"idle": "fidget",
	},
	# The secret healer: an ordinary water-carrier's tunic, deliberately plain.
	"idris": {
		"outfit": "tunic", "build": "average",
		"skin": Color(0.64, 0.47, 0.35), "legs_color": Color(0.26, 0.22, 0.18),
		"trim_color": Color(0.2, 0.17, 0.14),
		"hair": "short", "hair_color": Color(0.16, 0.13, 0.1),
		"headwear": "kerchief", "headwear_color": Color(0.3, 0.26, 0.2),
		"prop": "flask", "brow": -0.15, "mouth": -0.1, "eyes": "tired",
		"idle": "lean",
	},
	# Weaver with indigo-stained hands -- a trade mark, not a healer's glove.
	"zaynab": {
		"outfit": "dress", "build": "slim",
		"skin": Color(0.68, 0.5, 0.38), "trim_color": Color(0.22, 0.26, 0.4),
		"hand_color": Color(0.26, 0.28, 0.45),
		"hair": "braid", "hair_color": Color(0.2, 0.16, 0.13),
		"headwear": "kerchief", "headwear_color": Color(0.3, 0.35, 0.5),
		"apron": true, "apron_color": Color(0.25, 0.3, 0.46),
		"brow": -0.1, "mouth": -0.05, "idle": "sway",
	},
	# Old gatekeeper: stout, long grey beard, lantern for the night watch.
	"marzuq": {
		"outfit": "tunic", "build": "stout",
		"skin": Color(0.62, 0.46, 0.35), "legs_color": Color(0.24, 0.21, 0.17),
		"trim_color": Color(0.22, 0.19, 0.15),
		"hair": "none", "beard": "long", "beard_color": Color(0.78, 0.76, 0.72),
		"headwear": "cap", "headwear_color": Color(0.3, 0.27, 0.22),
		"brow": 0.1, "mouth": -0.15, "eyes": "tired",
		"carries_lantern": true, "idle": "lean",
	},
	# Grave-digger: broad hat, bent back, a shovel never far away.
	"dawud": {
		"outfit": "tunic", "build": "average",
		"skin": Color(0.6, 0.44, 0.33), "legs_color": Color(0.2, 0.18, 0.15),
		"trim_color": Color(0.18, 0.15, 0.12),
		"hair": "wild", "hair_color": Color(0.6, 0.58, 0.55),
		"beard": "long", "beard_color": Color(0.58, 0.56, 0.53),
		"headwear": "broad_hat", "headwear_color": Color(0.22, 0.18, 0.13),
		"prop": "shovel", "brow": 0.25, "mouth": -0.3, "eyes": "tired",
		"carries_lantern": true, "idle": "lean",
	},
	# Ambient crier: a loud, ordinary tunic, nothing more.
	"crier": {
		"outfit": "tunic", "build": "stout",
		"skin": Color(0.68, 0.5, 0.38), "trim_color": Color(0.3, 0.25, 0.18),
		"hair": "short", "hair_color": Color(0.2, 0.16, 0.12),
		"headwear": "cap", "headwear_color": Color(0.3, 0.26, 0.2),
		"brow": 0.2, "mouth": 0.3, "idle": "fidget",
	},
	# Ambient beggar: a threadbare tunic, slight and weary.
	"beggar": {
		"outfit": "tunic", "build": "slim", "seated": true,
		"skin": Color(0.62, 0.46, 0.35), "trim_color": Color(0.3, 0.26, 0.2),
		"hair": "wild", "hair_color": Color(0.3, 0.27, 0.24),
		"beard": "short", "beard_color": Color(0.3, 0.27, 0.24),
		"brow": -0.5, "mouth": -0.3, "eyes": "tired", "idle": "wring",
	},
}

const DEFAULT_LOOK: Dictionary = {"idle": "sway"}


static func get_look(npc_id: String) -> Dictionary:
	return LOOKS.get(npc_id, DEFAULT_LOOK).duplicate()
