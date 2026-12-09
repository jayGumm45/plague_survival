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
	# ------------------------------------------------- "The Secret Passage" level
	"anselm": [
		# The hidden journal, found only behind the secret passage.
		["anselm_hidden_journal"],
		# The herb cabinet behind the passage, or Hal's odd remark about the candle.
		["anselm_true_remedies", "anselm_candlelight"],
		# The coat and spare mask, cut small for a stooped, slight frame.
		["anselm_secret_coat"],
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
		"confess": {
			"speaker": "Brother Anselm",
			"text": "(He sets down the lamp. Without the stoop and the squint, he looks a different man entirely.) ...My eyes are fine, child. Have been fine since before the sickness came. A friar who can read and heal is watched closely. A blind one is pitied, and left alone.",
			"choices": [{"text": "Why risk it at all?", "next": "confess2"}],
		},
		"confess2": {
			"speaker": "Brother Anselm",
			"text": "Because I have buried men I could have saved with a spoonful of angelica, while the apothecary sold poison for coin and the priest sold comfort for nothing at all. Here -- drink this, all of it, and tell no soul these books taught me more than scripture ever did.",
			"choices": [{"text": "Take the vial", "action": "cure"}],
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
				{"text": "Something's odd about Anselm's window at night.", "next": "about_anselm_candle", "requires_clue": "anselm_hidden_journal"},
				{"text": "(Back)", "next": "start"},
			],
		},
		"about_anselm_candle": {
			"speaker": "Hal",
			"text": "Now that you mention it -- the library window burns long after curfew some nights. Whoever trims that wick does it with a far steadier hand than a blind man's. Always put it down to my own imagination.",
			"give_clue": "anselm_candlelight",
			"choices": [{"text": "(Back)", "next": "people"}],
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

	# ------------------------------------------------- "The Secret Passage" level
	# Behind the hidden library passage only -- the original village and "A
	# Harder Winter" never place these.
	"anselm_hidden_journal": {
		"start": {
			"speaker": "A Secret Journal",
			"text": "Behind the false shelf: a journal in a neat Latin hand. Doses of angelica and wormwood, recorded by name and by date -- and every date matches a night the bell was not rung for a burial.",
			"give_clue": "anselm_hidden_journal",
			"choices": [],
		},
	},
	"anselm_true_remedies": {
		"start": {
			"speaker": "A Locked Cabinet",
			"text": "Bundles of angelica root and wormwood, freshly cut and carefully labelled -- far more than one blind old monk could ever gather for himself.",
			"give_clue": "anselm_true_remedies",
			"choices": [],
		},
	},
	"anselm_secret_coat": {
		"start": {
			"speaker": "A Coat on a Hidden Peg",
			"text": "A waxed coat, gloves, and a spare beaked mask, its beak stuffed with rosemary and mint. The coat is cut small, for a stooped, slight frame.",
			"give_clue": "anselm_secret_coat",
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
