extends RefCounted
class_name DialogueDatabase
## Static data store for every NPC's dialogue tree, plus "object" trees for
## things you examine (books, the oven, the brazier...). Not an autoload --
## referenced directly as DialogueDatabase.get_tree(npc_id) from anywhere,
## since class_name scripts are globally available in Godot 4.
##
## Tree format:
## {
##   "start": {...},             # shown during the day (or always, if no "night")
##   "night": {...},             # optional: shown instead of "start" at night
##   "node_id": {
##       "speaker": "Display Name",   # optional, falls back to the NPC's name
##       "text": "What they say.",
##       "give_clue": "clue_id",      # optional: granted when this node is shown
##       "choices": [
##           {
##               "text": "Player-facing choice text",
##               "next": "other_node_id",          # jump to this node
##               "action": "end" | "accuse" | "cure" | "vanish" | "rest_until" | "rest_for",
##               "hours": 20.0,                    # for rest_until (clock hour) / rest_for (duration)
##               "give_clue": "clue_id",           # grants a clue when picked
##               "requires_clue": "id" or [...],   # hidden until ALL are found
##               "requires_any_clue": [...],       # hidden until ANY is found
##               "requires_not_clue": "id",        # hidden once found
##               "requires_night": true,           # only at night
##               "requires_day": true,             # only by day
##           },
##       ],
##   },
## }
##
## A node with no choices (or none currently available) automatically gets
## an "End conversation" button from DialoguePanel.
##
## Accusations: an "accuse" choice starts a three-round confrontation in
## which the player presents one clue per round (see DialoguePanel). It
## succeeds only if the NPC has is_doctor = true in the level AND each
## presented clue is in that round's accepted list in DOCTOR_PROOF. On
## success the tree's "confess" node is shown; on failure, "accuse_fail".

static func get_tree(npc_id: String) -> Dictionary:
	return _TREES.get(npc_id, {})


static func get_object_tree(object_id: String) -> Dictionary:
	return _OBJECTS.get(object_id, {})


static func get_doctor_proof(npc_id: String) -> Array:
	return DOCTOR_PROOF.get(npc_id, [])


## The three questions every accused villager throws back at you. The same
## for everyone, so the wording never gives the answer away.
const CONFRONT_PROMPTS: Array[String] = [
	"\"A physician? Me? And where would someone like me have learned a physician's craft?\"",
	"\"Even if I had the learning -- what proof is there I've ever healed a single soul in this village?\"",
	"\"Anyone could hide behind a beaked mask. What puts ME inside it?\"",
]

## npc_id -> [round 1 accepted clues, round 2 accepted clues, round 3 accepted clues]
## Only consulted when the accused NPC actually has is_doctor = true.
const DOCTOR_PROOF: Dictionary = {
	"beatrice": [
		# Her medical learning: she signs with the bakers' wheat sheaf and
		# borrowed the Salernitan text; she came from Salerno.
		["library_ledger", "hal_beatrice", "book_salerno"],
		# The patients who lived are exactly the ones who took her bread.
		["delivery_slate", "beatrice_charity", "agnes_bird", "bread_on_doorstep"],
		# The mask was stuffed with baker's seed, and her oven is cold when the bird is out.
		["beaked_mask", "cold_oven", "caraway_sack"],
	],
	# ------------------------------------------------- "The Port of Messina" level
	"turi": [
		# His hidden medical learning: the torn surgeon's manual in his sea
		# chest, or the plain fact he appears in no harbor ledger at all --
		# everyone else does, which is itself a kind of hiding.
		["turi_sea_chest", "customs_ledger"],
		# The patients who lived, traced back through whoever actually
		# carried the bread and the cures to their doors.
		["santuzza_loaf", "santuzza_testimony", "cecco_charity", "cola_pit_tally"],
		# The mask itself: tar and citron on his shed-mate's account, the
		# mask found in the dockhands' own rope, and the surgeon's herbs
		# that went missing from right under the dockhands' noses.
		["beaked_mask_quay", "nino_turi_sighting", "benedetto_satchel_missing"],
	],
	# ------------------------------------------------- "The Bazaars of Almaliq" level
	"idris": [
		# His hidden medical learning: the journal behind the secret
		# passage, Qaraja's roster showing where he trained (and was
		# dismissed), and the gap his quiet treatments left in the
		# burial register.
		["idris_hidden_journal", "qaraja_bimaristan_record", "ibrahim_burial_gap"],
		# The pattern of his movements, traced through the gatekeeper's
		# night log and the grave-digger's tally, plus the remedy cache.
		["marzuq_night_rounds", "dawud_tally", "idris_remedy_cache"],
		# The disguise itself: the coat and mask in the cellar, and
		# Yusuf's own sighting of him slipping into the ruined house.
		["idris_mask_coat", "yusuf_sighting"],
	],
}

const _BACK := {"text": "(Back)", "next": "start"}

