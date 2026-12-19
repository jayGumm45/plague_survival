extends RefCounted
## Per-night dialogue for this level. See night_dialogue.gd for the format.
##
## Every villager who can be accused opens differently on each of the three
## nights, to match where they stand (see night_schedule_original.gd) and how
## far the plague has got:
##   night 1: early, wary, still hopeful.
##   night 2: deaths mounting; fear and suspicion rising.
##   night 3: the last night; desperate, fatalistic, last confessions.
##
## Each night node repeats the clue-granting / accusing choices of the
## villager's base "night" (or "start") node, so no clue depends on which
## night you happen to talk to them. Extra flavour nodes ("fl_n1" ...) never
## grant clues and always return to the current night's greeting through
## {"next": "start"}.

const NODES: Dictionary = {
	# --------------------------------------------------------------- ALDRIC
	"aldric": {
		"night1": {
			"speaker": "Father Aldric",
			"text": "(He rises from his knees before the altar, a candle-stub in his fist.) It is early yet, child, and the bell has not been rung. I keep vigil, and pray the night passes without one more name for Tomas's tally.",
			"choices": [
				{"text": "Have you heard of a secret healer?", "next": "doctor_talk"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "I found a burned book in your brazier.", "next": "burned", "requires_clue": "burned_book"},
				{"text": "How long have you kept vigil?", "next": "fl_n1"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"fl_n1": {
			"speaker": "Father Aldric",
			"text": "Since Compline. Every candle on that altar is one I begged from the manor. Hope is a duty, child, whatever the graveyard says -- the day I stop praying for them is the day I stop being a priest.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night2": {
			"speaker": "Father Aldric",
			"text": "(He stands in the lane outside a door daubed with a red cross, rosary wound round his knuckles.) Keep your distance, child. I have just come from the dying inside, and I carry their breath on my coat. I go from door to door now; the graves fill faster than I can pray.",
			"choices": [
				{"text": "Have you heard of a secret healer?", "next": "doctor_talk"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "I found a burned book in your brazier.", "next": "burned", "requires_clue": "burned_book"},
				{"text": "How are the crossed houses?", "next": "fl_n2"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"fl_n2": {
			"speaker": "Father Aldric",
			"text": "Bad. Two since last night, and the Hollands' youngest asked me whether the bird would come for her. I told her angels have no beaks. God forgive me, I do not know that.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night3": {
			"speaker": "Father Aldric",
			"text": "(A small hand-bell hangs from his fist; he does not ring it.) The tower rope parted at noon, so I must toll for them myself. This is the last night, child. Speak plainly, whatever you have found -- there is no more time for Latin or for lies.",
			"choices": [
				{"text": "Have you heard of a secret healer?", "next": "doctor_talk"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "I found a burned book in your brazier.", "next": "burned", "requires_clue": "burned_book"},
				{"text": "Why the hand-bell?", "next": "fl_n3"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"fl_n3": {
			"speaker": "Father Aldric",
			"text": "The great bell would tell the whole village how many lie dying, and I will not frighten the living more. This little one... I rang it at my mother's deathbed. It seems the right bell for tonight.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
	},

	# ----------------------------------------------------------------- MIRA
	"mira": {
		"night1": {
			"speaker": "Mira",
			"text": "(She cradles a cup by the tavern fire, trying to look hopeful.) Come to warm your hands? I brew what I can and hand it round. I sit here because my cottage is too quiet since Elsbeth, and Hal never asks me anything.",
			"choices": [
				{"text": "Who do you think the secret healer is?", "next": "suspect"},
				{"text": "Do you sleep at all?", "next": "fl_n1"},
				{"text": "Accuse her of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"fl_n1": {
			"speaker": "Mira",
			"text": "A little, in the chair, when the fire sinks. I dream of Elsbeth, mostly. In them she asks me what I put in her tea, and I never have an answer.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night2": {
			"speaker": "Mira",
			"text": "(She has pushed her cup aside; the tea has gone cold in a ring on the table.) They say it is witchcraft now -- my herbs, my doing. So I sit where Hal can see me all night, and no one can say I was out among the sick-houses.",
			"choices": [
				{"text": "Who do you think the secret healer is?", "next": "suspect"},
				{"text": "Who says you're a witch?", "next": "fl_n2"},
				{"text": "Accuse her of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"fl_n2": {
			"speaker": "Mira",
			"text": "Folk who need someone to blame, and I'm the one with a bundle of rue on her sill. Father Aldric looks at my hands as though they carried the plague itself.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night3": {
			"speaker": "Mira",
			"text": "(She sits on the edge of the tavern cot, cloak drawn up, a sprig of rue turning in her fingers.) Hal has gone to pray; he left me his key and his fire. This is the last night, and I've nothing left to brew. Ask what you came to ask.",
			"choices": [
				{"text": "Who do you think the secret healer is?", "next": "suspect"},
				{"text": "Why isn't Hal here?", "next": "fl_n3"},
				{"text": "Accuse her of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"fl_n3": {
			"speaker": "Mira",
			"text": "He said an ale-house is no place to meet the end, and went to sit with the priest. He jokes all year and prays only when it matters. I'll mind the fire till dawn.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
	},

	# ---------------------------------------------------------------- TOMAS
	# The base night nodes' "(Back)" returns to "night", so they are restated
	# here (same text, same clues) to come back to tonight's greeting instead.
	"tomas": {
		"night_bird": {
			"speaker": "Old Tomas",
			"text": "Saw it not an hour ago, going down the south road toward the Cole house. Small thing. Came no higher than my shoulder. Didn't walk like a man.",
			"give_clue": "tomas_night_bird",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"burials_n": {
			"speaker": "Old Tomas",
			"text": "The Pikes -- all four. The Hollands. Jon Miller. But Agnes Cole, the Fletchers and the Widow Mott came through alive. Somebody's doing something right.",
			"give_clue": "tomas_burials",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"mask_n": {
			"speaker": "Old Tomas",
			"text": "Found it in the compost heap behind this very wall, lens cracked. The bird's wearing a new one now -- I've seen it.",
			"give_clue": "tomas_found_mask",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night1": {
			"speaker": "Old Tomas",
			"text": "(He leans on his spade beside a fresh-cut grave, lantern at his feet.) Early for you to be out. I dig at night so the living needn't watch, and tonight I'm two holes ahead of the dying. Careful -- the bird walks this hour.",
			"choices": [
				{"text": "You've seen the bird?", "next": "night_bird"},
				{"text": "How many have you buried?", "next": "burials_n"},
				{"text": "There's a beaked mask in your shed.", "next": "mask_n", "requires_clue": "beaked_mask"},
				{"text": "Isn't it lonely out here?", "next": "fl_n1"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"fl_n1": {
			"speaker": "Old Tomas",
			"text": "The dead keep decent company. It's the living that stare.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night2": {
			"speaker": "Old Tomas",
			"text": "(He sits on an upturned bucket in his shed, a candle-stub beside him, nailing down a coffin lid.) Ground's too sodden to dig tonight, so I make boxes instead. Mind the mask on the bench -- I like it less, now the bird is abroad.",
			"choices": [
				{"text": "You've seen the bird?", "next": "night_bird"},
				{"text": "How many have you buried?", "next": "burials_n"},
				{"text": "There's a beaked mask in your shed.", "next": "mask_n", "requires_clue": "beaked_mask"},
				{"text": "Boxes for who?", "next": "fl_n2"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"fl_n2": {
			"speaker": "Old Tomas",
			"text": "For whoever's next. Nine since Sunday, and I'm out of planks for a tenth. They're counting on me, and I'm counting on God to run out of them first.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night3": {
			"speaker": "Old Tomas",
			"text": "(He sits in a back pew, hat in his hands, smelling of earth and tallow.) First time I've sat in this church since my wife went into the ground. I've dug every grave I mean to dig. Tomorrow we all lie in whatever hole is left.",
			"choices": [
				{"text": "You've seen the bird?", "next": "night_bird"},
				{"text": "How many have you buried?", "next": "burials_n"},
				{"text": "There's a beaked mask in your shed.", "next": "mask_n", "requires_clue": "beaked_mask"},
				{"text": "Why come to the church?", "next": "fl_n3"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"fl_n3": {
			"speaker": "Old Tomas",
			"text": "My spade was cold. And I wanted to hear somebody pray for me, just the once, instead of me standing at the foot of the hole listening to him pray for the rest.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
	},

	# ---------------------------------------------------------------- EDGAR
	"edgar": {
		"night_bird": {
			"speaker": "Edgar",
			"text": "Me? In that ridiculous beak? I've seen the thing -- down by the south road, earlier. Short. Quick on its feet. If I knew who was under it, I'd have their recipe and be a rich man.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night1": {
			"speaker": "Edgar",
			"text": "(He starts, one hand clutching a satchel that clinks.) Who's there? Keep your voice down -- I'm making a house call. These people need my tincture and they'll pay what they can. I've left a candle burning at home, so no thief gets ideas.",
			"give_clue": "edgar_night_trade",
			"choices": [
				{"text": "Are you the healer in the bird mask?", "next": "night_bird"},
				{"text": "What's in the satchel?", "next": "fl_n1"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"fl_n1": {
			"speaker": "Edgar",
			"text": "Tincture, vials, a little rue. A quack's kit, you'll say. Every man is a quack until the cure works, child, and mine will, by my reckoning, any day now.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night2": {
			"speaker": "Edgar",
			"text": "(He hurries along the lane, satchel hugged to his ribs, and hardly slows.) Don't walk with me -- they spit when I pass now. Two doors on this road have cursed my name since dusk, and a third would not even open to me.",
			"give_clue": "edgar_night_trade",
			"choices": [
				{"text": "Are you the healer in the bird mask?", "next": "night_bird"},
				{"text": "Why do they curse you?", "next": "fl_n2"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"fl_n2": {
			"speaker": "Edgar",
			"text": "Because the Pikes drank my tincture and died. Because the Hollands drank it and died. Reason enough for any village. Leave me be -- I've three vials and one more road.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night3": {
			"speaker": "Edgar",
			"text": "(He sits on a low wall between two graves, the satchel empty across his knees.) I came to count them, you know. Every name I ever sold to lies out here. If the tincture never worked, then what have I been all these years? Not a physician. A tradesman in graves.",
			"choices": [
				{"text": "Are you the healer in the bird mask?", "next": "night_bird"},
				{"text": "I saw you at the crossed house on the west road earlier.", "next": "fl_n3", "give_clue": "edgar_night_trade"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"fl_n3": {
			"speaker": "Edgar",
			"text": "(He nods without lifting his eyes.) Aye. I sold the last of it to a family there before dusk, knowing it wouldn't save them. Better they hope than know. That's the whole trade, child -- and tonight I cannot stomach it.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
	},

	# --------------------------------------------------------------- ANSELM
	"anselm": {
		"night1": {
			"speaker": "Brother Anselm",
			"text": "(He peers toward you, a candle guttering beside an open psalter.) Eh? Who's that? Speak up and come closer. I keep the candle for the old comfort of it -- I can scarcely tell its flame from the page.",
			"choices": [
				{"text": "What books do you have on medicine?", "next": "books"},
				{"text": "Who borrows the medical books?", "next": "borrowers"},
				{"text": "Who do you suspect is the secret healer?", "next": "suspect"},
				{"text": "Are YOU the secret healer?", "next": "self"},
				{"text": "Whose mark is the sheaf of wheat?", "next": "sheaf", "requires_clue": "library_ledger"},
				{"text": "Do you read at night?", "next": "fl_n1"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"fl_n1": {
			"speaker": "Brother Anselm",
			"text": "I recite, child. Seventy years of Psalms and not one forgotten. The eyes went first; the verses stayed.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night2": {
			"speaker": "Brother Anselm",
			"text": "(He is feeling slowly along the spines on the north wall, one trembling finger at a time.) You again? I was looking for the Herbal. They say the sick are many tonight; I thought I might at least learn what to boil for them, if my eyes would let me.",
			"choices": [
				{"text": "What books do you have on medicine?", "next": "books"},
				{"text": "Who borrows the medical books?", "next": "borrowers"},
				{"text": "Who do you suspect is the secret healer?", "next": "suspect"},
				{"text": "Are YOU the secret healer?", "next": "self"},
				{"text": "Whose mark is the sheaf of wheat?", "next": "sheaf", "requires_clue": "library_ledger"},
				{"text": "Can I read it for you?", "next": "fl_n2"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"fl_n2": {
			"speaker": "Brother Anselm",
			"text": "Kind child. But I know the Herbal's place on the wall as I know my own hand; it is the words I cannot see. No -- read it for yourself. Your eyes are worth more tonight than mine.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night3": {
			"speaker": "Brother Anselm",
			"text": "(He kneels stiffly on the flagstones by the east shelves, a worn rosary in his hands.) The last night, they tell me. I cannot go to the sick, but I can ask Heaven to hear a room full of old books. Speak, child. I am too old to be afraid and too blind to run.",
			"choices": [
				{"text": "What books do you have on medicine?", "next": "books"},
				{"text": "Who borrows the medical books?", "next": "borrowers"},
				{"text": "Who do you suspect is the secret healer?", "next": "suspect"},
				{"text": "Are YOU the secret healer?", "next": "self"},
				{"text": "Whose mark is the sheaf of wheat?", "next": "sheaf", "requires_clue": "library_ledger"},
				{"text": "Are you afraid?", "next": "fl_n3"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"fl_n3": {
			"speaker": "Brother Anselm",
			"text": "Of the dark? No -- it has kept me company for years. Of dying with no one left to catalogue the books? A little.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
	},

	# ------------------------------------------------------------------ HAL
	"hal": {
		"night1": {
			"speaker": "Hal",
			"text": "(He polishes the same mug he has polished all evening.) Late one, eh? Curfew's rung, but I don't turn anyone away. Not these days. Ale's thin, the fire's warm, and the cot's in the corner if you need it.",
			"choices": [
				{"text": "Tell me about the villagers.", "next": "people"},
				{"text": "How's business?", "next": "fl_n1"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"fl_n1": {
			"speaker": "Hal",
			"text": "Dead as a graveyard, if you'll forgive me. Half my regulars are in Tomas's tally. The other half drink to forget them.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night2": {
			"speaker": "Hal",
			"text": "(He stands with the heavy door-bar half lifted, peering out into the dark street.) Hurry in or hurry off -- I'm barring this door in a moment. Two regulars didn't come tonight, and I don't expect them back.",
			"choices": [
				{"text": "Tell me about the villagers.", "next": "people"},
				{"text": "Who didn't come?", "next": "fl_n2"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"fl_n2": {
			"speaker": "Hal",
			"text": "Old Jem the cooper and his boy. Twelve years Jem drank here. I left their mugs on the shelf. A man can't clear a mug off the shelf, can he?",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night3": {
			"speaker": "Hal",
			"text": "(He sits in a back pew, hat off, a forgotten bottle at his feet.) Never thought you'd find me in here. I left the tavern in Mira's keeping. A man wants company on the last night, even a priest's -- and God's, if He's listening.",
			"choices": [
				{"text": "Tell me about the villagers.", "next": "people"},
				{"text": "This isn't like you.", "next": "fl_n3"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"fl_n3": {
			"speaker": "Hal",
			"text": "No. I'd sooner wipe the bar than kneel. But the bar will be there tomorrow, if tomorrow is.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
	},

	# ------------------------------------------------------------- BEATRICE
	# She is never in the village after dark (the scene has her DAY_ONLY; her
	# oven is cold every night), so these only exist for completeness.
	"beatrice": {
		"night1": {
			"speaker": "Beatrice",
			"text": "(Flour dusts her arms to the elbow.) There you are, love. Early yet -- the oven's only just fired. Take a heel of last night's loaf while you wait; I keep a few back for the poor souls in the crossed houses.",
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
		"night2": {
			"speaker": "Beatrice",
			"text": "(She does not look up from the dough.) Two more loaves for the crossed doors, and not enough rye to go round. Sit if you must, love, but you'll get no gossip out of me tonight.",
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
		"night3": {
			"speaker": "Beatrice",
			"text": "(She wipes her hands slowly on her apron.) The last night. I've baked what flour I had left, and chalked every name I could on the slate. Whatever you want to say to me, love, say it while the oven's warm.",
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
	},

	# ---------------------------------------------------------------- AGNES
	"agnes": {
		"night1": {
			"speaker": "Agnes Cole",
			"text": "(A thin woman tosses on a straw pallet, her face still bright with the last of the fever.) ...Mother? No... you're too tall. Are you the bird? The bird comes later. It comes later, doesn't it?",
			"choices": [
				{"text": "Who is the bird?", "next": "bird"},
				{"text": "Did you ever see a face?", "next": "face", "requires_clue": "agnes_bird"},
				{"text": "What have you been eating?", "next": "eating"},
				{"text": "Rest, Agnes.", "action": "end"},
			],
		},
		"night2": {
			"speaker": "Agnes Cole",
			"text": "(Agnes sits up against the wall, a bowl of broth cooling in her hands.) You came back. The fever's gone -- I slept clean through till dark. You needn't stand so far off; I'm only weak now, not sick.",
			"choices": [
				{"text": "Who is the bird?", "next": "bird"},
				{"text": "Did you ever see a face?", "next": "face", "requires_clue": "agnes_bird"},
				{"text": "What have you been eating?", "next": "eating"},
				{"text": "Rest, Agnes.", "action": "end"},
			],
		},
		"night3": {
			"speaker": "Agnes Cole",
			"text": "(Agnes stands unsteadily beside the pallet, one hand on the wall, her eyes clear at last.) I can walk three steps now. Four, on a good hour. Whoever the bird is, I mean to thank them to their face before the sickness takes anyone else.",
			"choices": [
				{"text": "Who is the bird?", "next": "bird"},
				{"text": "Did you ever see a face?", "next": "face", "requires_clue": "agnes_bird"},
				{"text": "What have you been eating?", "next": "eating"},
				{"text": "Rest, Agnes.", "action": "end"},
			],
		},
	},

	# -------------------------------------------------------- THE BEAKED FIGURE
	# "flee" (the base node) carries the clue and the vanish choice.
	"masked_figure": {
		"night1": {
			"speaker": "???",
			"text": "(A figure in a long waxed coat and a beaked mask is bent over the doorstep, setting something down. Two glass eyes catch the light of your lantern. It is shorter than you expected -- slight, and very still.)",
			"choices": [
				{"text": "Wait! I have the fever -- please, help me!", "next": "flee"},
				{"text": "Who are you?", "next": "flee"},
			],
		},
		"night2": {
			"speaker": "???",
			"text": "(The beaked figure stands at the corner of the crossed house, a satchel clasped to its coat, head cocked toward the sound of your step. One gloved hand rests on the wall, as if it were very tired.)",
			"choices": [
				{"text": "Wait! I have the fever -- please, help me!", "next": "flee"},
				{"text": "Who are you?", "next": "flee"},
			],
		},
		"night3": {
			"speaker": "???",
			"text": "(The figure leans against the doorframe, shoulders heaving beneath the coat; it does not run at once. Two glass eyes find yours, and for a heartbeat you think it is going to speak.)",
			"choices": [
				{"text": "Wait! I have the fever -- please, help me!", "next": "flee"},
				{"text": "Who are you?", "next": "flee"},
			],
		},
	},
}
