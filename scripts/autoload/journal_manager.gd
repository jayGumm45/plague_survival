extends Node
## Autoload singleton: the player's journal. Holds every clue in the game,
## which ones have been discovered (and when), the player's own verdict on
## each suspect, and a record of failed accusations.
##
## Deliberately, nothing here scores or ranks suspects -- the game does not
## tell the player who looks guilty. Each clue lists who it is "about" so
## the journal can cross-reference it on the Suspects page, but working
## out what it *means* is the player's job.
##
## To add a new clue: add an entry to CLUE_DB, then grant it from a
## dialogue/object tree in DialogueDatabase ("give_clue") or from a
## ClueItem placed in the level.

signal clue_discovered(clue_id: String)
signal marks_changed

enum Kind { EVIDENCE, TESTIMONY, BOOK }

const KIND_NAMES: Dictionary = {
	Kind.EVIDENCE: "Evidence",
	Kind.TESTIMONY: "Testimony",
	Kind.BOOK: "Books & Records",
}

const SUSPECTS: Dictionary = {
	"aldric": {"name": "Father Aldric", "role": "the village priest"},
	"mira": {"name": "Mira", "role": "the herbalist"},
	"tomas": {"name": "Old Tomas", "role": "the gravedigger"},
	"beatrice": {"name": "Beatrice", "role": "the baker"},
	"edgar": {"name": "Edgar Vance", "role": "the apothecary"},
	"anselm": {"name": "Brother Anselm", "role": "the librarian"},
	"hal": {"name": "Hal", "role": "the tavern keeper"},
	# The following only ever appear in the Suspects page when their NPC is
	# actually present in the loaded level (see JournalPanel._entries) -- the
	# original village never shows them.
	"renata": {"name": "Renata", "role": "the midwife"},
	"cob": {"name": "Cob", "role": "the smith"},
}

const MARK_LABELS: Array[String] = ["Undecided", "Suspicious", "Prime suspect", "Cleared"]