const _TREES: Dictionary = {
	# ------------------------------------------------------------------ BEATRICE
	"beatrice": {
		"start": {
			"speaker": "Beatrice",
			"text": "Ah, you look pale, love. Bread? It's all I've got to give these days -- though I keep a few loaves back for the poor souls in the crossed houses.",
			"choices": [
				{"text": "Heard anything strange lately?", "next": "gossip"},
				{"text": "You take bread to the quarantined houses?", "next": "charity"},
				{"text": "You look exhausted.", "next": "tired"},
				{"text": "What do you make of this healer in the bird mask?", "next": "bird"},
				{"text": "I found a ring by the well.", "next": "ring", "requires_clue": "signet_ring"},
				{"text": "Your oven was stone cold last night.", "next": "oven", "requires_clue": "cold_oven"},
				{"text": "People say you came from Salerno.", "next": "salerno", "requires_clue": "hal_beatrice"},
				{"text": "Accuse her of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"gossip": {
			"speaker": "Beatrice",
			"text": "Where to start? That apothecary, Edgar -- his window's lit all night, every night. What's a man alone need that much candle for? And Mira... she knows more about the fever than a hedge-witch ought to. I'd watch them both.",
			"give_clue": "beatrice_gossip",
			"choices": [_BACK],
		},
		"charity": {
			"speaker": "Beatrice",
			"text": "Someone has to. A loaf on every crossed doorstep each morning, and I chalk the names off on my slate so I don't miss anyone. Most take it. Jon Miller wouldn't -- said he'd have nothing but the priest's blessing. God rest him.",
			"give_clue": "beatrice_charity",
			"choices": [_BACK],
		},
		"tired": {
			"speaker": "Beatrice",
			"text": "Exhausted? I'm at my oven through the night, every night, love. Bread doesn't bake itself, and folk want it warm at dawn. That's all these circles under my eyes are.",
			"give_clue": "beatrice_bakes_nights",
			"choices": [_BACK],
		},
		"bird": {
			"speaker": "Beatrice",
			"text": "A healer in a bird's beak, creeping about after curfew? If it's real, God bless them. But I'd sooner believe in fairies. The dying see what they want to see.",
			"choices": [_BACK],
		},
		"ring": {
			"speaker": "Beatrice",
			"text": "A serpent round a staff? That's a healer's sign, isn't it? Ask the apothecary -- he's the sort to wear such things.",
			"choices": [_BACK],
		},
		"oven": {
			"speaker": "Beatrice",
			"text": "Cold? You must have come by while it was banked -- the fire sleeps an hour or two between batches. I was asleep on the flour sacks in the back. You've the fever in your head, love.",
			"choices": [_BACK],
		},
		"salerno": {
			"speaker": "Beatrice",
			"text": "(Her hands go still in the dough for a moment.) The south, yes. My father was a baker by the sea. That's a long time and a long road ago. Why does it matter?",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Beatrice",
			"text": "Me?! I've flour to my elbows and not a penny to my name. You've no proof of anything. Go and lie down before the fever eats the rest of your wits.",
			"choices": [_BACK],
		},
		"confess": {
			"speaker": "Beatrice",
			"text": "(She sets down the rolling pin and closes the shutters.) ...You've been thorough. Yes. I studied at Salerno, before a husband and his debts dragged me north. A baker can walk into any crossed house with a loaf and nobody thinks twice. And a loaf can carry more than flour.",
			"choices": [{"text": "Why hide it?", "next": "confess2"}],
		},
		"confess2": {
			"speaker": "Beatrice",
			"text": "Because a village that can't stop dying looks for someone to burn. Every one I couldn't save would be laid at my door. Here -- angelica, wormwood, and something of my own. Drink all of it tonight. And never speak my name to the priest.",
			"choices": [{"text": "Take the vial", "action": "cure"}],
		},
	},

	# --------------------------------------------------------------------- EDGAR
	"edgar": {
		"start": {
			"speaker": "Edgar",
			"text": "Another sick soul at my door. I sell remedies, I don't work miracles. What do you want?",
			"choices": [
				{"text": "Do you know anything about the secret healer?", "next": "deflect"},
				{"text": "What do you sell for the plague?", "next": "remedy"},
				{"text": "Is this ring yours?", "next": "ring", "requires_clue": "signet_ring"},
				{"text": "Why does your candle burn all night?", "next": "candle", "requires_any_clue": ["beatrice_gossip", "hal_suspects"]},
				{"text": "Your customers keep dying.", "next": "dying", "requires_any_clue": ["edgar_batch_notes", "tomas_burials"]},
				{"text": "You borrowed a medical book from the library.", "next": "celsus", "requires_any_clue": ["anselm_suspects", "library_ledger"]},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"night": {
			"speaker": "Edgar",
			"text": "What -- who's there? Keep your voice down! I'm... making a house call. These people need my tincture, and they'll pay what they can. Someone in this village has to try.",
			"give_clue": "edgar_night_trade",
			"choices": [
				{"text": "Are you the healer in the bird mask?", "next": "night_bird"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"night_bird": {
			"speaker": "Edgar",
			"text": "Me? In that ridiculous beak? I've seen the thing -- down by the south road, earlier. Short. Quick on its feet. If I knew who was under it, I'd have their recipe and be a rich man.",
			"choices": [{"text": "(Back)", "next": "night"}],
		},
		"deflect": {
			"speaker": "Edgar",
			"text": "If I knew who, I'd have their recipe. Ask that herb-woman, Mira -- she undercuts me with weeds that work a little too well. Or the priest. Always first into the sick-houses, always first to know who's dying.",
			"give_clue": "edgar_suspects",
			"choices": [_BACK],
		},
		"remedy": {
			"speaker": "Edgar",
			"text": "Tincture of Vance. Nightshade and foxglove, in careful measure, to sweat the poison out. Two shillings a vial. Many swear by it.",
			"choices": [_BACK],
		},
		"ring": {
			"speaker": "Edgar",
			"text": "My guild ring! The serpent and staff -- every apothecary in the guild wears one, it's no physician's mark. I must have lost it drawing water. Give it here.",
			"give_clue": "edgar_ring",
			"choices": [_BACK],
		},
		"candle": {
			"speaker": "Edgar",
			"text": "I leave a candle in the window so thieves think I'm home. Where I go after dark is my own business.",
			"choices": [_BACK],
		},
		"dying": {
			"speaker": "Edgar",
			"text": "(His jaw tightens.) The Pikes were too far gone. The Hollands waited too long. Miller... I'm trying! The tincture should work. The old books say it should work.",
			"choices": [_BACK],
		},
		"celsus": {
			"speaker": "Edgar",
			"text": "Celsus, yes. I can read a little Latin -- enough to know the physicians of old had no better answer than I do. I spilled tincture on it. I paid the monk for the damage.",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Edgar",
			"text": "Accuse me in front of the whole village, would you? On that? If I could truly cure the plague, do you think I'd still be poor?",
			"choices": [_BACK],
		},
	},

	# ---------------------------------------------------------------------- MIRA
	"mira": {
		"start": {
			"speaker": "Mira",
			"text": "Herbs for your fever? I've little left. Everyone wants a cure, and all I can make is tea.",
			"choices": [
				{"text": "Who's been buying herbs lately?", "next": "buyers"},
				{"text": "Who do you think the secret healer is?", "next": "suspect"},
				{"text": "You know a lot about herbs. Is it you?", "next": "self"},
				{"text": "Would caraway or aniseed help against the plague?", "next": "seeds", "requires_any_clue": ["beaked_mask", "caraway_sack"]},
				{"text": "Who pays you in bread?", "next": "bread", "requires_clue": "mira_ledger"},
				{"text": "Accuse her of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"night": {
			"speaker": "Mira",
			"text": "(She stares into her cup by the tavern fire.) Leave me be. I've come here every night since Elsbeth died. Hal keeps the fire warm and doesn't ask questions.",
			"choices": [
				{"text": "Who do you think the secret healer is?", "next": "suspect"},
				{"text": "Accuse her of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"buyers": {
			"speaker": "Mira",
			"text": "Edgar buys nightshade and foxglove by the basket. He'll kill someone with it -- if he hasn't already. As for the rest, it's in my ledger on the table. I don't gossip about honest customers.",
			"give_clue": "mira_buyers",
			"choices": [_BACK],
		},
		"suspect": {
			"speaker": "Mira",
			"text": "If I had to guess? Edgar has the herbs, and old Brother Anselm has the books. A monk who reads Latin medicine all day long... I'd look there.",
			"give_clue": "mira_suspects",
			"choices": [_BACK],
		},
		"self": {
			"speaker": "Mira",
			"text": "If I could cure this, my sister would still be alive. We buried Elsbeth eight days ago. I gave her every remedy I know.",
			"choices": [_BACK],
		},
		"seeds": {
			"speaker": "Mira",
			"text": "Caraway? Aniseed? For a bellyache, maybe. Against the pestilence they're useless. I don't even stock them -- bakers use them in rye loaves.",
			"give_clue": "mira_seeds",
			"choices": [_BACK],
		},
		"bread": {
			"speaker": "Mira",
			"text": "I never see them. Angelica, wormwood, rosemary -- I leave a bundle on the sill at dusk, and at dawn there's coin under a fresh loaf. Whoever it is, they know exactly what they're asking for.",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Mira",
			"text": "My sister died in my arms while I poured every remedy I know into her. Don't you DARE call me a healer.",
			"choices": [_BACK],
		},
	},

	# --------------------------------------------------------------------- TOMAS
	"tomas": {
		"start": {
			"speaker": "Old Tomas",
			"text": "Digging graves is honest work, even in plague years. Busy work, too. What do you want?",
			"choices": [
				{"text": "How many have you buried?", "next": "burials"},
				{"text": "Who do you suspect is the secret healer?", "next": "suspect"},
				{"text": "There's a beaked mask in your shed.", "next": "mask", "requires_clue": "beaked_mask"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"night": {
			"speaker": "Old Tomas",
			"text": "(He leans on his spade by an open grave, lantern at his feet.) I bury at night, so the living don't have to watch. You're out late. Careful -- the bird walks this time of night.",
			"choices": [
				{"text": "You've seen the bird?", "next": "night_bird"},
				{"text": "How many have you buried?", "next": "burials_n"},
				{"text": "There's a beaked mask in your shed.", "next": "mask_n", "requires_clue": "beaked_mask"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"night_bird": {
			"speaker": "Old Tomas",
			"text": "Saw it not an hour ago, going down the south road toward the Cole house. Small thing. Came no higher than my shoulder. Didn't walk like a man.",
			"give_clue": "tomas_night_bird",
			"choices": [{"text": "(Back)", "next": "night"}],
		},
		"burials": {
			"speaker": "Old Tomas",
			"text": "I keep a tally. The Pikes -- all four. The Hollands. Jon Miller, last week. But here's the odd thing: three crossed houses came through it. Agnes Cole down the south road, the Fletchers, and the Widow Mott. Never seen the like in forty years of digging.",
			"give_clue": "tomas_burials",
			"choices": [_BACK],
		},
		"burials_n": {
			"speaker": "Old Tomas",
			"text": "The Pikes -- all four. The Hollands. Jon Miller. But Agnes Cole, the Fletchers and the Widow Mott came through alive. Somebody's doing something right.",
			"give_clue": "tomas_burials",
			"choices": [{"text": "(Back)", "next": "night"}],
		},
		"suspect": {
			"speaker": "Old Tomas",
			"text": "The priest studied in Paris before he took orders. They teach physic there, don't they? And Edgar sells enough 'cures' to keep me digging till Michaelmas.",
			"give_clue": "tomas_suspects",
			"choices": [_BACK],
		},
		"mask": {
			"speaker": "Old Tomas",
			"text": "Aye, and before you start -- I FOUND it. Stuffed in the compost heap behind the graveyard wall, one lens cracked. Whoever wears the beak threw that one out and made another. Thought it might be worth something.",
			"give_clue": "tomas_found_mask",
			"choices": [_BACK],
		},
		"mask_n": {
			"speaker": "Old Tomas",
			"text": "Found it in the compost heap behind this very wall, lens cracked. The bird's wearing a new one now -- I've seen it.",
			"give_clue": "tomas_found_mask",
			"choices": [{"text": "(Back)", "next": "night"}],
		},
		"accuse_fail": {
			"speaker": "Old Tomas",
			"text": "Ha! I bury folk, I don't save them. Look to the living, not the gravedigger -- and mind you don't end up in one of my holes.",
			"choices": [_BACK],
		},
	},

	# -------------------------------------------------------------------- ALDRIC
	"aldric": {
		"start": {
			"speaker": "Father Aldric",
			"text": "Bless you, child. These are dark days -- the pestilence spares no one. What troubles you?",
			"choices": [
				{"text": "Have you heard of a secret healer?", "next": "doctor_talk"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "They say you studied in Paris.", "next": "paris", "requires_clue": "tomas_suspects"},
				{"text": "I found a burned book in your brazier.", "next": "burned", "requires_clue": "burned_book"},
				{"text": "You never returned 'On Anatomy' to the library.", "next": "burned", "requires_any_clue": ["anselm_suspects", "library_ledger"], "requires_not_clue": "aldric_burned"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"night": {
			"speaker": "Father Aldric",
			"text": "(He rises from his knees before the altar.) You should be abed, child. I keep vigil for the dying -- and go to them when the bell is rung. Tonight, so far, it has not been rung.",
			"choices": [
				{"text": "Have you heard of a secret healer?", "next": "doctor_talk"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "I found a burned book in your brazier.", "next": "burned", "requires_clue": "burned_book"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"doctor_talk": {
			"speaker": "Father Aldric",
			"text": "I give last rites in every crossed house. The dying whisper of a 'bird' that comes in the night. Most of them I bury. A few live -- Agnes Cole, the Fletchers, the Widow Mott. God's mercy, I tell myself. I pray it is an angel, and fear it is something else.",
			"give_clue": "aldric_rites",
			"choices": [_BACK],
		},
		"suspect": {
			"speaker": "Father Aldric",
			"text": "I keep my suspicions for God's ears... but Mira trades in pagan herb-craft, and Tomas keeps a devil's beak hanging in his shed. I have seen it with my own eyes.",
			"give_clue": "aldric_suspects",
			"choices": [_BACK],
		},
		"paris": {
			"speaker": "Father Aldric",
			"text": "Theology, child, at Paris. I sat through one term of physic before I knew my calling -- enough to learn that physic kills as many as it saves. I have not touched it since.",
			"choices": [_BACK],
		},
		"burned": {
			"speaker": "Father Aldric",
			"text": "'On Anatomy.' Yes. I borrowed it from Brother Anselm and fed it to the fire. It teaches men to cut open the dead. Some knowledge should be ashes. I will pay the library for it.",
			"give_clue": "aldric_burned",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Father Aldric",
			"text": "Me? A physician? I bury the dead, child, I do not heal them. You are mistaken -- and your time is short. Look elsewhere, and look more carefully.",
			"choices": [_BACK],
		},
	},

	# -------------------------------------------------------------------- ANSELM
	"anselm": {
		"start": {
			"speaker": "Brother Anselm",
			"text": "Eh? Speak up, and come closer -- my eyes are nearly gone. Welcome to the library. Touch the books gently; they are older than both of us.",
			"choices": [
				{"text": "What books do you have on medicine?", "next": "books"},
				{"text": "Who borrows the medical books?", "next": "borrowers"},
				{"text": "Who do you suspect is the secret healer?", "next": "suspect"},
				{"text": "Are YOU the secret healer?", "next": "self"},
				{"text": "Whose mark is the sheaf of wheat?", "next": "sheaf", "requires_clue": "library_ledger"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"books": {
			"speaker": "Brother Anselm",
			"text": "On the east shelf: a Treatise on the Pestilence, and the Salernitan Rule of Health. The Herbal is on the north wall. The bakers' guild left their Rule with me for safekeeping -- south wall. And the lending ledger lies on the lectern. Read what you like.",
			"choices": [_BACK],
		},
		"borrowers": {
			"speaker": "Brother Anselm",
			"text": "Folk sign the ledger with their mark -- few here can write. The cross is Father Aldric. 'E.V.' is Edgar Vance. Mira draws a little leaf. The others... I can't tell any more. My eyes, you see. Read the ledger yourself.",
			"give_clue": "anselm_marks",
			"choices": [_BACK],
		},
		"suspect": {
			"speaker": "Brother Anselm",
			"text": "Edgar borrowed Celsus and brought it back stained and dog-eared. And the Father took 'On Anatomy' and never returned it at all. A priest with a book on cutting corpses, hmm?",
			"give_clue": "anselm_suspects",
			"choices": [_BACK],
		},
		"self": {
			"speaker": "Brother Anselm",
			"text": "Child, I can barely find my own spoon. I haven't set foot outside this room since the snow. Ask Hal -- he sends my supper over.",
			"choices": [_BACK],
		},
		"sheaf": {
			"speaker": "Brother Anselm",
			"text": "A sheaf? Someone quiet. Came in winter evenings, read by the window, and paid the reading-fee in -- what was it -- something warm. I never saw the face clearly. Guild folk use such marks, I think.",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Brother Anselm",
			"text": "Me? Prowling the crossed houses at night, blind as I am? I'd fall in the first ditch. You are grasping at shadows.",
			"choices": [_BACK],
		},
	},

	# ----------------------------------------------------------------------- HAL
	"hal": {
		"start": {
			"speaker": "Hal",
			"text": "Welcome to the Crossed Bones. Ale's thin and the company's grim. Cot's in the corner if you need rest -- costs nothing these days. What'll it be?",
			"choices": [
				{"text": "Tell me about the villagers.", "next": "people"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"night": {
			"speaker": "Hal",
			"text": "Late one, eh? Curfew's rung, but I don't turn anyone away. Not these days.",
			"choices": [
				{"text": "Tell me about the villagers.", "next": "people"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"people": {
			"speaker": "Hal",
			"text": "Everybody drinks here sooner or later, and everybody talks. Who d'you want to know about?",
			"choices": [
				{"text": "Beatrice the baker", "next": "about_beatrice"},
				{"text": "Mira the herbalist", "next": "about_mira"},
				{"text": "Father Aldric", "next": "about_aldric"},
				{"text": "Edgar the apothecary", "next": "about_edgar"},
				{"text": "Old Tomas", "next": "about_tomas"},
				{"text": "Brother Anselm", "next": "about_anselm"},
				{"text": "(Back)", "next": "start"},
			],
		},
		"about_beatrice": {
			"speaker": "Hal",
			"text": "Bea? Came up from the south years back -- Salerno way, she says, near the sea. Sharp as a tack. Mutters Latin to herself when she's kneading, if you can believe it. Bakes the best rye in the county, when she bothers.",
			"give_clue": "hal_beatrice",
			"choices": [{"text": "(Back)", "next": "people"}],
		},
		"about_mira": {
			"speaker": "Hal",
			"text": "Poor Mira. She's sat by my fire every night since her sister passed. Doesn't leave till I bar the door at dawn. Some nights I throw a blanket over her.",
			"give_clue": "hal_mira_alibi",
			"choices": [{"text": "(Back)", "next": "people"}],
		},
		"about_aldric": {
			"speaker": "Hal",
			"text": "The Father's out among the crossed houses every night the bell rings. Who walks into a sick-house willingly? Either a saint or a physician, I say. Maybe both.",
			"give_clue": "hal_suspects",
			"choices": [{"text": "(Back)", "next": "people"}],
		},
		"about_edgar": {
			"speaker": "Hal",
			"text": "Edgar sells poison in a pretty bottle, if you ask me. His candle burns all night, but I've seen him slinking along the west road after dark with his satchel. Up to something.",
			"give_clue": "hal_suspects",
			"choices": [{"text": "(Back)", "next": "people"}],
		},
		"about_tomas": {
			"speaker": "Hal",
			"text": "Tomas drinks his ale at noon and digs his holes at night. Harmless, unless you're already dead.",
			"give_clue": "hal_others",
			"choices": [{"text": "(Back)", "next": "people"}],
		},
		"about_anselm": {
			"speaker": "Hal",
			"text": "The old monk? Blind as a mole. Hasn't left his books since the snow -- I send his supper over myself.",
			"give_clue": "hal_others",
			"choices": [{"text": "(Back)", "next": "people"}],
		},
		"accuse_fail": {
			"speaker": "Hal",
			"text": "(He laughs until he coughs.) Me? I can't heal a hangover. Have a drink and think it through again.",
			"choices": [_BACK],
		},
	},

	# --------------------------------------------------------------------- AGNES
	"agnes": {
		"start": {
			"speaker": "Agnes Cole",
			"text": "(A thin woman lies propped on a straw pallet. Her fever has broken, though she is very weak.) ...You're not the bird. The bird comes later.",
			"choices": [
				{"text": "Who is the bird?", "next": "bird"},
				{"text": "Did you ever see a face?", "next": "face", "requires_clue": "agnes_bird"},
				{"text": "What have you been eating?", "next": "eating"},
				{"text": "Rest, Agnes.", "action": "end"},
			],
		},
		"bird": {
			"speaker": "Agnes Cole",
			"text": "It comes at night. A beaked mask, black gloves. Small hands -- gentle. It makes me drink something bitter, then hums a little song in a tongue I don't know. It smells of... warm crust. And rosemary.",
			"give_clue": "agnes_bird",
			"choices": [_BACK],
		},
		"face": {
			"speaker": "Agnes Cole",
			"text": "Never. It's always gone before I wake properly. But it asks every night whether I've eaten all my bread. Fusses over it, like my mother did.",
			"choices": [_BACK],
		},
		"eating": {
			"speaker": "Agnes Cole",
			"text": "Whatever's left on the step. Bread, mostly. Some kind soul leaves a loaf every morning. I couldn't keep it down at first. Now I'm always hungry.",
			"choices": [_BACK],
		},
	},

	# ---------------------------------------------------------- PADRE COSTANTINO
	# "The Port of Messina" level only -- the original village never instances him.
	"padre_costantino": {
		"start": {
			"speaker": "Padre Costantino",
			"text": "(The harbor priest looks hollowed out, his cassock smelling of brazier-smoke and the sea.) God's business doesn't pause for a plague ship. What is it?",
			"choices": [
				{"text": "What have you seen among the quarantined?", "next": "rites"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "What's this about a burned scroll?", "next": "burned", "requires_clue": "costantino_burned_scroll"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"rites": {
			"speaker": "Padre Costantino",
			"text": "Last rites in every quarantined house on the harbor row. Most of the dying speak of a quiet masked visitor in the night before I ever get there. Most I bury. A few live -- the Conti row-house, the Fera family, the girl Santuzza.",
			"give_clue": "costantino_rites",
			"choices": [_BACK],
		},
		"suspect": {
			"speaker": "Padre Costantino",
			"text": "I distrust that herb-woman Agata and her pagan cures. And Cola has grown far too comfortable among the dead for a Christian gravedigger.",
			"give_clue": "costantino_suspects",
			"choices": [_BACK],
		},
		"burned": {
			"speaker": "Padre Costantino",
			"text": "I took it from a dead ship's clerk and burned it myself. A man who cuts open the dead to learn from them courts worse than plague. Let it be ash, and let that be the end of it.",
			"give_clue": "costantino_burned",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Padre Costantino",
			"text": "I bury the dead and comfort the dying. You'd accuse a priest of playing physician behind God's back?",
			"choices": [_BACK],
		},
	},

	# ------------------------------------------------------------ DONNA ISABELLA
	"donna_isabella": {
		"start": {
			"speaker": "Donna Isabella",
			"text": "(She presses a scented cloth to her nose, keeping well clear of you.) I don't make a habit of speaking with men who smell of the sickness. Be quick.",
			"choices": [
				{"text": "Your house never appears on the quarantine rolls.", "next": "confronted", "requires_clue": "isabella_bribery_letter"},
				{"text": "What do you make of the harbor?", "next": "dismiss"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Accuse her of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"confronted": {
			"speaker": "Donna Isabella",
			"text": "(Her composure slips, just for a breath.) A small gift to a harbor notary is hardly a crime. Everyone of consequence does the same. You'll find no healer's secret in my coin purse, only sense.",
			"choices": [_BACK],
		},
		"dismiss": {
			"speaker": "Donna Isabella",
			"text": "A rabble of sailors, refugees and corpses, and not nearly enough men of quality to keep order. I count the days until I may leave for my villa in the hills and never smell this quay again.",
			"choices": [_BACK],
		},
		"suspect": {
			"speaker": "Donna Isabella",
			"text": "That herb-woman, Agata -- who else grubs about with roots and leaves like a peasant witch? Or the pit-digger, Cola -- who else would want the bodies to keep coming?",
			"give_clue": "isabella_suspects",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Donna Isabella",
			"text": "I? Tending the sick with my own hands? You have mistaken me for a washerwoman.",
			"choices": [_BACK],
		},
	},

	# ------------------------------------------------------------ CAPITANO GRIMALDI
	"capitano_grimaldi": {
		"start": {
			"speaker": "Capitano Grimaldi",
			"text": "(He stands at the gangplank of the San Giorgio, arms crossed, watching the quay like he expects it to turn on him.) State your business, or let me see to my ship.",
			"choices": [
				{"text": "Tell me about your voyage.", "next": "voyage"},
				{"text": "Why is this manifest underlined twice?", "next": "rats", "requires_clue": "customs_manifest"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"voyage": {
			"speaker": "Capitano Grimaldi",
			"text": "Out of the Black Sea, three weeks with the pestilence already aboard before we ever saw the strait. I buried more of my own crew at sea than I brought ashore alive.",
			"choices": [_BACK],
		},
		"rats": {
			"speaker": "Capitano Grimaldi",
			"text": "(He goes quiet, then grim.) Aye -- I had the sick crew kept below and the dead rats put quietly over the side before we ever touched the quay. Or the harbor master turns the whole galley back out to rot at sea with everyone aboard. Fear of him, not of being caught as any physician.",
			"give_clue": "grimaldi_defends",
			"choices": [_BACK],
		},
		"suspect": {
			"speaker": "Capitano Grimaldi",
			"text": "The ship's surgeon has the learning for it, and the baker feeds half the quarantined row for reasons he won't explain. I'd look to either before a man of my own crew.",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Capitano Grimaldi",
			"text": "I've buried enough of my own crew at sea without you pinning a healer's mask on me for it. Off my gangplank.",
			"choices": [_BACK],
		},
	},

	# -------------------------------------------------------------- NOTAIO RUGGERO
	"notaio_ruggero": {
		"start": {
			"speaker": "Notaio Ruggero",
			"text": "(He doesn't look up from his ledgers.) Every soul who crosses this harbor passes through my book sooner or later. What do you need entered, or asked?",
			"choices": [
				{"text": "About your ledger...", "next": "ledger"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "I found a letter addressed to you.", "next": "confronted", "requires_clue": "isabella_bribery_letter"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"ledger": {
			"speaker": "Notaio Ruggero",
			"text": "Docking fees, guild tithes, quarantine rolls -- every fee and every exemption, all in my own hand. A harbor runs on paper as much as on tide.",
			"choices": [_BACK],
		},
		"suspect": {
			"speaker": "Notaio Ruggero",
			"text": "That Genoese captain, hiding God knows what below his own deck. Or the Lanza woman, who thinks her name buys her out of anything. I'd not look twice at anyone humbler.",
			"give_clue": "ruggero_suspects",
			"choices": [_BACK],
		},
		"confronted": {
			"speaker": "Notaio Ruggero",
			"text": "(He closes the ledger very carefully.) ...A notary's wage doesn't stretch far on its own. That is between myself and the Lanza household, and no one else's affair.",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Notaio Ruggero",
			"text": "I keep accounts, not cures. Whatever else you've found in my ledgers, you won't find a physician's hand there.",
			"choices": [_BACK],
		},
	},

	# ------------------------------------------------------------------- MASTRO CECCO
	"cecco": {
		"start": {
			"speaker": "Mastro Cecco",
			"text": "(Flour to his elbows, even now.) The ovens still need feeding whatever else burns in this town. Bread, or questions?",
			"choices": [
				{"text": "What do you do with your extra loaves?", "next": "charity"},
				{"text": "Who carries them to the quarantined rows?", "next": "unknown"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"charity": {
			"speaker": "Mastro Cecco",
			"text": "A few extra loaves each evening, left by the bakery door 'for whoever needs them.' A man can't eat his guild's good name, after all.",
			"give_clue": "cecco_charity",
			"choices": [_BACK],
		},
		"unknown": {
			"speaker": "Mastro Cecco",
			"text": "Truth told, I've never once seen who actually carries them off. They're simply gone by morning, and a few empty cloths left folded on my step in thanks.",
			"choices": [_BACK],
		},
		"suspect": {
			"speaker": "Mastro Cecco",
			"text": "I keep to my ovens and my own business. If I had to guess, I'd guess at someone with more reason than most to move about the quarantined rows unquestioned.",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Mastro Cecco",
			"text": "I bake bread, friend. If that's healing, half this harbor's grandmothers are secret physicians.",
			"choices": [_BACK],
		},
	},

	# ------------------------------------------------------------------ FRA BENEDETTO
	"fra_benedetto": {
		"start": {
			"speaker": "Fra Benedetto",
			"text": "(The ship's surgeon looks like he hasn't slept since the San Giorgio docked.) Speak quickly -- I've patients enough for three of me.",
			"choices": [
				{"text": "What happened to your satchel?", "next": "satchel"},
				{"text": "What about Suor Maria, alone at night?", "next": "maria"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"satchel": {
			"speaker": "Fra Benedetto",
			"text": "Taken while I slept off a fever of my own, three nights past. Some dockhand, probably -- they're in and out of my tent all day carrying the dead. I couldn't swear to which.",
			"give_clue": "benedetto_defends",
			"choices": [_BACK],
		},
		"maria": {
			"speaker": "Fra Benedetto",
			"text": "Suor Maria? Never alone after dark, by my own order -- the sisters watch each other's shifts at the lazaretto, turn and turn about, every night without fail. Whatever you suspect her of, she hasn't the hours free for it.",
			"give_clue": "suor_maria_alibi",
			"choices": [_BACK],
		},
		"suspect": {
			"speaker": "Fra Benedetto",
			"text": "I'd sooner suspect the captain, who hid sick men below his own deck, than any soul trying to help the dying.",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Fra Benedetto",
			"text": "I am the only surgeon this harbor has left, and you'd accuse me of hiding my own trade? I do it in plain sight, badly paid and thanked by no one.",
			"choices": [_BACK],
		},
	},

	# ------------------------------------------------------------------- DONNA AGATA
	"agata": {
		"start": {
			"speaker": "Donna Agata",
			"text": "(She's grinding something green and bitter-smelling.) Herbs, gossip, or trouble -- which did you come for?",
			"choices": [
				{"text": "What herbs do you keep?", "next": "herbs"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Accuse her of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"herbs": {
			"speaker": "Donna Agata",
			"text": "Rue for the belly, mastic for the gums, a little citron peel for whoever can stomach it. Common enough stock for a harbor herb-woman. No secrets here worth hanging me over.",
			"choices": [_BACK],
		},
		"suspect": {
			"speaker": "Donna Agata",
			"text": "I'd look to the ship's surgeon first -- too many of his patients die quietly for my liking -- or the captain, who'd drown his own sick sooner than be turned from port.",
			"give_clue": "agata_suspicions",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Donna Agata",
			"text": "I sell rue and mastic to anyone with a coin, openly, at my own stall. That's not a healer hiding -- that's a woman making a living.",
			"choices": [_BACK],
		},
	},

	# -------------------------------------------------------------------------- PINO
	"pino": {
		"start": {
			"speaker": "Pino",
			"text": "(The tavern's half-empty, but Pino still wipes the same mug.) Ale, or just ears? Either costs you something these days.",
			"choices": [
				{"text": "What's the gossip?", "next": "gossip"},
				{"text": "What about Nino?", "next": "nino"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"gossip": {
			"speaker": "Pino",
			"text": "Donna Isabella pays her coin to the right ears to keep the Lanza name off the quarantine rolls -- everyone on the quay knows it. And Fra Benedetto's candle burns in his tent long after every other light in the harbor's gone dark.",
			"give_clue": "pino_gossip",
			"choices": [_BACK],
		},
		"nino": {
			"speaker": "Pino",
			"text": "Nino drinks at my table every night without fail, loud enough to wake the dead themselves, until I bar the door at curfew myself. Whatever else that one is, he's not sneaking anywhere after dark.",
			"give_clue": "pino_nino_alibi",
			"choices": [_BACK],
		},
		"suspect": {
			"speaker": "Pino",
			"text": "I pour the ale and keep my opinions to myself. Harder to run a tavern once you've named half your custom a murderer.",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Pino",
			"text": "Me? I can't even cure a hangover. Go on, drink some water and sleep it off.",
			"choices": [_BACK],
		},
	},

	# -------------------------------------------------------------------------- NINO
	"nino": {
		"start": {
			"speaker": "Nino",
			"text": "(He's hauling crates off a lighter, sweat-soaked despite the cold.) Talk fast, I'm docked for an hour and the foreman counts every minute.",
			"choices": [
				{"text": "Seen anything odd?", "next": "sighting"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"night": {
			"speaker": "Nino",
			"text": "(He's three ales deep at Pino's table, loud as ever.) Off duty, off my feet, and not going anywhere till curfew drags me home. What is it?",
			"choices": [
				{"text": "Seen anything odd?", "next": "sighting"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"sighting": {
			"speaker": "Nino",
			"text": "My shed-mate Turi slips out most nights once the shed's gone dark, always back by the dawn bell, smelling of tar and -- oddly -- citron peel. Sleeps in his boots half the time. Never asks why, honestly. None of my business.",
			"give_clue": "nino_turi_sighting",
			"choices": [_BACK],
		},
		"suspect": {
			"speaker": "Nino",
			"text": "I'd put my coin on the ship's surgeon -- he's got the learning for it -- or the captain, hiding sick men below deck same as he hid the rats.",
			"give_clue": "nino_suspects",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Nino",
			"text": "Me, a healer? I can barely read my own name on the foreman's tally. Go lie down somewhere, the fever's cooking your wits.",
			"choices": [_BACK],
		},
	},

	# -------------------------------------------------------------------------- TURI
	# The secret healer of this level. A dockhand, once a surgeon's apprentice
	# in Genoa before debt and scandal put him on the galleys instead -- now
	# hiding the one skill that could get him hanged either as an unlicensed
	# quack or a witch, depending who's asking.
	"turi": {
		"start": {
			"speaker": "Turi",
			"text": "(He's coiling wet rope, not looking up.) If it's cargo you want hauled, find the foreman. I'm due a rest, same as any man.",
			"choices": [
				{"text": "Where do you sleep?", "next": "shed"},
				{"text": "Why do you smell of citron, out on the rope all day?", "next": "citron", "requires_clue": "nino_turi_sighting"},
				{"text": "Are you the secret healer?", "next": "self"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"night": {
			"speaker": "Turi",
			"text": "(He startles at your lantern, then forces himself still, a satchel half-hidden behind his leg.) Curfew's near. Say your business and let a tired man be.",
			"choices": [
				{"text": "Why do you smell of citron, out on the rope all day?", "next": "citron", "requires_clue": "nino_turi_sighting"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"shed": {
			"speaker": "Turi",
			"text": "The dockhands' shed, same as every man who hauls crates for his bread. Nothing grand about it. Why -- looking for somewhere to sleep yourself?",
			"choices": [_BACK],
		},
		"citron": {
			"speaker": "Turi",
			"text": "(A beat too long before he answers.) ...Chew it against the stink of the hold. Half the dockhands do. Ask Nino if you don't believe me.",
			"choices": [_BACK],
		},
		"self": {
			"speaker": "Turi",
			"text": "Me? A dockhand who can't afford a physician himself, playing physician to the whole harbor? That's a story for Pino's tavern, not for daylight.",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Turi",
			"text": "(Something flickers behind his eyes, then goes carefully blank.) A dockhand, healing? I can barely read my own name on the foreman's tally. Go find your physician somewhere grander than a rope shed.",
			"choices": [_BACK],
		},
		"confess": {
			"speaker": "Turi",
			"text": "(He sets the coiled rope down slowly, and for once looks straight at you.) ...All right. Yes. Three years a surgeon's apprentice in Genoa, before debt and a dead patient I didn't kill put me on the galleys instead, where no one asks a dockhand his letters. I couldn't watch this harbor die for want of what I already knew.",
			"choices": [{"text": "Why hide it, then?", "next": "confess2"}],
		},
		"confess2": {
			"speaker": "Turi",
			"text": "A dockhand who heals is either a witch or a quack to whoever's asking -- the guild hangs one, the church the other, and I'd rather keep my neck either way. Here. Citron, rue, and what I remember of my old master's craft. Drink it, and don't tell them where you got it.",
			"choices": [{"text": "Take the vial", "action": "cure"}],
		},
	},

	# -------------------------------------------------------------------------- COLA
	"cola": {
		"start": {
			"speaker": "Cola",
			"text": "(Waist-deep in the plague pit, he doesn't stop digging to talk.) Come to dig, or just to watch an old man work?",
			"choices": [
				{"text": "Tell me about the dead.", "next": "dead"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"dead": {
			"speaker": "Cola",
			"text": "More than I can chalk fast enough, some days. A few households surprise me, though -- come through alive when I'd have sworn I'd be digging for them within the week.",
			"choices": [_BACK],
		},
		"suspect": {
			"speaker": "Cola",
			"text": "Padre Costantino's in every quarantined house before anyone else, giving rites. And Fra Benedetto doses his patients with things no ship's surgeon ought to know so well.",
			"give_clue": "cola_suspects",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Cola",
			"text": "I bury them, friend, I don't save them. If I had a healer's trick in me, don't you think I'd have used it on myself first? My own cough's worse than half the pit.",
			"choices": [_BACK],
		},
	},

	# --------------------------------------------------------------------- SUOR MARIA
	"suor_maria": {
		"start": {
			"speaker": "Suor Maria",
			"text": "(She's changing a poultice with quick, practiced hands.) The lazaretto doesn't stop for visitors, but I can spare a moment. What is it?",
			"choices": [
				{"text": "What herbs do you carry?", "next": "herbs"},
				{"text": "Are you ever alone at night?", "next": "alone"},
				{"text": "Are you the secret healer?", "next": "self"},
				{"text": "Accuse her of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"herbs": {
			"speaker": "Suor Maria",
			"text": "Rue and citron peel, same as every sister here carries for the fevers. Nothing I keep hidden -- Fra Benedetto issues it to us himself, by the satchel-full.",
			"give_clue": "suor_maria_herbs",
			"choices": [_BACK],
		},
		"alone": {
			"speaker": "Suor Maria",
			"text": "Never, by the surgeon's own order -- we watch each other's shifts, turn and turn about, every night without fail. Ask him yourself if you doubt a nun's word.",
			"choices": [_BACK],
		},
		"self": {
			"speaker": "Suor Maria",
			"text": "I nurse the dying in plain sight, under a dozen other sisters' eyes, every hour God sends. Whoever you're hunting hides far better than that.",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Suor Maria",
			"text": "I haven't an hour unwatched to hide anything in, let alone a healer's secret. Ask the surgeon -- he keeps our watches himself.",
			"choices": [_BACK],
		},
	},

	# ------------------------------------------------------------------ SANTUZZA
	# A quarantined refugee, not a suspect -- her testimony is the match for
	# Nino's sighting of Turi.
	"santuzza": {
		"start": {
			"speaker": "Santuzza",
			"text": "(She sits just inside the quarantine rope, thinner than she should be, but breathing.) They say I should be dead by now. I keep telling them I'm not finished yet.",
			"choices": [
				{"text": "Who has been tending you?", "next": "visitor"},
				{"text": "Leave", "action": "end"},
			],
		},
		"visitor": {
			"speaker": "Santuzza",
			"text": "A small, quiet one, beaked and masked, comes at night and makes me drink something bitter. Smells of tar and citron peel -- like the men who unload the galleys, not like any physician I ever saw before the sickness.",
			"give_clue": "santuzza_testimony",
			"choices": [_BACK],
		},
	},

	# ------------------------------------------------------------------- AMBIENT
	# Flavor-only harbor folk -- no dialogue trees, no clues, no suspicion.
	# They exist to make the quay feel crowded, not to be interrogated.
	"enzo": {
		"start": {
			"speaker": "Enzo",
			"text": "(He hauls a crate off the San Giorgio without slowing.) Can't stop, friend -- the foreman docks our pay for every idle minute on the quay.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
	},
	"rizzo": {
		"start": {
			"speaker": "Rizzo",
			"text": "(Coiling rope at the quayside, eyeing the moored galleys warily.) Half of us would rather starve ashore than sail back out on that ship. God knows what else it's carrying.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
	},
	"donna_pietra": {
		"start": {
			"speaker": "Donna Pietra",
			"text": "(A refugee clutching a bundle of belongings, eyes fixed on the road inland.) We're walking to Catania, or Taormina, or anywhere the sickness hasn't reached yet. God willing, that's still somewhere.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
	},
	"micheli": {
		"start": {
			"speaker": "Micheli",
			"text": "(A boy, no older than ten, sits on an overturned crate watching the ships.) My papà says the big ship brought the sickness. I think it's just a ship. Ships don't do anything.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
	},
	"bando": {
		"start": {
			"speaker": "Bando the Crier",
			"text": "(He bellows toward the square, barely pausing for you.) By order of the harbor master -- no soul boards or leaves the quarantined row without the notary's seal! Let no one say Messina kept no order!",
			"choices": [{"text": "Leave", "action": "end"}],
		},
	},
	"peppe": {
		"start": {
			"speaker": "Peppe",
			"text": "(He mends a net that hasn't seen the water in days.) No one's buying fish while they're busy burying each other. Can't say I blame them.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
	},

	# ------------------------------------------------------------ MASKED FIGURE
	"masked_figure": {
		"start": {
			"speaker": "???",
			"text": "(A figure in a long waxed coat and a beaked mask straightens up from the doorway. Two glass eyes catch the light of your lantern. It is shorter than you expected -- slight, and very still.)",
			"choices": [
				{"text": "Wait! I have the fever -- please, help me!", "next": "flee"},
				{"text": "Who are you?", "next": "flee"},
			],
		},
		"flee": {
			"speaker": "???",
			"text": "(The figure hesitates. Then it raises one small gloved finger to the beak -- hush -- and slips away into the dark, north toward the market square. By the time you reach the corner, it's gone.)",
			"give_clue": "masked_figure",
			"choices": [{"text": "(It's gone)", "action": "vanish"}],
		},
	},

	# --------------------------------------------- "The Bazaars of Almaliq" level
	# Winter 1345, in a Chagatai Khanate Silk Road city near one of the real,
	# scholarly-cited points of origin of the Black Death itself -- the
	# Nestorian graves at nearby Issyk-Kul record a sudden die-off in
	# 1338-39, years before the sickness is thought to have reached Caffa in
	# Crimea and then Europe. Twelve suspects, and a secret healer who earns
	# the run of every quarter the honest way: by carrying water for a
	# living.
	"rashid": {
		"start": {
			"speaker": "Imam Rashid",
			"text": "Peace be upon you. The mosque's doors stay open whatever else closes in this city. What brings you here?",
			"choices": [
				{"text": "Do you give alms to the sick?", "next": "alms"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Are you ever out after the curfew drum?", "next": "night_rounds", "requires_clue": "mosque_registry"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"night": {
			"speaker": "Imam Rashid",
			"text": "(He kneels alone before the mihrab, a single lamp lit.) Even God's house keeps a curfew of sorts these days. What troubles you this late?",
			"choices": [
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"alms": {
			"speaker": "Imam Rashid",
			"text": "The waqf provides bread, coin and cloth for the quarter's poorest, recorded faithfully in the mosque's own registry. Whatever else fails this city, charity shouldn't.",
			"give_clue": "rashid_almsgiving",
			"choices": [_BACK],
		},
		"night_rounds": {
			"speaker": "Imam Rashid",
			"text": "I walk the alms to the neediest households myself, sometimes after dark -- a gift given loudly is a gift half-spoiled, and a shamed man remembers the shame longer than the bread. That's all you'll find me doing after the drum.",
			"choices": [_BACK],
		},
		"suspect": {
			"speaker": "Imam Rashid",
			"text": "I wonder about Hakim Butrus, a physician no one can account for on three separate nights. And that weaver, Zaynab -- her hands are never clean of some strange stain.",
			"give_clue": "rashid_suspects",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Imam Rashid",
			"text": "I give what charity I can and ask God for the rest. You'd accuse a man of prayer for that?",
			"choices": [_BACK],
		},
	},

	"butrus": {
		"start": {
			"speaker": "Hakim Butrus",
			"text": "(He's weighing a dose of something bitter on a small brass scale, in full view of a line of patients.) Sit, or state your business -- I've a queue behind you.",
			"choices": [
				{"text": "What do you treat people with?", "next": "practice"},
				{"text": "Where were you three nights ago?", "next": "absence", "requires_clue": "butrus_bench"},
				{"text": "I found a summons from the Citadel.", "next": "summons", "requires_clue": "butrus_summons"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"practice": {
			"speaker": "Hakim Butrus",
			"text": "Angelica, wormwood, a lanced bubo when it comes to that -- everything the Canon teaches, done in daylight, in front of whoever cares to watch. A hidden healer would hardly need a public bench.",
			"choices": [_BACK],
		},
		"absence": {
			"speaker": "Hakim Butrus",
			"text": "(His jaw tightens.) I attend whoever summons me. Some summonses aren't mine to speak of.",
			"give_clue": "butrus_defense",
			"choices": [_BACK],
		},
		"summons": {
			"speaker": "Hakim Butrus",
			"text": "(He glances around before answering, low.) ...Yes. The amir's household, at the Citadel. I'd rather the whole souk kept imagining worse of me than have that name said aloud. Burn it, if you've any sense.",
			"choices": [_BACK],
		},
		"suspect": {
			"speaker": "Hakim Butrus",
			"text": "(A dry half-smile.) A water-carrier goes everywhere a hakim can't, and nobody thinks to search a man carrying water. I mean it as a compliment to Idris, not an accusation -- but you did ask.",
			"give_clue": "butrus_suspects",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Hakim Butrus",
			"text": "I treat the sick in plain daylight, on this very bench, before witnesses enough to fill a courtroom. Whatever you're hunting hides better than that.",
			"choices": [_BACK],
		},
	},

	"kulthum": {
		"start": {
			"speaker": "Umm Kulthum",
			"text": "(She's packing clean linen into a basket, unhurried.) A birth or a question? I've time for either, barely.",
			"choices": [
				{"text": "What do you carry in your basket?", "next": "herbs"},
				{"text": "Could your herbs treat the sickness too?", "next": "remedies"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Accuse her of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"herbs": {
			"speaker": "Umm Kulthum",
			"text": "Fennel, fenugreek, a leather strap for a birthing stool. A midwife's kit, nothing stranger -- though half this quarter would swear otherwise if they saw it closed up tight like that.",
			"choices": [_BACK],
		},
		"remedies": {
			"speaker": "Umm Kulthum",
			"text": "A midwife who couldn't tell fennel from foxglove would have buried half the quarter's mothers by now. My medicine is for the living who are about to be born. Ask the water-carrier about the dying, if you want a healer.",
			"give_clue": "kulthum_remedies",
			"choices": [_BACK],
		},
		"suspect": {
			"speaker": "Umm Kulthum",
			"text": "The scribe Ibrahim counts the dead too carefully for an honest man's comfort. And old Marzuq waves through whoever he pleases at the curfew drum, water-carrier or thief alike.",
			"give_clue": "kulthum_suspects",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Umm Kulthum",
			"text": "I bring children into this city, I don't keep its dying out of their graves. Look elsewhere.",
			"choices": [_BACK],
		},
	},

	"khalil": {
		"start": {
			"speaker": "Khalil",
			"text": "(Flour dusts his forearms even now.) The ovens don't stop for a plague, whatever else does. Bread, or gossip?",
			"choices": [
				{"text": "What's the talk of the quarter?", "next": "gossip"},
				{"text": "Who gets your charity bread?", "next": "charity"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"gossip": {
			"speaker": "Khalil",
			"text": "Everyone talks at the oven sooner or later. The Khan's fled east to Qayaliq and left us to the amirs. Hakim Butrus keeps vanishing at night. Zaynab's hands are stained something awful. And old Marzuq waves the water-carrier through the gate without so much as a glance, every time.",
			"give_clue": "khalil_gossip",
			"choices": [_BACK],
		},
		"charity": {
			"speaker": "Khalil",
			"text": "A few loaves each evening, marked for whichever households the imam names to me. 'For the sake of God,' same as the old custom. I don't ask who delivers them after they leave my stall.",
			"choices": [_BACK],
		},
		"suspect": {
			"speaker": "Khalil",
			"text": "Hakim Butrus, maybe -- too many nights unaccounted for a man who treats the sick in broad daylight. Or that pilgrim Yusuf, carrying foreign medicine books nobody here can even read.",
			"give_clue": "khalil_suspects",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Khalil",
			"text": "I bake bread, friend. If that's healing, every baker in Almaliq is hiding something.",
			"choices": [_BACK],
		},
	},

	"fatima": {
		"start": {
			"speaker": "Fatima",
			"text": "(She's folding bolts of linen with quick, practiced hands.) Cloth, or just talk? I'll sell you either, though one pays better.",
			"choices": [
				{"text": "Business good, with the sickness about?", "next": "trade"},
				{"text": "What does the souk whisper about?", "next": "rumors"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Accuse her of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"trade": {
			"speaker": "Fatima",
			"text": "Slower every week. Half my regular buyers are dead or too frightened to shop. I still buy wool back from Zaynab the weaver, dyed deep indigo -- though she's taken a loss on it more than once lately.",
			"choices": [_BACK],
		},
		"rumors": {
			"speaker": "Fatima",
			"text": "Half the souk whispers about Zaynab's stained hands, as if dye and medicine color a woman's skin the same. I've sold her wool myself -- I'd know if it were anything stranger than indigo.",
			"give_clue": "fatima_testimony",
			"choices": [_BACK],
		},
		"suspect": {
			"speaker": "Fatima",
			"text": "If I had to guess, Zaynab -- her hands look like a healer's gloves, and money seems to mean less to her than it should. Or the Imam, who walks the alleys after curfew, charity or not.",
			"give_clue": "fatima_suspicions",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Fatima",
			"text": "I sell cloth, not cures. You'll find no healer's secret folded into my linen.",
			"choices": [_BACK],
		},
	},

	"qaraja": {
		"start": {
			"speaker": "Sergeant Qaraja",
			"text": "(He leans on his spear by the quarter gate, watching the alley like it owes him money.) State your business. The watch doesn't stand idle for chatter.",
			"choices": [
				{"text": "What does your watch actually guard?", "next": "duty"},
				{"text": "You served at the Bimaristan once?", "next": "bimaristan", "requires_clue": "qaraja_bimaristan_record"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"duty": {
			"speaker": "Sergeant Qaraja",
			"text": "This gate, this quarter, and whatever the curfew drum says should and shouldn't move after dark. I haven't the time, or the learning, to play physician on top of it.",
			"give_clue": "qaraja_duty",
			"choices": [_BACK],
		},
		"bimaristan": {
			"speaker": "Sergeant Qaraja",
			"text": "(He goes quiet for a moment.) Years ago, yes -- guarding the Bimaristan of Almaliq's gate, before this posting. I remember more of who came and went than most would expect of a gate-guard. Why do you ask?",
			"choices": [_BACK],
		},
		"suspect": {
			"speaker": "Sergeant Qaraja",
			"text": "Hakim Butrus, if I had to name someone -- a man with the learning and three nights he won't account for. I'd never suspect a water-carrier of anything grander than carrying water.",
			"give_clue": "qaraja_suspects",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Sergeant Qaraja",
			"text": "I guard a gate, I don't practice medicine behind it. Watch your tongue, or watch it from inside a cell.",
			"choices": [_BACK],
		},
	},

	"ibrahim": {
		"start": {
			"speaker": "Ibrahim",
			"text": "(He's hunched over a ledger, reed pen in hand.) Every birth, death and dispute in this quarter passes through my ink eventually. What do you need recorded, or asked?",
			"choices": [
				{"text": "About your burial register...", "next": "register"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"register": {
			"speaker": "Ibrahim",
			"text": "I simply record what households report to me -- births, deaths, and the occasional miracle I've long since stopped trying to explain. God is more generous some months than others. Or someone is.",
			"give_clue": "ibrahim_testimony",
			"choices": [_BACK],
		},
		"suspect": {
			"speaker": "Ibrahim",
			"text": "The pilgrim Yusuf reads foreign medicine like scripture. And the Imam's charity could easily carry more than bread to a crossed door after dark.",
			"give_clue": "ibrahim_suspects",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Ibrahim",
			"text": "I keep accounts of the dead, friend, I don't keep them from dying. You'll find no physician's hand in my ink.",
			"choices": [_BACK],
		},
	},

	"yusuf": {
		"start": {
			"speaker": "Yusuf",
			"text": "(A road-worn traveler, resting against a mosque wall with his satchel close.) Peace be upon you. If you're after directions to Mecca, I'm afraid I'm walking the other way for now.",
			"choices": [
				{"text": "What brought you to Almaliq?", "next": "journey"},
				{"text": "Seen anything odd at night?", "next": "sighting"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"journey": {
			"speaker": "Yusuf",
			"text": "Kashgar to Mecca and back again, God willing, though the sickness has stranded me here longer than I planned. I've picked up a few foreign pamphlets along the way -- a traveler collects whatever's in the markets he passes through.",
			"choices": [_BACK],
		},
		"sighting": {
			"speaker": "Yusuf",
			"text": "A traveler sleeps lightly in a strange city. Some nights back I saw the water-carrier, Idris, slip into that ruined courtyard house near the mosque, well after the curfew drum -- moving like a man who knew exactly where his feet were going in the dark.",
			"give_clue": "yusuf_sighting",
			"choices": [_BACK],
		},
		"suspect": {
			"speaker": "Yusuf",
			"text": "I'm a stranger here, but if I had to guess, I'd look at Hakim Butrus first -- the only man in this quarter with a physician's excuse for anything he's asked about.",
			"give_clue": "yusuf_suspects",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Yusuf",
			"text": "I'm a pilgrim, friend, not a physician. My only cures are patience and a long road.",
			"choices": [_BACK],
		},
	},

	"zaynab": {
		"start": {
			"speaker": "Zaynab",
			"text": "(Her hands are stained deep blue to the wrist.) If you've come to stare at my hands like everyone else, get it over with and ask your question.",
			"choices": [
				{"text": "About your hands...", "next": "hands"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Accuse her of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"hands": {
			"speaker": "Zaynab",
			"text": "Indigo, not a healer's gloves. I've dyed wool since I was a girl -- ask Fatima how much of it she's sold for me. I'd be a rich woman if blue hands made me a hakim.",
			"give_clue": "zaynab_testimony",
			"choices": [_BACK],
		},
		"suspect": {
			"speaker": "Zaynab",
			"text": "Umm Kulthum, if I had to name someone -- who else in this quarter already has every herb a healer would need, and a reason to be out at all hours? Though I admit I've no proof beyond a midwife's basket.",
			"give_clue": "zaynab_suspects",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Zaynab",
			"text": "Stained hands aren't a confession. Go soak your own in indigo for a month and see how fast you're accused of witchcraft.",
			"choices": [_BACK],
		},
	},

	"marzuq": {
		"start": {
			"speaker": "Old Marzuq",
			"text": "(He sits by the quarter gate, half-asleep until you're close enough to notice.) Gate's open till the curfew drum, same as always. What is it?",
			"choices": [
				{"text": "Who passes the gate after curfew?", "next": "gatekeeping"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"night": {
			"speaker": "Old Marzuq",
			"text": "(He's wrapped in a blanket against the chill, lantern at his feet.) Still my watch till dawn. Who passes here, passes through me first.",
			"choices": [
				{"text": "Who passes the gate after curfew?", "next": "gatekeeping"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"gatekeeping": {
			"speaker": "Old Marzuq",
			"text": "I've kept this gate eleven years. Night-soil men, the watch, and the water-carrier, who has more business with this gate at odd hours than any ten other men in the quarter put together, now that you mention it.",
			"give_clue": "marzuq_testimony",
			"choices": [_BACK],
		},
		"suspect": {
			"speaker": "Old Marzuq",
			"text": "I'd sooner suspect the scribe Ibrahim, who knows every death in this quarter before the family's finished weeping, than any of the ordinary souls who pass my gate each night.",
			"give_clue": "marzuq_suspects",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Old Marzuq",
			"text": "I've sat at this gate every night for eleven years and never once healed so much as a blister. Go bother someone with better knees than mine.",
			"choices": [_BACK],
		},
	},

	"dawud": {
		"start": {
			"speaker": "Dawud",
			"text": "(Waist-deep in a fresh grave, he doesn't stop digging to talk.) Come to dig, or just to watch an old man work?",
			"choices": [
				{"text": "Tell me about the dead.", "next": "dead"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"dead": {
			"speaker": "Dawud",
			"text": "The dead tell me plenty if you know how to listen. Hakim Butrus's unexplained nights. The Imam's alms that look a great deal like house calls. And a water-carrier who's awfully easy to overlook, now I think on it.",
			"give_clue": "dawud_gossip",
			"choices": [_BACK],
		},
		"suspect": {
			"speaker": "Dawud",
			"text": "If I had to bet, I'd bet on Hakim Butrus -- a man with the learning, the herbs, and more unaccounted nights than a grave-digger has graves.",
			"give_clue": "dawud_suspects",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Dawud",
			"text": "I bury them, I don't save them. If I had a healer's trick in me, don't you think I'd have used it on my own back by now?",
			"choices": [_BACK],
		},
	},

	# -------------------------------------------------------------- IDRIS
	# The secret healer of this level. Years ago an apprentice at the
	# Bimaristan al-Mansuri, dismissed after a patient died under his care
	# that he swears he could not have saved -- now a water-carrier, which
	# gives him the one thing a hunted healer needs most: a legitimate
	# reason to be seen in every quarter of the city, carrying nothing
	# more suspicious than water.
	"idris": {
		"start": {
			"speaker": "Idris",
			"text": "(He balances two heavy jars on a yoke across his shoulders, careful not to spill a drop.) Water, if you're thirsty. Otherwise I've a long round still ahead of me.",
			"choices": [
				{"text": "You get everywhere in this quarter.", "next": "everywhere"},
				{"text": "Were you ever at the Bimaristan?", "next": "bimaristan", "requires_clue": "qaraja_bimaristan_record"},
				{"text": "Are you the secret healer?", "next": "self"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"night": {
			"speaker": "Idris",
			"text": "(He startles at your lantern, one hand tightening on his yoke before he forces it loose again.) Still on my rounds. Water doesn't keep to daylight hours any more than sickness does.",
			"choices": [
				{"text": "Were you ever at the Bimaristan?", "next": "bimaristan", "requires_clue": "qaraja_bimaristan_record"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"everywhere": {
			"speaker": "Idris",
			"text": "A water-carrier goes wherever the jars are empty, which in this city is everywhere, every day. Nobody looks twice at a man hauling water -- which is either the dullest trade in Almaliq or the most useful disguise, depending how suspicious you are.",
			"choices": [_BACK],
		},
		"bimaristan": {
			"speaker": "Idris",
			"text": "(Something crosses his face, quickly hidden.) A long time ago, yes. I carried water there too, as it happens. Why -- does an old guard's roster still remember a boy nobody important?",
			"choices": [_BACK],
		},
		"self": {
			"speaker": "Idris",
			"text": "Me? A water-carrier who can't read his own contract, playing hakim to the whole quarter? That's the kind of story men tell over too much date wine, not daylight.",
			"choices": [_BACK],
		},
		"accuse_fail": {
			"speaker": "Idris",
			"text": "(Something flickers behind his eyes, then goes carefully still.) A water-carrier, healing the sick? I can't even afford a hakim's fee myself. Go find your physician somewhere grander than a water yoke.",
			"choices": [_BACK],
		},
		"confess": {
			"speaker": "Idris",
			"text": "(He sets the yoke down slowly and, for the first time, looks straight at you.) ...All right. Yes. I trained three years at the Bimaristan of Almaliq before a patient died under my hands -- a death I still don't believe was mine to answer for, but the hospital needed someone to answer for it, and a penniless apprentice was easiest. I couldn't watch this quarter die the same way and do nothing.",
			"choices": [{"text": "Why hide it, then?", "next": "confess2"}],
		},
		"confess2": {
			"speaker": "Idris",
			"text": "Because a dismissed apprentice who heals in secret is either a fraud to the guild or a thief of God's mercy to the qadi, and either one ends with my hand struck off or worse. A water-carrier, though -- no one hangs a water-carrier. Here. Angelica, wormwood, and what I still remember of my training. Drink it, and let my name stay just a water-carrier's name.",
			"choices": [{"text": "Take the remedy", "action": "cure"}],
		},
	},

	# ------------------------------------------------------------------- AMBIENT
	# Flavor-only quarter folk -- no dialogue trees beyond a line or two, no
	# clues, no suspicion. They exist to make the alleys feel lived-in.
	"crier": {
		"start": {
			"speaker": "The Crier",
			"text": "(He calls out across the square, barely pausing for you.) By decree of the qadi -- no soul may cross the quarter gate after the curfew drum without lawful business! Let none say this quarter kept no order, khan or no khan!",
			"choices": [{"text": "Leave", "action": "end"}],
		},
	},
	"beggar": {
		"start": {
			"speaker": "A Beggar",
			"text": "(He sits against the mosque wall, palm out, too tired to even ask properly.) A coin, for the sake of God... or just a kind word. I'll take either, these days.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
	},
	"villager_amb1": {
		"start": {
			"speaker": "A Weaver",
			"text": "(She doesn't look up from the loom.) Fewer hands at the market each week. Mind how you walk the lanes after dark.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
	},
	"villager_amb2": {
		"start": {
			"speaker": "A Porter",
			"text": "(He shifts a bale off his shoulder, catching his breath.) Caravans still come through, but lighter than they used to. No one wants to linger here long.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
	},
	"villager_amb3": {
		"start": {
			"speaker": "A Water-Seller",
			"text": "(He taps his jug.) Fresh this morning, if you're thirsty. Can't say the same for half the quarter.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
	},
	"villager_amb4": {
		"start": {
			"speaker": "An Old Woman",
			"text": "(She clutches her shawl tighter.) I remember when this lane was too crowded to walk. Now you can hear your own footsteps.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
	},
	"villager_amb5": {
		"start": {
			"speaker": "A Mason's Boy",
			"text": "(He's idle, chisel in hand, with nothing left to repair that anyone will pay for.) They say the Khan took half the masons with him when he went east. I wasn't worth taking.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
	},
	"villager_amb6": {
		"start": {
			"speaker": "A Herder",
			"text": "(He keeps one eye on his goats, one eye on the street.) Strange, how quiet the animals get before a bad night.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
	},
	"villager_amb7": {
		"start": {
			"speaker": "A Dyer",
			"text": "(Her hands are stained deep indigo to the wrist.) Trade's slow, but the dye still sells. People still want color, even now -- maybe especially now.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
	},
	"villager_amb8": {
		"start": {
			"speaker": "A Caravan Guard",
			"text": "(He leans on his spear, watching the gate.) Every merchant that leaves says he's not coming back. Can't blame them.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
	},
	"villager_amb9": {
		"start": {
			"speaker": "A Baker's Wife",
			"text": "(Flour dusts her sleeves.) We still bake every morning. Someone has to, even with half the usual mouths to feed.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
	},
	"villager_amb10": {
		"start": {
			"speaker": "A Scribe",
			"text": "(He's copying something by a window, unhurried.) I've started keeping two ledgers -- one for debts, one for names we've lost. The second fills faster.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
	},
	"villager_amb11": {
		"start": {
			"speaker": "A Stableman",
			"text": "(He's mucking out an empty stall.) Three horses left this week and none came back for them. Make of that what you will.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
	},
	"villager_amb12": {
		"start": {
			"speaker": "A Young Man",
			"text": "(He's sharpening a knife that doesn't need it, just to have something to do with his hands.) You get used to the quiet. I don't think you're supposed to.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
	},
}


## Things you examine rather than talk to. The "speaker" line is the
## object's name; give_clue on a node is granted when the node is shown.
const _OBJECTS: Dictionary = {
	"oven": {
		"start": {
			"speaker": "Bread Oven",
			"text": "The domed oven radiates heat. A rack of loaves cools beside it, and the smell of fresh bread fills the lane.",
			"choices": [],
		},
		"night": {
			"speaker": "Bread Oven",
			"text": "You lay a hand on the oven. The stone is cold -- not banked, not resting, COLD. No fire has burned here for hours, and there is no bread rising anywhere. The bakery is dark and empty.",
			"give_clue": "cold_oven",
			"choices": [],
		},
	},
	"delivery_slate": {
		"start": {
			"speaker": "Chalk Slate",
			"text": "LOAVES FOR THE CROSSED HOUSES\n\n  Cole ......... taken\n  Fletcher ..... taken\n  Mott ......... taken\n  Miller ....... REFUSED\n\nThe names have been ticked off and re-chalked many days running.",
			"give_clue": "delivery_slate",
			"choices": [],
		},
	},
	"caraway_sack": {
		"start": {
			"speaker": "Sack of Seed",
			"text": "A sack stencilled CARAWAY & ANISEED -- FOR RYE. It is half empty. Looking around the bakery, you don't see a single rye loaf.",
			"give_clue": "caraway_sack",
			"choices": [],
		},
	},
	"beaked_mask": {
		"start": {
			"speaker": "Beaked Mask",
			"text": "A leather plague mask hangs on a nail, its long beak pointing at the floor. One glass lens is cracked. You pull at the stuffing in the beak: dried rosemary, cloves, juniper... and a fistful of small ridged seeds that smell of caraway and aniseed.",
			"give_clue": "beaked_mask",
			"choices": [],
		},
	},
	"edgar_bench": {
		"start": {
			"speaker": "Edgar's Workbench",
			"text": "Flasks, a mortar crusted green, and notes in a cramped hand:\n\n  TINCTURE OF VANCE -- nightshade, foxglove\n  Batch 14 -- the Pikes\n  Batch 15 -- the Hollands\n  Batch 16 -- J. Miller\n  Batch 17 -- ...\n\nBeside each name, added later in a shakier hand, is a small cross.",
			"give_clue": "edgar_batch_notes",
			"choices": [],
		},
	},
	"brazier": {
		"start": {
			"speaker": "Iron Brazier",
			"text": "A cold iron brazier near the altar. Among the ashes is the charred corner of a book. You can still make out 'DE ANATOMIA' -- and the stamp of the village library.",
			"give_clue": "burned_book",
			"choices": [],
		},
	},
	"mira_ledger": {
		"start": {
			"speaker": "Mira's Ledger",
			"text": "A tidy sales ledger:\n\n  Nightshade, foxglove -- E. Vance. Coin. (again and again)\n  Feverfew -- Fr. Aldric. Coin.\n  Angelica root, wormwood, rosemary -- (no name)\n     'Left on sill at dusk. Paid -- coin under a loaf at dawn.'",
			"give_clue": "mira_ledger",
			"choices": [],
		},
	},
	"bread_doorstep": {
		"start": {
			"speaker": "Loaf on the Doorstep",
			"text": "A loaf wrapped in clean cloth sits on the step of the crossed house, still warm. A sprig of rosemary is tucked into the knot -- not something a baker usually bothers with.",
			"give_clue": "bread_on_doorstep",
			"choices": [],
		},
	},

	# ------------------------------------------------- "The Port of Messina" level
	"turi_chest": {
		"start": {
			"speaker": "A Dockhand's Sea Chest",
			"text": "Under a coil of tarred rope: a torn page from a surgeon's 'Chirurgia', its margins crowded with careful Latin notes in a hand far steadier than a dockhand's trade should allow. A corked vial of citron-peel tincture sits wedged beside it.",
			"give_clue": "turi_sea_chest",
			"choices": [],
		},
	},
	"beaked_mask_quay": {
		"start": {
			"speaker": "A Mask Among the Rope",
			"text": "Half-buried in a coil of tarred rope behind the dockhands' shed: a beaked mask, its leather dark with sea-damp. The beak is packed with rue, mastic and dried citron peel -- and the whole thing reeks faintly of pitch and tar.",
			"give_clue": "beaked_mask_quay",
			"choices": [],
		},
	},
	"customs_manifest": {
		"start": {
			"speaker": "Cargo Manifest",
			"text": "A customs manifest for the galley 'San Giorgio': wool, alum, spiced wine -- and, underlined twice in a different ink, 'RATS DESTROYED BEFORE DOCKING, PER CAPTAIN'S OATH.' A notary's doubtful hand has added a question mark beside it.",
			"give_clue": "customs_manifest",
			"choices": [],
		},
	},
	"isabella_letter": {
		"start": {
			"speaker": "A Letter to the Notary",
			"text": "A letter in a fine hand, addressed to 'my dear Ruggero': '...the usual gift should see the Lanza name kept well off your quarantine rolls, as before. Burn this after reading, as always.' He didn't.",
			"give_clue": "isabella_bribery_letter",
			"choices": [],
		},
	},
	"benedetto_satchel": {
		"start": {
			"speaker": "An Empty Satchel",
			"text": "Fra Benedetto's herb satchel hangs by his infirmary tent, empty but for a few stray leaves of rue and citron peel. He swore it was full three nights ago.",
			"give_clue": "benedetto_satchel_missing",
			"choices": [],
		},
	},
	"cola_tally": {
		"start": {
			"speaker": "The Fossore's Tally",
			"text": "Cola's chalked tally beside the plague pit: the Grimaldi crew (most of them), the Lanza stable-hands, old Tessaro the fisherman. But three quarantined households came through alive -- the Conti row-house, the Fera family, and Santuzza the refugee.",
			"give_clue": "cola_pit_tally",
			"choices": [],
		},
	},
	"santuzza_loaf": {
		"start": {
			"speaker": "A Loaf at the Quarantine Rope",
			"text": "Left just inside the rope marking Santuzza's quarantined doorway: a cloth-wrapped loaf, still warm, with a sprig of dried citron peel tucked into the knot.",
			"give_clue": "santuzza_loaf",
			"choices": [],
		},
	},
	"costantino_scroll": {
		"start": {
			"speaker": "Iron Brazier",
			"text": "A cold brazier near the church altar. Among the ashes, a charred scroll fragment. You can just make out '...ANATOMIA...' and the seal of a Bolognese medical faculty.",
			"give_clue": "costantino_burned_scroll",
			"choices": [],
		},
	},
	"customs_ledger": {
		"start": {
			"speaker": "The Dogana's Ledger of Fees",
			"text": "Every soul who does business through the harbor is entered here -- Capitano Grimaldi's docking fees, Donna Isabella's 'gift' beside Ruggero's own initials, Fra Benedetto's surgeon's stipend, even Mastro Cecco's guild tithe. Pages and pages of names.",
			"give_clue": "customs_ledger",
			"choices": [{"text": "(Keep turning pages)", "next": "p2"}],
		},
		"p2": {
			"speaker": "The Dogana's Ledger of Fees",
			"text": "You turn page after page looking for one more name, and never find it. One dockhand's name never once appears in this entire ledger: Turi's. Men like him aren't thought worth entering.",
			"choices": [{"text": "(Close the ledger)", "action": "end"}],
		},
	},
	"portolan_manifest": {
		"start": {
			"speaker": "A Genoese Portolan and Cargo Register",
			"text": "A sea-chart of the eastern ports beside a register of what each galley carries and whom it answers to. A scrawled note in the margin, not in the clerk's hand: 'God have mercy on whoever is left to tend the sick when the ink runs out.'",
			"give_clue": "portolan_manifest",
			"choices": [],
		},
	},

	# --------------------------------------------- "The Bazaars of Almaliq" level
	"fatima_stall_ledger": {
		"start": {
			"speaker": "Fatima's Stall Ledger",
			"text": "A cloth merchant's tidy accounts: bolts of linen and cotton sold by the cubit, and indigo-dyed wool bought back from a weaver named Zaynab at a loss more than once this winter.",
			"give_clue": "fatima_stall_ledger",
			"choices": [],
		},
	},
	"khalil_oven": {
		"start": {
			"speaker": "The Baker's Oven",
			"text": "Khalil's oven, cold as river stone, hours after the muezzin's last call. No fire banked, no dough rising, no baker behind his own stall.",
			"give_clue": "khalil_oven",
			"choices": [],
		},
	},
	"khalil_slate": {
		"start": {
			"speaker": "The Baker's Alms Tally",
			"text": "A board chalked with household names owed a loaf 'for the sake of God.' Several belong to houses the quarter had already given up for the sickness.",
			"give_clue": "khalil_slate",
			"choices": [],
		},
	},
	"sultan_decree": {
		"start": {
			"speaker": "A Posted Decree",
			"text": "A crier's decree nailed to the mosque wall: the Khan has removed himself and his household to Qayaliq until God lifts the pestilence from this city. Almaliq is left to its amirs, its qadis, and whoever still has the nerve to walk its alleys at night.",
			"give_clue": "sultan_decree",
			"choices": [],
		},
	},
	"idris_water_station": {
		"start": {
			"speaker": "A Water-Carrier's Station",
			"text": "Idris's water jars, lined by the fountain, each one wiped clean. Tucked behind the last jar: a second waterskin, smelling faintly of angelica, not of the river.",
			"give_clue": "idris_water_station",
			"choices": [],
		},
	},
	"souk_spice_sack": {
		"start": {
			"speaker": "A Sack in the Spice Souk",
			"text": "A sack stencilled with the mark of a Kashgar spice trader: cumin and coriander for cooking, and underneath, half-hidden in a false bottom, dried wormwood and citron peel -- far more than any kitchen needs.",
			"give_clue": "souk_spice_sack",
			"choices": [],
		},
	},
	"mosque_registry": {
		"start": {
			"speaker": "The Mosque's Charity Registry",
			"text": "Imam Rashid's own hand, recording the waqf's alms: bread, coin and cloth given to the poor of the quarter, each name and date entered faithfully, for all to see.",
			"give_clue": "mosque_registry",
			"choices": [],
		},
	},
	"book_qanun": {
		"start": {
			"speaker": "Al-Qanun fi al-Tibb",
			"text": "\"...against a pestilential corruption of the air, the physician gives angelica root and wormwood, and cools the fever rather than sweats it.\" A wet thumbprint, not quite dry, marks the margin.",
			"give_clue": "book_qanun",
			"choices": [{"text": "(Close the book)", "action": "end"}],
		},
	},
	"book_tasrif": {
		"start": {
			"speaker": "Al-Tasrif",
			"text": "Al-Zahrawi's great surgical treatise. The pages on dressing wounds and lancing buboes are worn soft -- the softness of long use, not a single idle reading.",
			"give_clue": "book_tasrif",
			"choices": [{"text": "(Close the book)", "action": "end"}],
		},
	},
	"book_hisba": {
		"start": {
			"speaker": "A Manual of Market Regulation",
			"text": "A muhtasib's handbook on honest weights and honest trade -- and a note in the margin on 'physicians who practice without the license of the chief hakim,' underlined twice by some irritated official.",
			"give_clue": "book_hisba",
			"choices": [{"text": "(Close the book)", "action": "end"}],
		},
	},
	"butrus_bench": {
		"start": {
			"speaker": "Hakim Butrus's Bench",
			"text": "Butrus's public examination bench: lancets, a dosing scale, and a line of patients waiting in plain daylight. Everything here happens under a dozen watching eyes.",
			"give_clue": "butrus_bench",
			"choices": [],
		},
	},
	"butrus_summons": {
		"start": {
			"speaker": "A Summons from the Citadel",
			"text": "A sealed note ordering Hakim Butrus to attend the Citadel after dark, 'on a matter of the amir's household, to be spoken of to no one.' It accounts for three nights the souk swore he'd vanished.",
			"give_clue": "butrus_summons",
			"choices": [],
		},
	},
	"qaraja_roster": {
		"start": {
			"speaker": "A Bimaristan Duty Roster",
			"text": "Sergeant Qaraja's old roster from guarding the Bimaristan of Almaliq: among the apprentice hakims dismissed after a patient's death, one name now sounds far too ordinary -- Idris.",
			"give_clue": "qaraja_bimaristan_record",
			"choices": [],
		},
	},
	"ibrahim_ledger": {
		"start": {
			"speaker": "The Scribe's Burial Register",
			"text": "Ibrahim's careful month-by-month register of the quarter's dead -- except for a run of nights where households that should have lost someone simply didn't. The gap matches no feast day, no holiday, nothing but someone else's work.",
			"give_clue": "ibrahim_burial_gap",
			"choices": [],
		},
	},
	"marzuq_log": {
		"start": {
			"speaker": "The Gatekeeper's Night Log",
			"text": "Old Marzuq's log of who passes the gate after the curfew drum: night-soil men, the watch, and -- again and again, every few nights -- 'the water-carrier, on his rounds,' waved through without a second look.",
			"give_clue": "marzuq_night_rounds",
			"choices": [],
		},
	},
	"dawud_tally": {
		"start": {
			"speaker": "The Grave-Digger's Chalk Tally",
			"text": "Dawud's tally of the dead, quarter by quarter -- and a handful of households that, against every expectation, never appear on it at all. He's dug for the neighbors on both sides of each one.",
			"give_clue": "dawud_tally",
			"choices": [],
		},
	},
	"dawud_beaked_mask": {
		"start": {
			"speaker": "A Mask Among the Grave-Cloths",
			"text": "Half-buried among old burial shrouds at the cemetery's edge: a plague mask in the old foreign style, its beak stuffed with dried citron and wormwood -- a strange thing to find anywhere near a grave-digger's own trade.",
			"give_clue": "dawud_beaked_mask",
			"choices": [],
		},
	},
	"zaynab_dye_ledger": {
		"start": {
			"speaker": "Zaynab's Dye Accounts",
			"text": "A weaver's dye ledger: indigo bought by the basket, her hands stained blue-black for weeks at a stretch as the plain mark of her trade.",
			"give_clue": "zaynab_dye_ledger",
			"choices": [],
		},
	},
	"kulthum_basket": {
		"start": {
			"speaker": "Umm Kulthum's Basket",
			"text": "A midwife's basket: clean linen, a birthing stool's leather strap, and a modest pouch of fennel and fenugreek for laboring mothers.",
			"give_clue": "kulthum_basket",
			"choices": [],
		},
	},
	"yusuf_satchel": {
		"start": {
			"speaker": "Yusuf's Satchel",
			"text": "A pilgrim's worn satchel: a Qur'an, a water-stained itinerary from Kashgar to Mecca and back, and two foreign medical pamphlets picked up in a Tabriz market.",
			"give_clue": "yusuf_satchel",
			"choices": [],
		},
	},
	"idris_hidden_journal": {
		"start": {
			"speaker": "A Hakim's Journal",
			"text": "Behind the cellar's false brick: a journal recording doses of angelica and wormwood by name and by date, in a hand trained far beyond any water-carrier's letters.",
			"give_clue": "idris_hidden_journal",
			"choices": [],
		},
	},
	"idris_remedy_cache": {
		"start": {
			"speaker": "A Cache of True Remedies",
			"text": "Bundles of angelica root and wormwood, carefully dried and labelled in the same hand as the hidden journal -- far more than one humble trade could ever need.",
			"give_clue": "idris_remedy_cache",
			"choices": [],
		},
	},
	"idris_mask_coat": {
		"start": {
			"speaker": "A Coat on a Cellar Peg",
			"text": "A plain dark coat and a cloth mask stuffed with citron peel and wormwood, hanging beside a spare waterskin -- a healer's disguise built from a water-carrier's own ordinary belongings.",
			"give_clue": "idris_mask_coat",
			"choices": [],
		},
	},

	# ------------------------------------------------------------- rest spots
	"rest_tavern": {
		"start": {
			"speaker": "Straw Cot",
			"text": "A lumpy straw cot in the corner of the tavern. Your body aches for sleep -- but every hour you sleep is an hour the plague gets to work. (Any rest takes at least four hours, and leaves you fully recovered.)",
			"choices": [
				{"text": "Sleep until nightfall (20:00)", "action": "rest_until", "hours": 20.0, "requires_day": true},
				{"text": "Sleep until dawn (06:00)", "action": "rest_until", "hours": 6.0, "requires_night": true},
				{"text": "Rest for four hours", "action": "rest_for", "hours": 4.0},
				{"text": "Get up", "action": "end"},
			],
		},
	},
	"rest_church": {
		"start": {
			"speaker": "Church Pew",
			"text": "A hard wooden pew. The church is quiet, and you could close your eyes here a while. (Any rest takes at least four hours, and leaves you fully recovered.)",
			"choices": [
				{"text": "Pray until nightfall (20:00)", "action": "rest_until", "hours": 20.0, "requires_day": true},
				{"text": "Pray until dawn (06:00)", "action": "rest_until", "hours": 6.0, "requires_night": true},
				{"text": "Rest for four hours", "action": "rest_for", "hours": 4.0},
				{"text": "Get up", "action": "end"},
			],
		},
	},
	"rest_courtyard": {
		"start": {
			"speaker": "Shaded Bench",
			"text": "A stone bench in the shade of the courtyard wall, cool even in the winter sun. Every hour you rest is an hour the sickness gets to work. (Any rest takes at least four hours, and leaves you fully recovered.)",
			"choices": [
				{"text": "Rest until nightfall (20:00)", "action": "rest_until", "hours": 20.0, "requires_day": true},
				{"text": "Rest until dawn (06:00)", "action": "rest_until", "hours": 6.0, "requires_night": true},
				{"text": "Rest for four hours", "action": "rest_for", "hours": 4.0},
				{"text": "Get up", "action": "end"},
			],
		},
	},
	"rest_caravanserai": {
		"start": {
			"speaker": "Woven Mat",
			"text": "A traveler's mat laid out in the caravanserai's corner, still smelling faintly of camel-hair and dust from the road. (Any rest takes at least four hours, and leaves you fully recovered.)",
			"choices": [
				{"text": "Rest until nightfall (20:00)", "action": "rest_until", "hours": 20.0, "requires_day": true},
				{"text": "Rest until dawn (06:00)", "action": "rest_until", "hours": 6.0, "requires_night": true},
				{"text": "Rest for four hours", "action": "rest_for", "hours": 4.0},
				{"text": "Get up", "action": "end"},
			],
		},
	},
	# Messina's new third rest spot (Level 2 already has "rest_tavern" and
	# "rest_church" above) -- a dockhand's straw pallet in the new harbor
	# warehouse. Uniquely keyed so it can't collide with another agent's
	# similar addition elsewhere in this file.
	"rest_messina_warehouse": {
		"start": {
			"speaker": "Sailor's Pallet",
			"text": "A straw pallet tucked against the warehouse wall, left by whichever dockhand drew the quietest watch. (Any rest takes at least four hours, and leaves you fully recovered.)",
			"choices": [
				{"text": "Rest until nightfall (20:00)", "action": "rest_until", "hours": 20.0, "requires_day": true},
				{"text": "Rest until dawn (06:00)", "action": "rest_until", "hours": 6.0, "requires_night": true},
				{"text": "Rest for four hours", "action": "rest_for", "hours": 4.0},
				{"text": "Get up", "action": "end"},
			],
		},
	},
	# Almaliq's third rest spot (Level 3 already has "rest_courtyard" and
	# "rest_caravanserai" above) -- a low sleeping divan inside Umm Kulthum's
	# courtyard house. Uniquely keyed so it can't collide with another
	# agent's similar addition elsewhere in this file.
	"rest_cairo_divan": {
		"start": {
			"speaker": "Low Divan",
			"text": "A low divan against the courtyard wall, its straw mattress worn soft by years of use. Every hour you rest is an hour the sickness gets to work. (Any rest takes at least four hours, and leaves you fully recovered.)",
			"choices": [
				{"text": "Rest until nightfall (20:00)", "action": "rest_until", "hours": 20.0, "requires_day": true},
				{"text": "Rest until dawn (06:00)", "action": "rest_until", "hours": 6.0, "requires_night": true},
				{"text": "Rest for four hours", "action": "rest_for", "hours": 4.0},
				{"text": "Get up", "action": "end"},
			],
		},
	},

	# ------------------------------------------------------------------ books
	"library_ledger": {
		"start": {
			"speaker": "Lending Ledger",
			"text": "A heavy ledger on the lectern. Few borrowers can write, so most signed with a mark:\n\n  De Medicina (Celsus) ...... E.V. -- returned, stained\n  Book of Hours ............. (a cross) -- returned\n  On Anatomy ................ (a cross) -- NOT RETURNED\n  The Herbal ................ (a leaf) -- returned",
			"give_clue": "library_ledger",
			"choices": [{"text": "(Turn the page)", "next": "p2"}],
		},
		"p2": {
			"speaker": "Lending Ledger",
			"text": "  A Treatise on the Pestilence ... (a sheaf of wheat) -- returned\n  The Salernitan Rule of Health .. (a sheaf of wheat) -- returned\n  The Salernitan Rule of Health .. (a sheaf of wheat) -- returned\n  The Salernitan Rule of Health .. (a sheaf of wheat) -- returned\n\nThree times this winter. The sheaf is drawn quickly and neatly, by someone who has drawn it a thousand times.",
			"choices": [{"text": "(Close the ledger)", "action": "end"}],
		},
	},
	"book_pestilence": {
		"start": {
			"speaker": "A Treatise on the Pestilence",
			"text": "\"...The physician who attends the plague-stricken shall go clad in a long coat of waxed leather, with gloves, a broad hat, and a mask with a beak half a foot long, its eyes of glass, that the corrupted air may not reach him.\"",
			"give_clue": "book_pestilence",
			"choices": [{"text": "(Turn the page)", "next": "p2"}],
		},
		"p2": {
			"speaker": "A Treatise on the Pestilence",
			"text": "\"The beak is to be filled with sweet and strong-smelling things: rosemary, cloves, juniper, mint, and camphor, or a sponge steeped in vinegar. Each physician fills their own beak to their own receipt, and no two are alike.\"",
			"choices": [{"text": "(Turn the page)", "next": "p3"}],
		},
		"p3": {
			"speaker": "A Treatise on the Pestilence",
			"text": "\"Against the pestilential fever the learned physician gives angelica root and wormwood, and bids the sick eat wholesome bread and keep their strength. Bleeding and sweating cures only hasten the end.\"",
			"choices": [{"text": "(Close the book)", "action": "end"}],
		},
	},
	"book_salerno": {
		"start": {
			"speaker": "The Salernitan Rule of Health",
			"text": "REGIMEN SANITATIS SALERNITANUM\n\n\"Set down at the school of Salerno, by the sea, where physic has been taught since before the memory of men.\"",
			"give_clue": "book_salerno",
			"choices": [{"text": "(Turn the page)", "next": "p2"}],
		},
		"p2": {
			"speaker": "The Salernitan Rule of Health",
			"text": "\"Unlike the schools of Paris and Bologna, Salerno admits women to the study of medicine, and the Ladies of Salerno are famed for their care of fevers and of the poor, who cannot pay a physician's fee.\"",
			"choices": [{"text": "(Turn the page)", "next": "p3"}],
		},
		"p3": {
			"speaker": "The Salernitan Rule of Health",
			"text": "\"Use three physicians still: first Doctor Quiet, next Doctor Merry-man, and Doctor Diet.\"\n\nAs you close the book, a fine white dust drifts from between the pages. Flour.",
			"choices": [{"text": "(Close the book)", "action": "end"}],
		},
	},
	"book_herbal": {
		"start": {
			"speaker": "The Herbal",
			"text": "NIGHTSHADE and FOXGLOVE: \"Deadly both. The quack sells them to 'sweat out' a fever, and the patient sweats out his life. A wise healer keeps them far from the sick.\"",
			"give_clue": "book_herbal",
			"choices": [{"text": "(Turn the page)", "next": "p2"}],
		},
		"p2": {
			"speaker": "The Herbal",
			"text": "ANGELICA, called the Root of the Holy Ghost: \"the sovereign remedy against the pestilence.\" WORMWOOD: \"bitter, and good against fevers.\" ROSEMARY: \"burned or carried to keep off corrupted air.\"",
			"choices": [{"text": "(Turn the page)", "next": "p3"}],
		},
		"p3": {
			"speaker": "The Herbal",
			"text": "CARAWAY and ANISEED: \"They settle the belly and sweeten the breath, and are much loved by bakers for the seeding of rye bread. Against the pestilence they are of no use at all.\"",
			"choices": [{"text": "(Close the book)", "action": "end"}],
		},
	},
	"book_bakers": {
		"start": {
			"speaker": "Rule of the Bakers' Guild",
			"text": "\"Every master baker of the Guild shall mark their loaves, their tallies and their accounts with the sign of the Guild, which is a SHEAF OF WHEAT, so that every loaf may be known for honest bread.\"",
			"give_clue": "book_bakers",
			"choices": [{"text": "(Turn the page)", "next": "p2"}],
		},
		"p2": {
			"speaker": "Rule of the Bakers' Guild",
			"text": "\"Rye loaves are to be seeded with caraway and aniseed after the old custom. No baker shall sell short weight, nor mix chalk or bean-meal into the flour, on pain of the pillory.\"",
			"choices": [{"text": "(Close the book)", "action": "end"}],
		},
	},
}
