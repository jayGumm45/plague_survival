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
	# -------------------------------------------- "The Port of Messina" level
	"padre_costantino": {"name": "Padre Costantino", "role": "the harbor priest"},
	"donna_isabella": {"name": "Donna Isabella", "role": "a Sicilian noblewoman"},
	"capitano_grimaldi": {"name": "Capitano Grimaldi", "role": "the Genoese ship's captain"},
	"notaio_ruggero": {"name": "Notaio Ruggero", "role": "the harbor notary"},
	"cecco": {"name": "Mastro Cecco", "role": "the baker"},
	"fra_benedetto": {"name": "Fra Benedetto", "role": "the ship's surgeon"},
	"agata": {"name": "Donna Agata", "role": "the herb-woman"},
	"pino": {"name": "Pino", "role": "the tavern keeper"},
	"nino": {"name": "Nino", "role": "a dockhand"},
	"turi": {"name": "Turi", "role": "a dockhand"},
	"cola": {"name": "Cola", "role": "the plague-pit digger"},
	"suor_maria": {"name": "Suor Maria", "role": "a nursing sister"},
	# -------------------------------------------- "The Bazaars of Almaliq" level
	"rashid": {"name": "Imam Rashid al-Din", "role": "a religious scholar"},
	"butrus": {"name": "Hakim Butrus", "role": "a physician"},
	"kulthum": {"name": "Umm Kulthum", "role": "a midwife"},
	"khalil": {"name": "Khalil", "role": "a baker"},
	"fatima": {"name": "Fatima", "role": "a cloth merchant"},
	"qaraja": {"name": "Sergeant Qaraja", "role": "a garrison soldier"},
	"ibrahim": {"name": "Ibrahim", "role": "a scribe"},
	"yusuf": {"name": "Yusuf al-Kashgari", "role": "a traveling pilgrim"},
	"idris": {"name": "Idris", "role": "a water-carrier"},
	"zaynab": {"name": "Zaynab", "role": "a weaver"},
	"marzuq": {"name": "Old Marzuq", "role": "the gatekeeper"},
	"dawud": {"name": "Dawud", "role": "the grave-digger"},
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
	# -------------------------------------------- "The Port of Messina" level
	# The Genoese galleys made landfall weeks ago; the harbor is still half
	# chaos, half quarantine. Twelve suspects, more evidence to cross-
	# reference than the original village ever needed, and the true healer
	# is the one person the harbor's own paperwork never bothered to name.
	"turi_sea_chest": {
		"title": "A Torn Page in a Dockhand's Chest",
		"text": "In the dockhands' shed, under a coil of tarred rope: a torn page from a surgeon's 'Chirurgia', margins crowded with careful Latin notes in a hand far steadier than a dockhand's trade should allow. A corked vial of citron-peel tincture is wedged beside it.",
		"kind": Kind.EVIDENCE, "about": ["turi"],
	},
	"beaked_mask_quay": {
		"title": "A Mask Among the Rope",
		"text": "Half-buried in a coil of tarred rope behind the dockhands' shed: a beaked mask, its leather dark with sea-damp. The beak is packed with rue, mastic and dried citron peel -- and the whole thing reeks faintly of pitch and tar.",
		"kind": Kind.EVIDENCE, "about": [],
	},
	"genoa_signet": {
		"title": "A Signet by the Cistern",
		"text": "A heavy brass signet, dropped near the market cistern: a galley under sail, the mark of a Genoese shipping house.",
		"kind": Kind.EVIDENCE, "about": ["capitano_grimaldi"],
	},
	"customs_manifest": {
		"title": "The Dogana's Cargo Manifest",
		"text": "A customs manifest for the galley 'San Giorgio': wool, alum, spiced wine -- and, underlined twice in a different ink, 'RATS DESTROYED BEFORE DOCKING, PER CAPTAIN'S OATH.' A notary's doubtful hand has added a question mark.",
		"kind": Kind.EVIDENCE, "about": ["capitano_grimaldi", "notaio_ruggero"],
	},
	"isabella_bribery_letter": {
		"title": "A Letter to the Notary",
		"text": "A letter in a fine hand, addressed to 'my dear Ruggero': '...the usual gift should see the Lanza name kept well off your quarantine rolls, as before. Burn this after reading, as always.' He didn't.",
		"kind": Kind.EVIDENCE, "about": ["donna_isabella", "notaio_ruggero"],
	},
	"benedetto_satchel_missing": {
		"title": "The Surgeon's Empty Satchel",
		"text": "Fra Benedetto's herb satchel, left hanging by his infirmary tent -- empty but for a few stray leaves of rue and citron peel. He swears it was full three nights ago.",
		"kind": Kind.EVIDENCE, "about": ["fra_benedetto"],
	},
	"cola_pit_tally": {
		"title": "The Fossore's Tally",
		"text": "Cola's chalked tally of the plague pit: the Grimaldi crew (most of them), the Lanza stable-hands, old Tessaro the fisherman. But three quarantined households came through alive: the Conti row-house, the Fera family, and Santuzza the refugee.",
		"kind": Kind.EVIDENCE, "about": [],
	},
	"santuzza_loaf": {
		"title": "A Loaf at the Quarantine Rope",
		"text": "Left just inside the rope marking Santuzza's quarantined doorway: a cloth-wrapped loaf, still warm, with a sprig of dried citron peel tucked into the knot.",
		"kind": Kind.EVIDENCE, "about": [],
	},
	"costantino_burned_scroll": {
		"title": "A Scroll in the Brazier",
		"text": "Among the ashes of the church brazier, a charred scroll fragment. You can just make out '...ANATOMIA...' and the seal of a Bolognese medical faculty.",
		"kind": Kind.EVIDENCE, "about": ["padre_costantino"],
	},
	"pino_gossip": {
		"title": "Pino's Gossip",
		"text": "Pino says Donna Isabella 'pays her coin to the right ears' to keep the Lanza name off the quarantine rolls, and that Fra Benedetto's candle burns in his infirmary tent long after every other light in the harbor is out.",
		"kind": Kind.TESTIMONY, "about": ["donna_isabella", "fra_benedetto"],
	},
	"pino_nino_alibi": {
		"title": "Pino on Nino",
		"text": "Pino says Nino drinks at his table every night without fail, loud and visible until Pino bars the door at curfew. Whatever else Nino is, he isn't sneaking anywhere after dark.",
		"kind": Kind.TESTIMONY, "about": ["nino"],
	},
	"nino_turi_sighting": {
		"title": "Nino's Sighting",
		"text": "Nino says his shed-mate Turi slips out most nights after the shed goes dark, always back by the dawn bell, smelling of tar and -- oddly -- citron peel. 'Sleeps in his boots half the time. Never asks why.'",
		"kind": Kind.TESTIMONY, "about": ["turi"],
	},
	"nino_suspects": {
		"title": "Nino's Suspicions",
		"text": "Nino would put his coin on the ship's surgeon -- 'he's got the learning for it' -- or the captain, 'hiding sick men below deck same as he hid the rats.'",
		"kind": Kind.TESTIMONY, "about": ["fra_benedetto", "capitano_grimaldi"],
	},
	"cecco_charity": {
		"title": "Cecco's Charity",
		"text": "Mastro Cecco bakes a few extra loaves each evening 'for whoever needs them' and leaves them at the bakery door after closing. He swears he's never once seen who actually carries them to the quarantined rows.",
		"kind": Kind.TESTIMONY, "about": ["cecco"],
	},
	"agata_suspicions": {
		"title": "Donna Agata's Suspicions",
		"text": "Agata suspects the ship's surgeon ('too many of his patients die quietly') or the captain ('a man who'd drown his own sick rather than be turned from port').",
		"kind": Kind.TESTIMONY, "about": ["fra_benedetto", "capitano_grimaldi"],
	},
	"benedetto_defends": {
		"title": "Fra Benedetto's Account",
		"text": "Benedetto swears his satchel was taken while he slept off a fever of his own. 'Some dockhand, probably -- they're in and out of that tent all day carrying the dead.' He doesn't say which one.",
		"kind": Kind.TESTIMONY, "about": ["fra_benedetto"],
	},
	"ruggero_suspects": {
		"title": "Notaio Ruggero's Suspicions",
		"text": "Ruggero deflects quickly toward 'that Genoese captain, hiding God knows what below his own deck' and 'the Lanza woman, who thinks her name buys her out of anything.' He does not mention his own ledger.",
		"kind": Kind.TESTIMONY, "about": ["capitano_grimaldi", "donna_isabella"],
	},
	"grimaldi_defends": {
		"title": "Capitano Grimaldi's Account",
		"text": "Grimaldi admits, grudgingly, that he ordered the sick crew kept below deck and the dead rats quietly over the side before docking -- 'or they'd have turned my whole galley back out to sea to rot.' Fear of the harbor master, he insists, not of being caught as any physician.",
		"kind": Kind.TESTIMONY, "about": ["capitano_grimaldi"],
	},
	"isabella_suspects": {
		"title": "Donna Isabella's Suspicions",
		"text": "Isabella waves a scented cloth and names 'that herb-woman, Agata -- who else grubs about with such things,' and 'the pit-digger, Cola -- who else would want the bodies to keep coming.'",
		"kind": Kind.TESTIMONY, "about": ["agata", "cola"],
	},
	"cola_suspects": {
		"title": "Cola's Suspicions",
		"text": "Cola points out that Padre Costantino is in every quarantined house before anyone else, giving rites, and that Fra Benedetto 'doses his patients with things no ship's surgeon ought to know so well.'",
		"kind": Kind.TESTIMONY, "about": ["padre_costantino", "fra_benedetto"],
	},
	"costantino_rites": {
		"title": "Padre Costantino's Rounds",
		"text": "Costantino gives last rites in every quarantined house along the harbor row. Most of the dying speak of a quiet, masked visitor in the night. Most he buries. A few live: the Conti row-house, the Fera family, Santuzza.",
		"kind": Kind.TESTIMONY, "about": ["padre_costantino"],
	},
	"costantino_suspects": {
		"title": "Padre Costantino's Suspicions",
		"text": "Costantino distrusts Agata's 'pagan cures' and mutters that Cola 'has grown too comfortable among the dead' for a Christian gravedigger.",
		"kind": Kind.TESTIMONY, "about": ["agata", "cola"],
	},
	"costantino_burned": {
		"title": "Costantino Burned the Scroll",
		"text": "Costantino admits he took a surgeon's anatomical scroll from a dead ship's clerk and burned it: 'A man who cuts open the dead to learn from them courts worse than plague. Let it be ash.'",
		"kind": Kind.TESTIMONY, "about": ["padre_costantino"],
	},
	"suor_maria_herbs": {
		"title": "Suor Maria's Satchel",
		"text": "The nursing sister carries rue and citron peel 'for the lazaretto's fevers, same as every sister here' -- the very herbs the old Herbal names as a true remedy against the pestilence.",
		"kind": Kind.TESTIMONY, "about": ["suor_maria"],
	},
	"suor_maria_alibi": {
		"title": "Suor Maria's Watch",
		"text": "Fra Benedetto confirms, almost annoyed to be asked, that Suor Maria is never alone at the lazaretto after dark -- the sisters watch each other's shifts by his own order, 'turn and turn about, every night without fail.'",
		"kind": Kind.TESTIMONY, "about": ["suor_maria"],
	},
	"santuzza_testimony": {
		"title": "Santuzza and the Visitor",
		"text": "Santuzza, recovering behind her quarantine rope, describes a small, quiet figure in a beaked mask who comes at night, makes her drink something bitter, and smells unmistakably of tar and citron peel -- 'like the men who unload the galleys.'",
		"kind": Kind.TESTIMONY, "about": [],
	},
	"customs_ledger": {
		"title": "The Dogana's Ledger of Fees",
		"text": "Every soul who does business through the harbor is entered here -- Capitano Grimaldi's docking fees, Donna Isabella's 'gift' beside Ruggero's own initials, Fra Benedetto's surgeon's stipend, even Mastro Cecco's guild tithe. Pages and pages of names. One dockhand's name never once appears: Turi's. Men like him aren't thought worth entering.",
		"kind": Kind.BOOK, "about": ["capitano_grimaldi", "donna_isabella", "notaio_ruggero", "fra_benedetto", "cecco"],
	},
	"portolan_manifest": {
		"title": "A Genoese Portolan and Cargo Register",
		"text": "A sea-chart of the eastern ports beside a register of what each galley carries and whom it answers to. A scrawled note in the margin, not in the clerk's hand: 'God have mercy on whoever is left to tend the sick when the ink runs out.'",
		"kind": Kind.BOOK, "about": [],
	},
	# --------------------------------------------- "The Bazaars of Almaliq" level
	# Winter 1345, in a Chagatai Khanate Silk Road city near one of the real,
	# scholarly-cited points of origin of the Black Death -- the Nestorian
	# graves at nearby Issyk-Kul record a sudden die-off in 1338-39, years
	# before the sickness is thought to have reached Caffa and then Europe.
	# Twelve suspects crowded into the alleys around the bazaar and the
	# mosque, and a secret healer who earns his freedom of the city by
	# carrying water, not by any trade worth suspecting.
	"secret_passage": {
		"title": "A Hidden Way",
		"text": "Behind a collapsed wall in an abandoned courtyard house, a loose course of mudbrick gives way to a narrow stair and a hidden cellar beyond -- someone built this to stay unseen.",
		"kind": Kind.EVIDENCE, "about": ["idris"],
	},
	"signet_ring_cairo": {
		"title": "A Signet Dropped in the Alley",
		"text": "A small silver ring, its face cut with a physician's mortar and pestle -- the mark the Bimaristan of Almaliq issues to its apprentices on completing their training. Whoever dropped it was never meant to still have it.",
		"kind": Kind.EVIDENCE, "about": [],
	},
	"fatima_stall_ledger": {
		"title": "Fatima's Stall Ledger",
		"text": "A cloth merchant's tidy accounts: bolts of linen and cotton sold by the cubit, indigo-dyed wool bought back from a weaver at a loss. Nothing in it smells of medicine -- only of a careful woman keeping her trade afloat in a dying city.",
		"kind": Kind.EVIDENCE, "about": ["fatima", "zaynab"],
	},
	"khalil_oven": {
		"title": "The Baker's Cold Oven",
		"text": "Khalil's oven, stone cold long after the muezzin's last call. No fire banked, no dough rising -- and no baker anywhere behind his own stall.",
		"kind": Kind.EVIDENCE, "about": ["khalil"],
	},
	"khalil_slate": {
		"title": "The Baker's Alms Tally",
		"text": "A board chalked with names of households owed a loaf 'for the sake of God' -- the old custom of charitable bread. Several names belong to houses the quarter had already given up for the sickness.",
		"kind": Kind.EVIDENCE, "about": ["khalil"],
	},
	"sultan_decree": {
		"title": "A Posted Decree",
		"text": "A crier's decree nailed to the mosque wall: the Khan has removed himself and his household to Qayaliq until God lifts the pestilence from this city. Almaliq is left to its amirs, its qadis, and whoever still has the nerve to walk its alleys at night.",
		"kind": Kind.BOOK, "about": [],
	},
	"idris_water_station": {
		"title": "A Water-Carrier's Station",
		"text": "Idris's water jars, lined up by the fountain, each one wiped clean. Tucked behind the last jar, out of sight of the street, a second waterskin -- this one smelling faintly of angelica, not of the river.",
		"kind": Kind.EVIDENCE, "about": ["idris"],
	},
	"souk_spice_sack": {
		"title": "A Sack in the Spice Souk",
		"text": "A merchant's sack stencilled with the mark of a Kashgar spice trader: cumin and coriander for cooking, and underneath, half-hidden, a false bottom holding dried wormwood and citron peel -- far more than any kitchen needs.",
		"kind": Kind.EVIDENCE, "about": [],
	},
	"mosque_registry": {
		"title": "The Mosque's Charity Registry",
		"text": "Imam Rashid's own hand, recording the waqf's alms: bread, coin and cloth given to the poor of the quarter, each name and each date entered faithfully. Nothing here is hidden -- it is the opposite of hiding, every gift recorded for God and the quarter both to see.",
		"kind": Kind.BOOK, "about": ["rashid"],
	},
	"book_qanun": {
		"title": "Al-Qanun fi al-Tibb",
		"text": "Ibn Sina's great Canon of Medicine: fevers are to be cooled, not sweated; angelica root and wormwood are named among the sovereign remedies against a pestilential air. Whoever last read this copy left a water-carrier's wet thumbprint on the margin.",
		"kind": Kind.BOOK, "about": ["idris"],
	},
	"book_tasrif": {
		"title": "Al-Tasrif",
		"text": "Al-Zahrawi's great surgical treatise, its pages on wound-dressing and the lancing of buboes worn soft from handling -- the handling of someone who returns to it again and again, not someone leafing through it once out of curiosity.",
		"kind": Kind.BOOK, "about": [],
	},
	"book_hisba": {
		"title": "A Manual of Market Regulation",
		"text": "A muhtasib's handbook on weights, measures and honest trade in the souk -- which spice-sellers may be trusted, which bakers short their customers, and a note in the margin on 'physicians who practice without the license of the chief hakim.'",
		"kind": Kind.BOOK, "about": ["butrus"],
	},
	"butrus_bench": {
		"title": "Hakim Butrus's Examination Bench",
		"text": "Butrus's public bench in the souk: lancets, a scale for weighing doses, a line of patients waiting in plain daylight. Everything here is done in the open, under a dozen watching eyes.",
		"kind": Kind.EVIDENCE, "about": ["butrus"],
	},
	"butrus_summons": {
		"title": "A Summons from the Citadel",
		"text": "A sealed note ordering Hakim Butrus to attend the Citadel after dark, 'on a matter of the amir's household, to be spoken of to no one.' It explains three nights the souk swore he'd vanished -- and has nothing at all to do with the alleys below.",
		"kind": Kind.EVIDENCE, "about": ["butrus"],
	},
	"qaraja_bimaristan_record": {
		"title": "A Roster from the Bimaristan",
		"text": "Sergeant Qaraja's old duty roster from his years guarding the Bimaristan of Almaliq: among the apprentice hakims dismissed after a patient's death under suspicious circumstances, one name stands out for how ordinary it now sounds -- Idris.",
		"kind": Kind.EVIDENCE, "about": ["idris", "qaraja"],
	},
	"ibrahim_burial_gap": {
		"title": "A Gap in the Burial Register",
		"text": "Ibrahim's careful burial register for the quarter, month by month -- except for a run of nights where households that should, by every account, have lost someone, simply did not. The gap matches no feast day, no holiday, nothing but someone else's work.",
		"kind": Kind.EVIDENCE, "about": [],
	},
	"marzuq_night_rounds": {
		"title": "The Gatekeeper's Night Log",
		"text": "Old Marzuq's log of who passes the quarter gate after the curfew drum: night-soil men, the watch, and -- again and again, every few nights -- 'the water-carrier, on his rounds,' waved through without a second look, same as always.",
		"kind": Kind.EVIDENCE, "about": ["idris", "marzuq"],
	},
	"dawud_tally": {
		"title": "The Grave-Digger's Chalk Tally",
		"text": "Dawud's tally of the dead, quarter by quarter -- and a handful of households that, against every expectation, never appear on it at all. He's dug for their neighbors on both sides.",
		"kind": Kind.EVIDENCE, "about": [],
	},
	"dawud_beaked_mask": {
		"title": "A Mask Among the Grave-Cloths",
		"text": "Half-buried among old burial shrouds at the edge of the cemetery: a plague mask in the old Latin style, its beak stuffed with dried citron and wormwood -- an odd thing to find in a Silk Road graveyard, further still from any grave-digger's own trade.",
		"kind": Kind.EVIDENCE, "about": [],
	},
	"zaynab_dye_ledger": {
		"title": "Zaynab's Dye Accounts",
		"text": "A weaver's dye ledger: indigo bought by the basket, her hands stained blue-black for weeks at a time as a plain mark of her trade -- not, as some in the quarter whisper, a healer's stained gloves.",
		"kind": Kind.EVIDENCE, "about": ["zaynab"],
	},
	"kulthum_basket": {
		"title": "Umm Kulthum's Basket",
		"text": "A midwife's basket: clean linen, a birthing stool's leather strap, and a modest pouch of fennel and fenugreek for laboring mothers -- an honest trade's tools, nothing stranger.",
		"kind": Kind.EVIDENCE, "about": ["kulthum"],
	},
	"yusuf_satchel": {
		"title": "Yusuf's Satchel",
		"text": "A pilgrim's worn satchel: a Qur'an, a water-stained itinerary from Kashgar to Mecca and back, and two foreign medical pamphlets picked up in a Tabriz market -- the satchel of a man who has simply seen a great deal of the world, not practiced in it.",
		"kind": Kind.EVIDENCE, "about": ["yusuf"],
	},
	"idris_hidden_journal": {
		"title": "A Hakim's Journal in a Water-Carrier's Hand",
		"text": "Behind the cellar's false brick: a journal recording doses of angelica and wormwood by name and by date, in a hand trained far beyond what any water-carrier is taught. Every date matches a night Dawud's tally stayed one name shorter than it should have.",
		"kind": Kind.EVIDENCE, "about": ["idris"],
	},
	"idris_remedy_cache": {
		"title": "A Cache of True Remedies",
		"text": "Bundles of angelica root and wormwood, carefully dried and labelled in the same hand as the hidden journal -- far more than one humble trade could ever need, or afford.",
		"kind": Kind.EVIDENCE, "about": ["idris"],
	},
	"idris_mask_coat": {
		"title": "A Coat on a Cellar Peg",
		"text": "A plain dark coat and a cloth mask stuffed with citron peel and wormwood, hanging on a peg beside a spare waterskin -- a healer's disguise built from a water-carrier's own ordinary belongings.",
		"kind": Kind.EVIDENCE, "about": ["idris"],
	},
	"rashid_almsgiving": {
		"title": "The Imam's Night Rounds",
		"text": "Rashid admits he walks the quarter himself after dark sometimes, delivering the waqf's alms quietly so the receiving household isn't shamed before its neighbors. 'Charity given loudly is charity half-spoiled,' he says.",
		"kind": Kind.TESTIMONY, "about": ["rashid"],
	},
	"rashid_suspects": {
		"title": "The Imam's Suspicions",
		"text": "Rashid wonders aloud about Hakim Butrus, 'a physician no one can account for on three separate nights,' and about the weaver Zaynab, 'whose hands are never clean of some strange stain.'",
		"kind": Kind.TESTIMONY, "about": ["butrus", "zaynab"],
	},
	"butrus_defense": {
		"title": "Butrus's Account",
		"text": "Pressed on his absences, Butrus grows tight-lipped: 'I attend whoever summons me, and some summonses are not mine to speak of.' He won't say the Citadel's name, only that it is not what the souk imagines.",
		"kind": Kind.TESTIMONY, "about": ["butrus"],
	},
	"butrus_suspects": {
		"title": "Butrus's Suspicions",
		"text": "Butrus, half joking and half not, nods toward Idris: 'A water-carrier goes everywhere a hakim can't, and nobody thinks to search a man carrying water.' He says it like a compliment, not an accusation.",
		"kind": Kind.TESTIMONY, "about": ["idris"],
	},
	"kulthum_remedies": {
		"title": "Umm Kulthum on Her Trade",
		"text": "Kulthum says plainly that a midwife who didn't know fennel from foxglove would have buried half the quarter's mothers by now. 'My medicine is for the living who are about to be born. Ask the water-carrier about the dying, if you want a healer.'",
		"kind": Kind.TESTIMONY, "about": ["kulthum", "idris"],
	},
	"kulthum_suspects": {
		"title": "Umm Kulthum's Suspicions",
		"text": "Kulthum says the scribe Ibrahim 'counts the dead too carefully for an honest man's comfort,' and that the gatekeeper Marzuq 'waves through at the curfew drum whoever he pleases, water-carrier or thief alike.'",
		"kind": Kind.TESTIMONY, "about": ["ibrahim", "marzuq"],
	},
	"khalil_gossip": {
		"title": "Khalil's Gossip",
		"text": "Everyone talks at the oven sooner or later, and Khalil repeats it all: the khan's own flight to Qayaliq, Butrus's mysterious nights, Zaynab's stained hands, and old Marzuq's habit of waving the water-carrier through the gate without so much as a glance.",
		"kind": Kind.TESTIMONY, "about": ["butrus", "zaynab", "marzuq"],
	},
	"khalil_suspects": {
		"title": "Khalil's Suspicions",
		"text": "If pressed, Khalil guesses at Hakim Butrus -- 'too many nights unaccounted for a man who treats the sick in broad daylight' -- or the pilgrim Yusuf, 'carrying foreign medicine books nobody here can even read.'",
		"kind": Kind.TESTIMONY, "about": ["butrus", "yusuf"],
	},
	"fatima_suspicions": {
		"title": "Fatima's Suspicions",
		"text": "Fatima suspects Zaynab -- 'her hands are stained like a healer's gloves, and she sells me back dyed wool at a loss, as if money means less to her than it should' -- or Imam Rashid, 'who walks the alleys after the drum beats curfew, charity or not.'",
		"kind": Kind.TESTIMONY, "about": ["zaynab", "rashid"],
	},
	"fatima_testimony": {
		"title": "Fatima on the Souk's Rumors",
		"text": "Fatima says half the souk whispers about Zaynab's indigo-stained hands, 'as if dye and medicine stain a woman's skin the same color.' She's sold Zaynab enough wool herself to know better.",
		"kind": Kind.TESTIMONY, "about": ["zaynab"],
	},
	"qaraja_duty": {
		"title": "Sergeant Qaraja's Duty",
		"text": "Qaraja says his watch keeps the quarter's gates and little else -- he hasn't the time, or frankly the learning, to play physician. He served years at the Bimaristan of Almaliq as a guard, though, and remembers more of it than he lets on.",
		"kind": Kind.TESTIMONY, "about": ["qaraja"],
	},
	"qaraja_suspects": {
		"title": "Sergeant Qaraja's Suspicions",
		"text": "Qaraja would look first at Hakim Butrus, 'a man with the learning and three nights he won't account for,' before he'd ever suspect a water-carrier of anything grander than carrying water.",
		"kind": Kind.TESTIMONY, "about": ["butrus"],
	},
	"ibrahim_testimony": {
		"title": "Ibrahim's Account",
		"text": "Ibrahim says he simply records what the quarter's households report to him -- births, deaths, and the occasional miracle he's long since stopped trying to explain. 'God is more generous some months than others. Or someone is.'",
		"kind": Kind.TESTIMONY, "about": [],
	},
	"ibrahim_suspects": {
		"title": "Ibrahim's Suspicions",
		"text": "Ibrahim points to the pilgrim Yusuf, 'who reads foreign medicine like scripture,' and to Imam Rashid, 'whose charity could easily carry more than bread to a crossed door after dark.'",
		"kind": Kind.TESTIMONY, "about": ["yusuf", "rashid"],
	},
	"yusuf_sighting": {
		"title": "Yusuf's Sighting",
		"text": "Yusuf, restless some nights with a traveler's habits, admits he once saw the water-carrier Idris slip into the ruined courtyard house near the mosque well after the curfew drum, moving like a man who knew exactly where his feet were going in the dark.",
		"kind": Kind.TESTIMONY, "about": ["idris"],
	},
	"yusuf_suspects": {
		"title": "Yusuf's Suspicions",
		"text": "Yusuf shrugs and says he's a stranger here, but if he had to guess, he'd look at Hakim Butrus first -- 'the only man in this quarter with a physician's excuse for anything he's asked about.'",
		"kind": Kind.TESTIMONY, "about": ["butrus"],
	},
	"zaynab_testimony": {
		"title": "Zaynab on Her Hands",
		"text": "Zaynab holds up her stained fingers without being asked. 'Indigo, not a healer's gloves. I've dyed wool since I was a girl. Ask Fatima how much of it she's sold for me.'",
		"kind": Kind.TESTIMONY, "about": ["zaynab", "fatima"],
	},
	"zaynab_suspects": {
		"title": "Zaynab's Suspicions",
		"text": "Zaynab thinks it's Umm Kulthum -- 'who else in this quarter already has every herb a healer would need, and a reason to be out at all hours' -- though she admits she has no proof beyond a midwife's basket.",
		"kind": Kind.TESTIMONY, "about": ["kulthum"],
	},
	"marzuq_testimony": {
		"title": "Old Marzuq's Account",
		"text": "Marzuq says he's kept this gate for eleven years and waves through whoever the curfew allows -- the watch, the night-soil men, and the water-carrier, 'who has more business with that gate at odd hours than any ten other men in this quarter put together, now that you mention it.'",
		"kind": Kind.TESTIMONY, "about": ["idris"],
	},
	"marzuq_suspects": {
		"title": "Old Marzuq's Suspicions",
		"text": "Marzuq would sooner suspect the scribe Ibrahim, 'who knows every death in this quarter before the family's finished weeping,' than any of the ordinary souls who pass his gate each night.",
		"kind": Kind.TESTIMONY, "about": ["ibrahim"],
	},
	"dawud_gossip": {
		"title": "Dawud's Gossip",
		"text": "Dawud, waist-deep in a fresh grave, says the dead tell him plenty if you know how to listen: Butrus's unexplained nights, the imam's alms that look a great deal like house calls, and a water-carrier who's awfully easy to overlook.",
		"kind": Kind.TESTIMONY, "about": ["butrus", "rashid"],
	},
	"dawud_suspects": {
		"title": "Dawud's Suspicions",
		"text": "Dawud says if he had to bet, he'd bet on Hakim Butrus -- 'a man with the learning, the herbs, and more unaccounted nights than a grave-digger has graves.'",
		"kind": Kind.TESTIMONY, "about": ["butrus"],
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

## ---------------------------------------- Almaliq background deaths (atmosphere)
## Purely atmospheric dread for the final level -- see _on_almaliq_day_changed
## below. These "obituary" entries are generated at runtime (the victim and
## wording vary per run), so they can't live in the CLUE_DB const above; they
## are kept here instead and merged into the clue lookups via _clue_entry(),
## so the existing journal UI (which only ever calls the public getters
## below, never CLUE_DB directly) displays them automatically. They always
## carry an empty "about" list, so they never attach to any suspect and never
## touch the mystery's suspect/clue logic.
var _dynamic_clues: Dictionary = {}
## npc_id -> true once that background villager has died. Permanent for the
## run; also doubles as the "can't kill the same villager twice" cap.
var plague_dead: Dictionary = {}


func _ready() -> void:
	GameManager.day_changed.connect(_on_almaliq_day_changed)
	GameManager.period_changed.connect(_on_almaliq_period_changed)


## Looks a clue up in CLUE_DB first, then in the runtime-generated
## _dynamic_clues (see above). Centralizes the "either dict" lookup so every
## getter below treats both kinds of clue identically.
func _clue_entry(clue_id: String) -> Dictionary:
	return CLUE_DB.get(clue_id, _dynamic_clues.get(clue_id, {}))


## Adds a clue if it isn't already known. Returns true if it was newly added.
func add_clue(clue_id: String) -> bool:
	if not CLUE_DB.has(clue_id) and not _dynamic_clues.has(clue_id):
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


## Deliberately excludes runtime-generated _dynamic_clues (see below) so
## this stays comparable to get_total_clue_count(), which excludes them too
## -- callers pair these two to show "X of Y clues found" and a death
## obituary must not make that ratio exceed the total.
func get_discovered_clue_ids() -> Array[String]:
	var result: Array[String] = []
	for id in discovered:
		if CLUE_DB.has(id):
			result.append(id)
	return result


func get_discovered_of_kind(kind: int) -> Array[String]:
	var result: Array[String] = []
	for id in discovered:
		if int(_clue_entry(id).get("kind", Kind.EVIDENCE)) == kind:
			result.append(id)
	return result


func get_discovered_about(suspect_id: String) -> Array[String]:
	var result: Array[String] = []
	for id in discovered:
		if _clue_entry(id).get("about", []).has(suspect_id):
			result.append(id)
	return result


## Clues a player may present against this villager: those that mention
## them, plus general background that isn't about anyone in particular.
func get_discovered_pertinent_to(suspect_id: String) -> Array[String]:
	var out: Array[String] = []
	for id in discovered:
		var about: Array = _clue_entry(id).get("about", [])
		if about.is_empty() or about.has(suspect_id):
			out.append(id)
	return out


func is_unread(clue_id: String) -> bool:
	return discovered.has(clue_id) and not read.has(clue_id)


func mark_read(clue_id: String) -> void:
	read[clue_id] = true


func get_clue_data(clue_id: String) -> Dictionary:
	return _clue_entry(clue_id)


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
	_dynamic_clues.clear()
	plague_dead.clear()


## -------------------------------------------- Almaliq background deaths
## Pure dread, no mystery impact: each dawn in Almaliq (level id "secret"),
## there's a modest chance one ambient, non-suspect villager has died in the
## night. Gated exactly like AudioManager.wanted_track()'s own "secret"
## check. GameManager.day_changed never fires for Day 1 (it only emits when
## the day actually changes), so the player's first morning is skipped for
## free.
const ALMALIQ_DEATH_LEVEL_ID := "secret"
const ALMALIQ_DEATH_CHANCE: float = 0.22
const ALMALIQ_DEATH_FLAVOR: Array[String] = [
	"Word reached you before the gate had properly opened: %s did not wake this morning.",
	"Another body was carried out near the caravanserai before the sun was fully up -- %s, the neighbors say, gone in the night.",
	"The criers had a new name to add to their count today: %s. No one saw it coming; no one ever does, this winter.",
	"By the time the muezzin's call had faded, %s's door had already been marked. The house was silent when the neighbors looked in.",
	"%s was well enough last evening to haggle over the price of bread. This morning the stall stood empty, and the news had already outrun the dawn.",
]


func _on_almaliq_day_changed(day: int) -> void:
	if LevelManager.current_level_id != ALMALIQ_DEATH_LEVEL_ID:
		return
	if day <= 1:
		return
	if randf() > ALMALIQ_DEATH_CHANCE:
		return
	var victim := _pick_almaliq_victim()
	if victim != null:
		_kill_almaliq_villager(victim)


## Eligible: an NPC in the "npc" group (so the physical scene decides who
## exists) whose npc_id is NOT a key of SUSPECTS -- i.e. never a suspect,
## never the secret healer, never a clue-giver's own suspect slot -- and who
## hasn't already died this run. Deliberately excludes anyone we can't be
## sure is plain background (if a node isn't in the "npc" group, or has no
## npc_id, it's simply never considered).
func _pick_almaliq_victim() -> Node:
	var eligible: Array[Node] = []
	for npc in get_tree().get_nodes_in_group("npc"):
		if not npc.has_method("vanish"):
			continue
		var id: String = str(npc.get("npc_id"))
		if id == "" or SUSPECTS.has(id) or plague_dead.has(id):
			continue
		if bool(npc.get("is_doctor")) or bool(npc.get("_vanished")):
			continue
		eligible.append(npc)
	if eligible.is_empty():
		return null
	return eligible[randi() % eligible.size()]


func _kill_almaliq_villager(npc: Node) -> void:
	var id: String = str(npc.get("npc_id"))
	var display: String = str(npc.get("display_name"))
	if display == "":
		display = "A villager"
	plague_dead[id] = true
	npc.vanish()
	var clue_id := "almaliq_death_%s" % id
	var flavor: String = ALMALIQ_DEATH_FLAVOR[randi() % ALMALIQ_DEATH_FLAVOR.size()] % display
	_dynamic_clues[clue_id] = {
		"title": "Word of %s" % display,
		"text": flavor,
		"kind": Kind.TESTIMONY,
		"about": [],
	}
	add_clue(clue_id)


## npc.gd's own vanish() only lasts until the next dawn/dusk (its
## `_on_period_changed` unconditionally clears `_vanished`), since it was
## built for the masked figure's temporary disappearance. To make a plague
## death permanent without touching npc.gd, every dead villager is
## re-vanished after every period change. Deferred so it runs after each
## npc's own `_on_period_changed` reset (both listen to the same signal;
## JournalManager connects first, in its own _ready(), so without
## deferring, our re-vanish would run before -- and be immediately undone
## by -- each NPC's reset).
func _on_almaliq_period_changed(_is_night: bool) -> void:
	if plague_dead.is_empty():
		return
	call_deferred("_reassert_almaliq_dead")


func _reassert_almaliq_dead() -> void:
	for npc in get_tree().get_nodes_in_group("npc"):
		if npc.has_method("vanish") and plague_dead.has(str(npc.get("npc_id"))):
			npc.vanish()