## clue_id -> { title, text, kind, about: [suspect ids] }
## Journal text is the player's own summary of what they learned, not the
## full conversation.
const CLUE_DB: Dictionary = {
	# ---------------------------------------------------------------- evidence
	"beaked_mask": {
		"title": "A Discarded Beaked Mask",
		"text": "Hanging in the gravedigger's shed: a leather plague mask, one glass lens cracked. The beak is still packed with dried herbs -- rosemary, cloves, juniper -- and, oddly, a fistful of caraway and aniseed seeds.",
		"kind": Kind.EVIDENCE, "about": ["tomas", "beatrice"],
	},
	"delivery_slate": {
		"title": "The Bakery Slate",
		"text": "A chalk slate in the bakery headed LOAVES FOR THE CROSSED HOUSES. Names: Cole (taken), Fletcher (taken), Mott (taken), Miller (REFUSED). Each name is ticked off day after day.",
		"kind": Kind.EVIDENCE, "about": ["beatrice"],
	},
	"caraway_sack": {
		"title": "A Sack of Seed",
		"text": "In the bakery: a sack stencilled CARAWAY & ANISEED -- FOR RYE. It's half empty, though you haven't seen a rye loaf on her counter.",
		"kind": Kind.EVIDENCE, "about": ["beatrice"],
	},
	"cold_oven": {
		"title": "The Cold Oven",
		"text": "Late at night the bakery oven was stone cold -- no fire for hours, no bread rising, and no baker anywhere in the bakery.",
		"kind": Kind.EVIDENCE, "about": ["beatrice"],
	},
	"edgar_batch_notes": {
		"title": "Edgar's Workbench Notes",
		"text": "Notes on 'Tincture of Vance' (nightshade and foxglove). Batch 14: the Pikes. Batch 15: the Hollands. Batch 16: J. Miller. Beside every name, added later in a shakier hand, a small cross.",
		"kind": Kind.EVIDENCE, "about": ["edgar"],
	},
	"burned_book": {
		"title": "A Book in the Brazier",
		"text": "In the church brazier, among the ashes: the charred corner of a book. You can read 'DE ANATOMIA' and the stamp of the village library.",
		"kind": Kind.EVIDENCE, "about": ["aldric"],
	},
	"mira_ledger": {
		"title": "Mira's Sales Ledger",
		"text": "Nightshade and foxglove: 'E. Vance', paid in coin, many times. Angelica root, wormwood, rosemary: no name, 'paid -- coin left under a loaf on the sill at dawn.'",
		"kind": Kind.EVIDENCE, "about": ["edgar", "mira"],
	},
	"signet_ring": {
		"title": "A Ring by the Well",
		"text": "A small brass ring stamped with a serpent coiled around a staff -- a healer's mark -- dropped near the well.",
		"kind": Kind.EVIDENCE, "about": [],
	},
	"masked_figure": {
		"title": "The Bird in the Night",
		"text": "You saw them: a figure in a beaked mask and black coat at the door of Agnes Cole's crossed house. Shorter and slighter than you expected. It hushed you and slipped away north, toward the market square.",
		"kind": Kind.EVIDENCE, "about": [],
	},
	"bread_on_doorstep": {
		"title": "A Loaf on the Doorstep",
		"text": "On the step of Agnes Cole's crossed house: a cloth-wrapped loaf, still warm, with a sprig of rosemary tucked into the knot.",
		"kind": Kind.EVIDENCE, "about": [],
	},
	# --------------------------------------------------------------- testimony
	"beatrice_gossip": {
		"title": "Beatrice's Gossip",
		"text": "Beatrice says Edgar's window burns candlelight all night, every night -- and that Mira 'knows more about the fever than a hedge-witch ought to.'",
		"kind": Kind.TESTIMONY, "about": ["edgar", "mira"],
	},
	"beatrice_bakes_nights": {
		"title": "Beatrice's Long Nights",
		"text": "Beatrice says she's at her oven 'through the night, every night' -- that's why she looks so tired.",
		"kind": Kind.TESTIMONY, "about": ["beatrice"],
	},
	"beatrice_charity": {
		"title": "Bread for the Crossed Houses",
		"text": "Beatrice leaves a loaf on every crossed doorstep each morning and chalks off the names. Jon Miller refused hers -- he wanted only the priest's blessing.",
		"kind": Kind.TESTIMONY, "about": ["beatrice"],
	},
	"edgar_suspects": {
		"title": "Edgar Points Fingers",
		"text": "Edgar says Mira's 'weeds work a little too well', and that Father Aldric is always first into the sick-houses.",
		"kind": Kind.TESTIMONY, "about": ["mira", "aldric"],
	},
	"edgar_ring": {
		"title": "Edgar Claims the Ring",
		"text": "Edgar says the serpent-and-staff ring is his apothecaries' guild ring -- every guild apothecary wears one. He lost it at the well.",
		"kind": Kind.TESTIMONY, "about": ["edgar"],
	},
	"edgar_night_trade": {
		"title": "Edgar's House Calls",
		"text": "You caught Edgar after dark at the crossed house on the west road, selling his tincture to the dying. He leaves a candle burning at home so thieves think he's in. He says the bird passed him heading south.",
		"kind": Kind.TESTIMONY, "about": ["edgar"],
	},
	"mira_buyers": {
		"title": "Mira on Edgar",
		"text": "Mira says Edgar buys nightshade and foxglove by the basket. 'He'll kill someone with it.'",
		"kind": Kind.TESTIMONY, "about": ["edgar"],
	},
	"mira_suspects": {
		"title": "Mira's Suspicions",
		"text": "Mira thinks it's Edgar (he has the herbs) or Brother Anselm (he has the books -- 'a monk who reads Latin medicine all day').",
		"kind": Kind.TESTIMONY, "about": ["edgar", "anselm"],
	},
	"mira_seeds": {
		"title": "Mira on Caraway",
		"text": "Mira says caraway and aniseed are for bellyache -- useless against the pestilence. 'Bakers use them in rye loaves.'",
		"kind": Kind.TESTIMONY, "about": [],
	},
	"tomas_burials": {
		"title": "The Gravedigger's Tally",
		"text": "Tomas has buried the Pikes (all four), the Hollands, and Jon Miller. But three crossed houses came through the sickness alive: Agnes Cole, the Fletchers, and the Widow Mott.",
		"kind": Kind.TESTIMONY, "about": [],
	},
	"tomas_found_mask": {
		"title": "Where the Mask Came From",
		"text": "Tomas says he found the beaked mask stuffed in the compost heap behind the graveyard wall. Whoever wears the beak threw that one out and made another.",
		"kind": Kind.TESTIMONY, "about": ["tomas"],
	},
	"tomas_suspects": {
		"title": "Tomas's Suspicions",
		"text": "Tomas points out that Father Aldric studied in Paris before taking orders -- 'they teach medicine there' -- and that Edgar sells enough 'cures' to fill the graveyard.",
		"kind": Kind.TESTIMONY, "about": ["aldric", "edgar"],
	},
	"tomas_night_bird": {
		"title": "Tomas Saw the Bird",
		"text": "Digging at night, Tomas saw the bird go down the south road. 'Small thing -- came no higher than my shoulder.'",
		"kind": Kind.TESTIMONY, "about": [],
	},
	"aldric_rites": {
		"title": "Father Aldric's Rounds",
		"text": "Aldric gives last rites in every crossed house. The dying whisper of a 'bird' that comes at night. Most he buries; a few live -- Agnes Cole, the Fletchers, the Widow Mott.",
		"kind": Kind.TESTIMONY, "about": ["aldric"],
	},
	"aldric_suspects": {
		"title": "Father Aldric's Suspicions",
		"text": "Aldric distrusts Mira's 'pagan herb-craft', and says Tomas keeps 'a devil's beak' in his shed.",
		"kind": Kind.TESTIMONY, "about": ["mira", "tomas"],
	},
	"aldric_burned": {
		"title": "Aldric Burned the Book",
		"text": "Aldric admits he borrowed 'On Anatomy' from the library and burned it: 'It teaches men to cut open the dead. Some knowledge should be ashes.'",
		"kind": Kind.TESTIMONY, "about": ["aldric"],
	},
	"anselm_marks": {
		"title": "How the Ledger Is Signed",
		"text": "Few villagers can write, so borrowers sign the library ledger with a mark. Anselm knows the cross is Father Aldric's, 'E.V.' is Edgar Vance's, and the leaf is Mira's. Other marks he can't place -- his eyes are failing.",
		"kind": Kind.TESTIMONY, "about": ["aldric", "edgar", "mira"],
	},
	"anselm_suspects": {
		"title": "Brother Anselm's Suspicions",
		"text": "Anselm says Edgar borrowed Celsus' 'De Medicina' and returned it stained, and Father Aldric took 'On Anatomy' and never brought it back.",
		"kind": Kind.TESTIMONY, "about": ["edgar", "aldric"],
	},
	"hal_beatrice": {
		"title": "Hal on Beatrice",
		"text": "Hal says Beatrice came up from the south years ago -- 'Salerno way, near the sea' -- and mutters in Latin while she kneads.",
		"kind": Kind.TESTIMONY, "about": ["beatrice"],
	},
	"hal_mira_alibi": {
		"title": "Hal on Mira",
		"text": "Hal says Mira has sat by his fire every night since her sister died, and never leaves until he bars the door at dawn.",
		"kind": Kind.TESTIMONY, "about": ["mira"],
	},
	"hal_suspects": {
		"title": "Hal's Suspicions",
		"text": "Hal says Father Aldric is out among the crossed houses every night -- 'either a saint or a physician' -- and that Edgar slinks about the west road after dark.",
		"kind": Kind.TESTIMONY, "about": ["aldric", "edgar"],
	},
	"hal_others": {
		"title": "Hal on Tomas and Anselm",
		"text": "Hal says Tomas drinks at noon and digs at night, and Brother Anselm is 'blind as a mole' and hasn't left the library since the snow.",
		"kind": Kind.TESTIMONY, "about": ["tomas", "anselm"],
	},
	"agnes_bird": {
		"title": "Agnes and the Bird",
		"text": "Agnes Cole says the bird comes at night: beaked mask, black gloves, small gentle hands. It makes her drink something bitter and hums a song in a tongue she doesn't know. It smells of warm crust and rosemary.",
		"kind": Kind.TESTIMONY, "about": [],
	},
	# ------------------------------------------------------------------ books
	"book_pestilence": {
		"title": "A Treatise on the Pestilence",
		"text": "A plague physician wears a waxed coat, gloves and a beaked mask. The beak is packed with rosemary, cloves, juniper, mint and camphor -- each physician fills their own. A true physician gives angelica and wormwood against the fever.",
		"kind": Kind.BOOK, "about": [],
	},
	"book_salerno": {
		"title": "The Salernitan Rule of Health",
		"text": "Written at the medical school of Salerno, by the sea. Unlike Paris or Bologna, Salerno teaches women -- the 'Ladies of Salerno' are famed for treating fevers among the poor. There is flour pressed between the pages.",
		"kind": Kind.BOOK, "about": [],
	},
	"book_herbal": {
		"title": "The Herbal",
		"text": "Nightshade and foxglove are deadly; quacks sell them to 'sweat out' fevers and kill more than they cure. Angelica ('root of the Holy Ghost') and wormwood are true remedies against the pestilence. Caraway and aniseed settle the belly and are loved by bakers -- of no use against plague.",
		"kind": Kind.BOOK, "about": [],
	},
	"book_bakers": {
		"title": "Rule of the Bakers' Guild",
		"text": "Every master baker marks their loaves and accounts with the guild sign: a sheaf of wheat. Rye loaves are to be seeded with caraway and aniseed.",
		"kind": Kind.BOOK, "about": [],
	},
	"library_ledger": {
		"title": "The Library Lending Ledger",
		"text": "De Medicina (Celsus) -- 'E.V.', returned stained. Book of Hours -- a cross. On Anatomy -- a cross, NOT RETURNED. The Herbal -- a leaf. A Treatise on the Pestilence -- a sheaf of wheat. The Salernitan Rule of Health -- a sheaf of wheat, borrowed three times this winter.",
		"kind": Kind.BOOK, "about": ["edgar", "aldric", "mira", "beatrice"],
	},
	# -------------------------------------------- "A Harder Winter" level
	"renata_herb_satchel": {
		"title": "Renata's Satchel",
		"text": "The midwife carries angelica root and wormwood -- 'for a mother's fever and the cramping after,' she says. The same two herbs the old Herbal calls the sovereign remedy against the pestilence.",
		"kind": Kind.TESTIMONY, "about": ["renata"],
	},
	"cob_renata_sighting": {
		"title": "Cob's Sighting",
		"text": "The smith, Cob, says he saw Renata the midwife slip into the old Cole house after curfew, satchel in hand. No birth was due there that he ever heard of.",
		"kind": Kind.TESTIMONY, "about": ["renata"],
	},
	"renata_admits_slip": {
		"title": "A Long Silence",
		"text": "Confronted with Cob's account, Renata went still, then said only: 'Agnes Cole had no babe coming. Make of it what you like.' She did not deny it.",
		"kind": Kind.TESTIMONY, "about": ["renata"],
	},
	# --------------------------------------- "The Secret Passage" level
	"secret_passage": {
		"title": "A Hidden Way",
		"text": "Behind the library's shelf, a flagstone grinds aside to reveal a narrow passage and a hidden room beyond -- someone built this to stay unseen.",
		"kind": Kind.EVIDENCE, "about": ["anselm"],
	},
	"anselm_hidden_journal": {
		"title": "A Journal in a Secret Hand",
		"text": "Behind the false shelf: a journal in a neat Latin hand. Doses of angelica and wormwood, recorded by name and by date -- and every date matches a night the bell was not rung for a burial.",
		"kind": Kind.EVIDENCE, "about": ["anselm"],
	},
	"anselm_true_remedies": {
		"title": "A Locked Cabinet of Herbs",
		"text": "Bundles of angelica root and wormwood, freshly cut and carefully labelled -- far more than one blind old monk could ever gather for himself.",
		"kind": Kind.EVIDENCE, "about": ["anselm"],
	},
	"anselm_secret_coat": {
		"title": "A Coat on a Hidden Peg",
		"text": "A waxed coat, gloves, and a spare beaked mask, its beak stuffed with rosemary and mint. The coat is cut small, for a stooped, slight frame.",
		"kind": Kind.EVIDENCE, "about": ["anselm"],
	},
	"anselm_candlelight": {
		"title": "A Steady Hand in the Dark",
		"text": "Hal mentions, almost in passing, that the library window burns long after curfew some nights -- and that whoever trims that wick does it with a far steadier hand than a blind man's.",
		"kind": Kind.TESTIMONY, "about": ["anselm"],
	},
}

