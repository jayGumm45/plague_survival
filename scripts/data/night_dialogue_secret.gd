extends RefCounted
## Per-night dialogue for this level. See night_dialogue.gd for the format.
##
## Almaliq, 1345. Each suspect opens differently on night 1 (unease), night 2
## (more deaths, neighbours turning on one another) and night 3 (the last
## night: desperate, fatalistic), matching the spot they stand in that night
## (see night_schedule_secret.gd). Every greeting keeps the full set of
## clue-granting / accusing choices of the villager's ordinary "start" node, so
## no clue is ever lost to a night variant; the extra "nN_talk" nodes are pure
## flavour and grant nothing.

const NODES: Dictionary = {
	# ------------------------------------------------------------------ RASHID
	"rashid": {
		"night1": {
			"speaker": "Imam Rashid",
			"text": "(He kneels alone before the mihrab, a single lamp lit, and finishes his prayer before turning.) The city is holding its breath tonight, friend. Even the dogs have stopped barking. What troubles you at this hour?",
			"choices": [
				{"text": "Do you give alms to the sick?", "next": "alms"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Are you ever out after the curfew drum?", "next": "night_rounds", "requires_clue": "mosque_registry"},
				{"text": "How full was the mosque today?", "next": "n1_talk"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"n1_talk": {
			"speaker": "Imam Rashid",
			"text": "Half the congregation did not come to the noon prayer. I told myself it was the cold. A man in my position is permitted to lie to himself, once, on the first night.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night2": {
			"speaker": "Imam Rashid",
			"text": "(He stands at a crossed door on the mosque lane, a bundle of bread and coin in his arms, speaking low.) Two more households marked since yesterday, and already neighbours bar their doors against one another. I will not let the bread go unbroken for fear of whispers. Walk with me, or ask what you came to ask.",
			"choices": [
				{"text": "Do you give alms to the sick?", "next": "alms"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Are you ever out after the curfew drum?", "next": "night_rounds", "requires_clue": "mosque_registry"},
				{"text": "Why carry the alms yourself?", "next": "n2_talk"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"n2_talk": {
			"speaker": "Imam Rashid",
			"text": "Because a name read aloud from a pulpit is a name every neighbour learns to avoid. A loaf left on a step in the dark shames no one.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night3": {
			"speaker": "Imam Rashid",
			"text": "(He stands at the foot of the minaret, lamp guttering, his voice hoarse from calling the vigil himself -- no muezzin is left to do it.) This is a night for prayer, not for pretending. If God means to spare this city He will do it without my help; I only mean to be found at my post. Ask what you must.",
			"choices": [
				{"text": "Do you give alms to the sick?", "next": "alms"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Are you ever out after the curfew drum?", "next": "night_rounds", "requires_clue": "mosque_registry"},
				{"text": "Why the minaret?", "next": "n3_talk"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"n3_talk": {
			"speaker": "Imam Rashid",
			"text": "The muezzin died on the third day. Someone has to call the hours, even if no one answers from the windows.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
	},

	# ------------------------------------------------------------------ BUTRUS
	"butrus": {
		"night1": {
			"speaker": "Hakim Butrus",
			"text": "(Lantern lit, he is still at the bench, grinding something bitter long after the last patient has gone.) They come after dark now -- the ones who couldn't bear to be seen in daylight with the swelling. Sit, or state your business.",
			"choices": [
				{"text": "What do you treat people with?", "next": "practice"},
				{"text": "Where were you three nights ago?", "next": "absence", "requires_clue": "butrus_bench"},
				{"text": "I found a summons from the Citadel.", "next": "summons", "requires_clue": "butrus_summons"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Why work so late?", "next": "n1_talk"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"n1_talk": {
			"speaker": "Hakim Butrus",
			"text": "Because the line was out the door at noon and half of it will be dead by the next. A physician who sleeps tonight is a physician who has already decided.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night2": {
			"speaker": "Hakim Butrus",
			"text": "(He stands at the foot of the Citadel approach, bag in hand, glancing up the dark ramp.) I was sent for. That is all I will say on the matter, and all you'll learn from me in the dark. Ask quickly; I am expected.",
			"choices": [
				{"text": "What do you treat people with?", "next": "practice"},
				{"text": "Where were you three nights ago?", "next": "absence", "requires_clue": "butrus_bench"},
				{"text": "I found a summons from the Citadel.", "next": "summons", "requires_clue": "butrus_summons"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Who sent for you?", "next": "n2_talk"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"n2_talk": {
			"speaker": "Hakim Butrus",
			"text": "(He shakes his head.) Ask me about the bench, the bag, or the weather. Not that.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night3": {
			"speaker": "Hakim Butrus",
			"text": "(He is sitting on a stranger's doorstep, bag at his feet, too tired to be guarded.) Fourth house tonight, and not one I could help. A hakim who cannot heal is just a man who watches. Ask what you will -- I've nothing left worth hiding.",
			"choices": [
				{"text": "What do you treat people with?", "next": "practice"},
				{"text": "Where were you three nights ago?", "next": "absence", "requires_clue": "butrus_bench"},
				{"text": "I found a summons from the Citadel.", "next": "summons", "requires_clue": "butrus_summons"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Have you seen anyone recover?", "next": "n3_talk"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"n3_talk": {
			"speaker": "Hakim Butrus",
			"text": "A few. Not mine. There is a quiet hand at work in this city that has done better than my lancet, and I have stopped wishing it were mine.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
	},

	# ------------------------------------------------------------------ QARAJA
	"qaraja": {
		"night1": {
			"speaker": "Sergeant Qaraja",
			"text": "(He stands the gate watch with his spear grounded, the torch behind him throwing a long shadow down the lane.) Gate's shut and the drum has sounded. Anyone abroad now answers to me. State your business.",
			"choices": [
				{"text": "What does your watch actually guard?", "next": "duty"},
				{"text": "You served at the Bimaristan once?", "next": "bimaristan", "requires_clue": "qaraja_bimaristan_record"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Is the gate holding?", "next": "n1_talk"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"n1_talk": {
			"speaker": "Sergeant Qaraja",
			"text": "Nobody has tried to leave yet. Give it another night or two, and I'll be turning back more than thieves.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night2": {
			"speaker": "Sergeant Qaraja",
			"text": "(He is walking the caravan lane with a torch, boots loud on the packed earth.) Two of my men didn't report tonight -- one dead, one not answering his door. I'm covering the alleys myself. Keep to the middle of the lane, and keep your question short.",
			"choices": [
				{"text": "What does your watch actually guard?", "next": "duty"},
				{"text": "You served at the Bimaristan once?", "next": "bimaristan", "requires_clue": "qaraja_bimaristan_record"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Where are the rest of your men?", "next": "n2_talk"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"n2_talk": {
			"speaker": "Sergeant Qaraja",
			"text": "Dead, deserted, or barring their own doors. I can't tell which is worse, and I've stopped asking.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night3": {
			"speaker": "Sergeant Qaraja",
			"text": "(He sits on the edge of a barracks bench, helmet off for once, the room around him nearly empty.) Half the garrison has deserted; the rest are sick or praying. I'll keep my post until someone relieves me or I stop breathing, whichever comes first. What is it?",
			"choices": [
				{"text": "What does your watch actually guard?", "next": "duty"},
				{"text": "You served at the Bimaristan once?", "next": "bimaristan", "requires_clue": "qaraja_bimaristan_record"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Why stay?", "next": "n3_talk"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"n3_talk": {
			"speaker": "Sergeant Qaraja",
			"text": "A soldier who walks away from his gate was never a soldier. Besides -- where would I go that the sickness hasn't already been?",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
	},

	# ----------------------------------------------------------------- IBRAHIM
	"ibrahim": {
		"night1": {
			"speaker": "Ibrahim",
			"text": "(He sits at his desk in the crier's kiosk, a clay lamp burning low, the ledger open under his hand.) The names don't stop at sundown. I'm recording them while I still remember who was alive this morning. Ask, but mind the ink.",
			"choices": [
				{"text": "About your burial register...", "next": "register"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Why work so late?", "next": "n1_talk"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"n1_talk": {
			"speaker": "Ibrahim",
			"text": "Because the dead are owed their names, and the living are owed an accurate count of what the dead have cost them.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night2": {
			"speaker": "Ibrahim",
			"text": "(He stands at the mosque's charity registry, reed pen behind his ear, comparing one page against another with a frown.) The imam's alms and my burials don't tally the way they should, and I don't like what that makes me think of my neighbours. What do you need recorded, or asked?",
			"choices": [
				{"text": "About your burial register...", "next": "register"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Something doesn't tally?", "next": "n2_talk"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"n2_talk": {
			"speaker": "Ibrahim",
			"text": "(He taps the page.) Gaps. There are always gaps. I've stopped believing in coincidence; I just haven't decided what to believe in instead.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night3": {
			"speaker": "Ibrahim",
			"text": "(He is at the mosque wall with a lantern and a stub of chalk, copying names onto the plaster.) There won't be a clerk left to write them tomorrow, so I am writing them where the whole quarter can read them. Quickly -- the chalk is running out.",
			"choices": [
				{"text": "About your burial register...", "next": "register"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Who will read them?", "next": "n3_talk"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"n3_talk": {
			"speaker": "Ibrahim",
			"text": "God will. And anyone who survives, I hope. It is the only ledger I have ever kept that I wanted someone to audit.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
	},

	# ------------------------------------------------------------------ YUSUF
	"yusuf": {
		"night1": {
			"speaker": "Yusuf",
			"text": "(He is sitting up awake between the caravanserai divans, satchel in his lap, listening.) A traveler sleeps lightly in a strange city, and this one makes less noise each night than the last. Peace be upon you. What can I do for you?",
			"choices": [
				{"text": "What brought you to Almaliq?", "next": "journey"},
				{"text": "Seen anything odd at night?", "next": "sighting"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Can't you sleep?", "next": "n1_talk"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"n1_talk": {
			"speaker": "Yusuf",
			"text": "Not since Kashgar, if I'm honest. The road teaches you to keep one ear open. Tonight there is very little to hear, and that's worse.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night2": {
			"speaker": "Yusuf",
			"text": "(He is at the little shrine's door, wrapped in his cloak, lips moving in the dark.) Forgive me, I am midway through a prayer for the road, and for the people here who won't be on it. Two inns shut their doors today. Ask, and I'll answer as plainly as I can.",
			"choices": [
				{"text": "What brought you to Almaliq?", "next": "journey"},
				{"text": "Seen anything odd at night?", "next": "sighting"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "What are you praying for?", "next": "n2_talk"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"n2_talk": {
			"speaker": "Yusuf",
			"text": "Mostly that the neighbours stop looking at one another the way they do now. I have seen a city turn on itself once before, on the Tabriz road. It is not quick, and it is not kind.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night3": {
			"speaker": "Yusuf",
			"text": "(He is crouched by his satchel in the caravan yard, strapping it shut, the tethered camels shifting nearby.) I leave at first light, God willing -- or I do not, and then I won't. Either way I'd sooner settle my accounts tonight. What did you want to ask?",
			"choices": [
				{"text": "What brought you to Almaliq?", "next": "journey"},
				{"text": "Seen anything odd at night?", "next": "sighting"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Where will you go?", "next": "n3_talk"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"n3_talk": {
			"speaker": "Yusuf",
			"text": "Mecca, if the road is open. Home, if it isn't. Nowhere at all, if the fever has the last word. A pilgrim learns to be at peace with all three.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
	},

	# ------------------------------------------------------------------ MARZUQ
	"marzuq": {
		"night1": {
			"speaker": "Old Marzuq",
			"text": "(He is wrapped in his blanket at the gate, lantern at his feet, eyes half open.) Still my watch till dawn. Who passes here, passes through me first.",
			"choices": [
				{"text": "Who passes the gate after curfew?", "next": "gatekeeping"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Isn't it cold out here?", "next": "n1_talk"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"n1_talk": {
			"speaker": "Old Marzuq",
			"text": "Eleven winters, and this is the first one I've heard the gate creak with no wind to blame. Cold's the least of it.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night2": {
			"speaker": "Old Marzuq",
			"text": "(He is slumped on the edge of the watchman's divan in the guardpost, blanket round his shoulders, jerking awake.) Eh? Not asleep. Resting my eyes -- eleven years at the gate and my knees have never forgiven me. Gate's barred; no one is passing tonight. What is it?",
			"choices": [
				{"text": "Who passes the gate after curfew?", "next": "gatekeeping"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Don't you have a home to sleep in?", "next": "n2_talk"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"n2_talk": {
			"speaker": "Old Marzuq",
			"text": "Two streets that way, and nobody home to light the lamp. The guardpost has a divan and a door that bars. At my age that's a palace.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night3": {
			"speaker": "Old Marzuq",
			"text": "(He is back at the gate, sitting very upright, his lantern turned low as if saving the oil.) Nobody has come through since dusk -- not the night-soil men, not even the watch. Eleven years I've kept this gate, and I'd like to be here when it's over, one way or the other.",
			"choices": [
				{"text": "Who passes the gate after curfew?", "next": "gatekeeping"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Will you open it at dawn?", "next": "n3_talk"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"n3_talk": {
			"speaker": "Old Marzuq",
			"text": "If there is anyone left to open it for. A gate is only a door, friend. Doors are for people.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
	},

	# ------------------------------------------------------------------ DAWUD
	"dawud": {
		"night1": {
			"speaker": "Dawud",
			"text": "(He leans on his spade at the edge of a half-dug grave, a lantern hung from a marker stone.) Don't mind the hole. It isn't for you -- yet. Come to dig, or just to watch an old man work?",
			"choices": [
				{"text": "Tell me about the dead.", "next": "dead"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Why dig at night?", "next": "n1_talk"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"n1_talk": {
			"speaker": "Dawud",
			"text": "Because by morning there'll be two more to put in it, and the ground is hard enough already. The night is the only time I'm not interrupted by the families.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night2": {
			"speaker": "Dawud",
			"text": "(He is resting on the far path, mud to the knee, a row of fresh mounds behind him.) Eleven today, against four the day before. I stopped chalking the tally halfway through the morning; no one's counting but me. What do you want to know?",
			"choices": [
				{"text": "Tell me about the dead.", "next": "dead"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Are the families still coming?", "next": "n2_talk"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"n2_talk": {
			"speaker": "Dawud",
			"text": "Some. The rest are too afraid to stand near a grave in case it's catching, and the neighbours cross the lane when they see my spade. Even the grave-digger is being accused of something now.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night3": {
			"speaker": "Dawud",
			"text": "(He is sitting on the step of his hut, spade across his knees, too weary to rise.) I've dug my last trench, I think -- there's no one left strong enough to carry them here. Ask what you like. The dead are better company than the living tonight.",
			"choices": [
				{"text": "Tell me about the dead.", "next": "dead"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "What happens to the dead now?", "next": "n3_talk"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"n3_talk": {
			"speaker": "Dawud",
			"text": "They'll lie where they fall, and God will have to be their grave-digger. I'm only a man with a spade, and my back has stopped listening.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
	},

	# ------------------------------------------------------------------ IDRIS
	"idris": {
		"night1": {
			"speaker": "Idris",
			"text": "(He is standing near a blank stretch of wall, yoke set down beside him, and startles at your lantern.) Water doesn't keep to daylight hours any more than sickness does. I'm only resting my shoulders -- don't read more into it than a tired man and two empty jars.",
			"choices": [
				{"text": "You get everywhere in this quarter.", "next": "everywhere"},
				{"text": "Were you ever at the Bimaristan?", "next": "bimaristan", "requires_clue": "qaraja_bimaristan_record"},
				{"text": "Are you the secret healer?", "next": "self"},
				{"text": "Resting, at this hour?", "next": "n1_talk"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"n1_talk": {
			"speaker": "Idris",
			"text": "A man with a yoke rests where he can. Streets sleep early now; there's no one to see a water-carrier take his ease.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night2": {
			"speaker": "Idris",
			"text": "(He is on his round along the mosque lane, jars sloshing, his steps unhurried and careful.) Every doorway on this street has someone behind it asking for water at the wrong hour. I'll not stop long -- there are jars to fill before the cold gets into them.",
			"choices": [
				{"text": "You get everywhere in this quarter.", "next": "everywhere"},
				{"text": "Were you ever at the Bimaristan?", "next": "bimaristan", "requires_clue": "qaraja_bimaristan_record"},
				{"text": "Are you the secret healer?", "next": "self"},
				{"text": "Do people still ask for you?", "next": "n2_talk"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"n2_talk": {
			"speaker": "Idris",
			"text": "Gate, well, doorway, doorway. A water-carrier is a road with legs. And a few neighbours who once refused to drink from my jar now leave an empty one on the step and say nothing.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
		"night3": {
			"speaker": "Idris",
			"text": "(He stands by a loose paving stone in the dark, the yoke across his shoulders, looking more tired than frightened.) The last night, I think. Either the fever breaks or it doesn't. I've nothing more to carry but water -- and whoever is willing to drink it.",
			"choices": [
				{"text": "You get everywhere in this quarter.", "next": "everywhere"},
				{"text": "Were you ever at the Bimaristan?", "next": "bimaristan", "requires_clue": "qaraja_bimaristan_record"},
				{"text": "Are you the secret healer?", "next": "self"},
				{"text": "Is there anything I can do?", "next": "n3_talk"},
				{"text": "Accuse him of being the secret healer", "action": "accuse"},
				{"text": "Leave", "action": "end"},
			],
		},
		"n3_talk": {
			"speaker": "Idris",
			"text": "Drink. Rest. Look after the person nearest you. That is all anyone has ever been able to do, and it is more than most do.",
			"choices": [{"text": "(Back)", "next": "start"}],
		},
	},

	# --------------------------------------------------------- AMBIENT VILLAGERS
	"villager_amb2": {
		"night1": {
			"speaker": "A Porter",
			"text": "(He is slumped against a bale in the empty market, lantern turned low.) No caravan came in today. Nobody to carry for, and nowhere I'd rather be than where my pay might find me.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
		"night2": {
			"speaker": "A Porter",
			"text": "(He has bedded down on a mat at the caravanserai, rubbing his shoulders.) The market's shut up like a fist. I'll sleep here, where other bodies are breathing. It feels safer.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
		"night3": {
			"speaker": "A Porter",
			"text": "(He is shouldering a pack with a rope coiled over it.) I'm leaving with the last caravan, or on my own two feet. I'd rather die on a road than in a doorway.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
	},
	"villager_amb6": {
		"night1": {
			"speaker": "A Herder",
			"text": "(He is counting his goats by lantern, and then counting them again.) One short of yesterday. I count again and it's still one short. Quiet night. Too quiet.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
		"night2": {
			"speaker": "A Herder",
			"text": "(He is penning the last of his goats, hushing them.) Brought them in off the hill early. The old women say animals know. Mine won't stop trembling.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
		"night3": {
			"speaker": "A Herder",
			"text": "(He sits by the lane with an empty halter in his hands.) I let the goats go up the hill this evening. If I'm to be here at the end, they needn't be.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
	},
	"villager_amb7": {
		"night1": {
			"speaker": "A Dyer",
			"text": "(She rinses her stained hands in a bucket by lantern light.) Dye doesn't wash out, whatever they tell you. Neither does fear.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
		"night2": {
			"speaker": "A Dyer",
			"text": "(She stands by the shuttered bathhouse wall, shawl pulled up to her chin.) The hammam's been cold since the attendant died. I come to stand near the stones anyway -- they remember being warm.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
		"night3": {
			"speaker": "A Dyer",
			"text": "(She kneels on the cold flagstones of the mosque forecourt, her sleeves dark with indigo.) If this is the last night, I'd rather spend it where someone is praying.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
	},
	"villager_amb8": {
		"night1": {
			"speaker": "A Caravan Guard",
			"text": "(He leans on his spear, eyes on the dark end of the lane.) The caravan's three days overdue. Either the road is closed, or it's worse out there than in here.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
		"night2": {
			"speaker": "A Caravan Guard",
			"text": "(He stands near the west gate, spear grounded, watching the dark road.) Came to see if anyone was coming in. No one's coming in. A few have asked to go out.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
		"night3": {
			"speaker": "A Caravan Guard",
			"text": "(He sits among the tethered camels, one hand on a neck.) They're the only ones still eating well. I envy them.",
			"choices": [{"text": "Leave", "action": "end"}],
		},
	},
}