var discovered: Array[String] = []
## clue_id -> game_hours when found
var found_at: Dictionary = {}
## suspect_id -> index into MARK_LABELS (the player's own verdict)
var marks: Dictionary = {}
## clue_id -> true once the player has opened that entry
var read: Dictionary = {}
## suspect_id -> number of failed accusations
var failed_accusations: Dictionary = {}


## Adds a clue if it isn't already known. Returns true if it was newly added.
func add_clue(clue_id: String) -> bool:
	if not CLUE_DB.has(clue_id):
		push_warning("JournalManager: unknown clue id '%s'" % clue_id)
		return false
	if discovered.has(clue_id):
		return false
	discovered.append(clue_id)
	found_at[clue_id] = GameManager.game_hours
	clue_discovered.emit(clue_id)
	return true


func has_clue(clue_id: String) -> bool:
	return discovered.has(clue_id)


func get_discovered_clue_ids() -> Array[String]:
	return discovered.duplicate()


func get_discovered_of_kind(kind: int) -> Array[String]:
	var result: Array[String] = []
	for id in discovered:
		if int(CLUE_DB[id].get("kind", Kind.EVIDENCE)) == kind:
			result.append(id)
	return result


func get_discovered_about(suspect_id: String) -> Array[String]:
	var result: Array[String] = []
	for id in discovered:
		if CLUE_DB[id].get("about", []).has(suspect_id):
			result.append(id)
	return result


## Clues a player may present against this villager: those that mention
## them, plus general background that isn't about anyone in particular.
func get_discovered_pertinent_to(suspect_id: String) -> Array[String]:
	var out: Array[String] = []
	for id in discovered:
		var about: Array = CLUE_DB[id].get("about", [])
		if about.is_empty() or about.has(suspect_id):
			out.append(id)
	return out


func is_unread(clue_id: String) -> bool:
	return discovered.has(clue_id) and not read.has(clue_id)


func mark_read(clue_id: String) -> void:
	read[clue_id] = true


func get_clue_data(clue_id: String) -> Dictionary:
	return CLUE_DB.get(clue_id, {})


func get_found_time_string(clue_id: String) -> String:
	if not found_at.has(clue_id):
		return ""
	var hours: float = found_at[clue_id]
	var day := int(floor((hours - GameManager.DAY_START_HOUR) / 24.0)) + 1
	var h := fposmod(hours, 24.0)
	return "Day %d, %02d:%02d" % [day, int(h), int((h - int(h)) * 60.0)]


func get_total_clue_count() -> int:
	return CLUE_DB.size()


func get_mark(suspect_id: String) -> int:
	return int(marks.get(suspect_id, 0))


func set_mark(suspect_id: String, mark: int) -> void:
	marks[suspect_id] = clampi(mark, 0, MARK_LABELS.size() - 1)
	marks_changed.emit()


func record_failed_accusation(suspect_id: String) -> void:
	failed_accusations[suspect_id] = int(failed_accusations.get(suspect_id, 0)) + 1


func get_failed_accusations(suspect_id: String) -> int:
	return int(failed_accusations.get(suspect_id, 0))


func get_total_failed_accusations() -> int:
	var total := 0
	for v in failed_accusations.values():
		total += int(v)
	return total


func reset() -> void:
	discovered.clear()
	found_at.clear()
	read.clear()
	marks.clear()
	failed_accusations.clear()
