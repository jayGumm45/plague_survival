extends RefCounted
## Per-night dialogue for this level. See night_dialogue.gd for the format.
##
## The Port of Messina, 1347. Night 1: the galley has just landed -- early fear
## and denial. Night 2: the dead are mounting, quarantine rumours, suspicion.
## Night 3: the last night -- desperate, fatalistic, confessions.
##
## Every "night<N>" greeting keeps the clue-granting / accusing choices of the
## villager's base "night" (or "start") node. The extra "n<N>_talk" nodes are
## flavour only: they never grant clues.

const _BK := {"text": "(Back)", "next": "start"}
const _LV := {"text": "Leave", "action": "end"}

const NODES: Dictionary = {
	# ------------------------------------------------------------ PADRE COSTANTINO
	"padre_costantino": {
		"night1": {
			"speaker": "Padre Costantino",
			"text": "(He feeds a brazier against the church wall, his cassock stiff with smoke.) The galley is barely in, and already the quay tells itself it is only a passing fever. I let them hope. Hope is cheaper than any medicine I carry.",
			"choices": [
				{"text": "What have you seen among the quarantined?", "next": "rites"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "What's this about a burned scroll?", "next": "burned", "requires_clue": "costantino_burned_scroll"},
				{"text": "What are you burning?", "next": "n1_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n1_talk": {
			"speaker": "Padre Costantino",
			"text": "Rushes and juniper, to sweeten the air. It's little enough, but the brazier gives the harbor row something to look at besides the sea.",
			"choices": [_BK],
		},
		"night2": {
			"speaker": "Padre Costantino",
			"text": "(He kneels at the altar and rises slowly when your lantern touches the stones.) Eleven rites said since the last bell, and I've lost count of the rest. They say the harbor master means to nail every sick door shut. Have you come to pray, or to bring me more names?",
			"choices": [
				{"text": "What have you seen among the quarantined?", "next": "rites"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "What's this about a burned scroll?", "next": "burned", "requires_clue": "costantino_burned_scroll"},
				{"text": "Why are you in the church tonight?", "next": "n2_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n2_talk": {
			"speaker": "Padre Costantino",
			"text": "Because the sealed doors won't open to me, and a shepherd with no flock to reach can only keep the lamp lit. I'd sooner be nailed in with the dying than locked out.",
			"choices": [_BK],
		},
		"night3": {
			"speaker": "Padre Costantino",
			"text": "(He stands before a plague-crossed door with the pyx in his hands, whispering through the planks.) If this is our last night, let it be a decent one. I give the sacrament through the keyhole to whoever can still hear me. Speak low.",
			"choices": [
				{"text": "What have you seen among the quarantined?", "next": "rites"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "What's this about a burned scroll?", "next": "burned", "requires_clue": "costantino_burned_scroll"},
				{"text": "Are you afraid?", "next": "n3_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n3_talk": {
			"speaker": "Padre Costantino",
			"text": "Every night. But a shepherd who flees at the first wolf is only a hired man, and I mean to be something more than that.",
			"choices": [_BK],
		},
	},

	# ------------------------------------------------------------ DONNA ISABELLA
	"donna_isabella": {
		"night1": {
			"speaker": "Donna Isabella",
			"text": "(She sits rigid beside a shuttered window, a pomander clutched at her wrist.) The quay is a stink of tar and terror, and I thank heaven my walls are thick. Sit across the room, if you must sit at all.",
			"choices": [
				{"text": "Your house never appears on the quarantine rolls.", "next": "confronted", "requires_clue": "isabella_bribery_letter"},
				{"text": "What do you make of the harbor?", "next": "dismiss"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Is your household safe?", "next": "n1_talk"},
				{"text": "Accuse her of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n1_talk": {
			"speaker": "Donna Isabella",
			"text": "The Lanza household has always been safe. I am not aware of any manner in which it could be otherwise.",
			"choices": [_BK],
		},
		"night2": {
			"speaker": "Donna Isabella",
			"text": "(She kneels at a bench in the church with her veil drawn tight, amber beads clicking.) I never pray where I can be watched, and yet here I am, watched. Two of my servants are coughing in the villa tonight. Do not look at me like that.",
			"choices": [
				{"text": "Your house never appears on the quarantine rolls.", "next": "confronted", "requires_clue": "isabella_bribery_letter"},
				{"text": "What do you make of the harbor?", "next": "dismiss"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "What are you praying for?", "next": "n2_talk"},
				{"text": "Accuse her of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n2_talk": {
			"speaker": "Donna Isabella",
			"text": "That the harbor master's seal holds, and that my name is never read aloud from a pulpit among the dead.",
			"choices": [_BK],
		},
		"night3": {
			"speaker": "Donna Isabella",
			"text": "(She stands at the quay's edge, cloak clutched shut, watching the black water as if it might send her a ship.) I offered a Venetian master a purse for a passage out. He laughed in my face. Do you know what a Lanza is worth tonight? Nothing at all.",
			"choices": [
				{"text": "Your house never appears on the quarantine rolls.", "next": "confronted", "requires_clue": "isabella_bribery_letter"},
				{"text": "What do you make of the harbor?", "next": "dismiss"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "You mean to run?", "next": "n3_talk"},
				{"text": "Accuse her of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n3_talk": {
			"speaker": "Donna Isabella",
			"text": "I would never say 'run.' I am merely considering the air in the hills. (Her voice cracks on the last word.)",
			"choices": [_BK],
		},
	},

	# ------------------------------------------------------------ CAPITANO GRIMALDI
	"capitano_grimaldi": {
		"night1": {
			"speaker": "Capitano Grimaldi",
			"text": "(He stands at the San Giorgio's gangplank, a lantern at his boots, eyes on every shadow along the quay.) The harbor master's men have counted my crew twice. Whatever they're counting for, no one will say the San Giorgio brought anything but honest cargo.",
			"choices": [
				{"text": "Tell me about your voyage.", "next": "voyage"},
				{"text": "Why is this manifest underlined twice?", "next": "rats", "requires_clue": "customs_manifest"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "How is your crew?", "next": "n1_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n1_talk": {
			"speaker": "Capitano Grimaldi",
			"text": "Tired, hungry, and some of them hot to the touch. They're below, and below they'll stay until I say otherwise.",
			"choices": [_BK],
		},
		"night2": {
			"speaker": "Capitano Grimaldi",
			"text": "(He stands in the customs house, hat crushed in one hand, before the notary's desk.) My papers are 'under review.' I've been under review since the first rat went over the side. Say what you want and be gone -- I've a notary to outwait.",
			"choices": [
				{"text": "Tell me about your voyage.", "next": "voyage"},
				{"text": "Why is this manifest underlined twice?", "next": "rats", "requires_clue": "customs_manifest"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "What does the notary want?", "next": "n2_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n2_talk": {
			"speaker": "Capitano Grimaldi",
			"text": "A fee. There is always a fee. He knows what the manifest says, and he knows that I know he knows.",
			"choices": [_BK],
		},
		"night3": {
			"speaker": "Capitano Grimaldi",
			"text": "(He faces the dark harbor, the San Giorgio's masts creaking behind him.) Half my crew is in the pit and the rest have run. They'll burn her at her moorings tomorrow, I expect, and me with her. Ask what you came to ask.",
			"choices": [
				{"text": "Tell me about your voyage.", "next": "voyage"},
				{"text": "Why is this manifest underlined twice?", "next": "rats", "requires_clue": "customs_manifest"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Would you sail, if you could?", "next": "n3_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n3_talk": {
			"speaker": "Capitano Grimaldi",
			"text": "On what crew? I'd cut her lines tonight if I had one hand left to haul.",
			"choices": [_BK],
		},
	},

	# ------------------------------------------------------------ NOTAIO RUGGERO
	"notaio_ruggero": {
		"night1": {
			"speaker": "Notaio Ruggero",
			"text": "(He paces outside the customs house with a bundle of papers under one arm, pausing for breath.) First night of the galley's stay, and every fee still stands -- plague or no plague. I do not conduct business in the open street, but I'll hear a question.",
			"choices": [
				{"text": "About your ledger...", "next": "ledger"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "I found a letter addressed to you.", "next": "confronted", "requires_clue": "isabella_bribery_letter"},
				{"text": "Why are you out here?", "next": "n1_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n1_talk": {
			"speaker": "Notaio Ruggero",
			"text": "The ink smells of the sea tonight. A man needs the air, even this air.",
			"choices": [_BK],
		},
		"night2": {
			"speaker": "Notaio Ruggero",
			"text": "(Candlelight on his ledgers, he doesn't look up, scratching.) Eleven new entries today -- 'deceased.' Four quills spent since Vespers. If you need a seal, it will cost you double; I'm the only man who still dares touch the stamp.",
			"choices": [
				{"text": "About your ledger...", "next": "ledger"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "I found a letter addressed to you.", "next": "confronted", "requires_clue": "isabella_bribery_letter"},
				{"text": "Anything amiss in the books?", "next": "n2_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n2_talk": {
			"speaker": "Notaio Ruggero",
			"text": "Only that more names are crossed out than added. The Lanza accounts excepted, which are... in order.",
			"choices": [_BK],
		},
		"night3": {
			"speaker": "Notaio Ruggero",
			"text": "(He kneels by a smoking iron pan in the plaza, feeding pages into the flame, and flinches when your lantern finds him.) Damp ledgers. Rot. They'd only spread the sickness, you understand -- fire is the one honest cure for paper.",
			"choices": [
				{"text": "About your ledger...", "next": "ledger"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "I found a letter addressed to you.", "next": "confronted", "requires_clue": "isabella_bribery_letter"},
				{"text": "What exactly is burning?", "next": "n3_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n3_talk": {
			"speaker": "Notaio Ruggero",
			"text": "Old receipts. Nothing a living man will need. (He feeds in one more sheet, and does not look at it.)",
			"choices": [_BK],
		},
	},

	# ------------------------------------------------------------ MASTRO CECCO
	"cecco": {
		"night1": {
			"speaker": "Mastro Cecco",
			"text": "(Kneading by the oven's glow, forearms white to the elbow.) Bread doesn't know there's a plague. It rises, it bakes, and half of Messina still eats. Bread, or questions?",
			"choices": [
				{"text": "What do you do with your extra loaves?", "next": "charity"},
				{"text": "Who carries them to the quarantined rows?", "next": "unknown"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Are you baking more than usual?", "next": "n1_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n1_talk": {
			"speaker": "Mastro Cecco",
			"text": "Double. The ones who can't come for it need it most, and no one's counting what I leave by the door.",
			"choices": [_BK],
		},
		"night2": {
			"speaker": "Mastro Cecco",
			"text": "(He stands on his own doorstep with a covered basket, glancing along the dark street.) Hush -- you'll frighten whoever comes for these. Six cloths folded on my step this morning, and not one footprint in the flour.",
			"choices": [
				{"text": "What do you do with your extra loaves?", "next": "charity"},
				{"text": "Who carries them to the quarantined rows?", "next": "unknown"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "You leave them out every night?", "next": "n2_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n2_talk": {
			"speaker": "Mastro Cecco",
			"text": "At dusk, and I never watch. A man who watches can be asked later what he saw.",
			"choices": [_BK],
		},
		"night3": {
			"speaker": "Mastro Cecco",
			"text": "(He sits on the church step, floury hands trembling, a single loaf in his lap.) I couldn't bake tonight. My apprentice is in the pit and my wife won't speak. I came to ask God what He wants of an old baker.",
			"choices": [
				{"text": "What do you do with your extra loaves?", "next": "charity"},
				{"text": "Who carries them to the quarantined rows?", "next": "unknown"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Will you bake tomorrow?", "next": "n3_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n3_talk": {
			"speaker": "Mastro Cecco",
			"text": "If there's a tomorrow, I'll bake it. That is the whole plan of my life, friend.",
			"choices": [_BK],
		},
	},

	# ------------------------------------------------------------ FRA BENEDETTO
	"fra_benedetto": {
		"night1": {
			"speaker": "Fra Benedetto",
			"text": "(He stands at the edge of his canvas infirmary, rubbing his eyes with the back of a wrist.) Every sick man from the San Giorgio is in my book, and three more will go to the pit by dawn, I fear. Ask quickly -- there's another to see to.",
			"choices": [
				{"text": "What happened to your satchel?", "next": "satchel"},
				{"text": "What about Suor Maria, alone at night?", "next": "maria"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "How many are in your care?", "next": "n1_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n1_talk": {
			"speaker": "Fra Benedetto",
			"text": "Eleven under canvas, fourteen at the lazaretto, and more with every tide. Numbers are all I have left to give them.",
			"choices": [_BK],
		},
		"night2": {
			"speaker": "Fra Benedetto",
			"text": "(He crouches in the lazaretto's far aisle, fingers on a sleeper's wrist.) Better I'm here than in my tent tonight -- the sisters need a surgeon at hand, and the talk is that the harbor master will seal this place by morning. Is it urgent?",
			"choices": [
				{"text": "What happened to your satchel?", "next": "satchel"},
				{"text": "What about Suor Maria, alone at night?", "next": "maria"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Sealed? With people inside?", "next": "n2_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n2_talk": {
			"speaker": "Fra Benedetto",
			"text": "A quarantine within the quarantine. The doors are to be nailed, living and dying alike. I mean to be on the inside with them.",
			"choices": [_BK],
		},
		"night3": {
			"speaker": "Fra Benedetto",
			"text": "(Among the cots under his canvas, he looks up like a man waking from a long fall.) Four of mine died since sundown. My tinctures are gone, my satchel is gone, and I've wondered all night whether anything I know has ever made a difference. Say what you came to say.",
			"choices": [
				{"text": "What happened to your satchel?", "next": "satchel"},
				{"text": "What about Suor Maria, alone at night?", "next": "maria"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Has anything you know made a difference?", "next": "n3_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n3_talk": {
			"speaker": "Fra Benedetto",
			"text": "(A long silence.) Some, perhaps. Whoever tends the quay's dying after dark seems to ease them better than I ever have. I've stopped asking how.",
			"choices": [_BK],
		},
	},

	# ------------------------------------------------------------ DONNA AGATA
	"agata": {
		"night1": {
			"speaker": "Donna Agata",
			"text": "(She sits on an upturned basket outside her hut, shelling dried pods.) The air's changed since the galley came in -- even the gulls sound different. Herbs, gossip or trouble? I haven't patience for riddles tonight.",
			"choices": [
				{"text": "What herbs do you keep?", "next": "herbs"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Do herbs help against this?", "next": "n1_talk"},
				{"text": "Accuse her of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n1_talk": {
			"speaker": "Donna Agata",
			"text": "They help bellies and nerves. Nothing helps the sickness itself, whatever the rue-sellers swear.",
			"choices": [_BK],
		},
		"night2": {
			"speaker": "Donna Agata",
			"text": "(Candles guttering, dried bunches swaying around her head, she doesn't turn.) My door's barred for a reason. Three people rapped on it tonight begging for a charm. I told them what I tell you: I sell herbs, not miracles.",
			"choices": [
				{"text": "What herbs do you keep?", "next": "herbs"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Why bar the door?", "next": "n2_talk"},
				{"text": "Accuse her of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n2_talk": {
			"speaker": "Donna Agata",
			"text": "Because a frightened town wants a witch, and a woman with jars of leaves is the nearest one to hand.",
			"choices": [_BK],
		},
		"night3": {
			"speaker": "Donna Agata",
			"text": "(She kneels at the roadside, pulling up a pale root by lantern-light.) A week ago I'd have hidden this. Now they're all too frightened to care what a herb-woman digs at night. Speak, or hold the lantern.",
			"choices": [
				{"text": "What herbs do you keep?", "next": "herbs"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "What are you gathering?", "next": "n3_talk"},
				{"text": "Accuse her of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n3_talk": {
			"speaker": "Donna Agata",
			"text": "Wort and nettle, where the carts went by. The ground is richest where the dead have passed. It's no cure -- only something to do with my hands.",
			"choices": [_BK],
		},
	},

	# ------------------------------------------------------------------------ PINO
	"pino": {
		"night1": {
			"speaker": "Pino",
			"text": "(He wipes down a bench outside the tavern, a rag over one shoulder.) Quiet tonight -- quieter than a plague port ought to be. They'll come in drunk soon enough. Ale, or just ears?",
			"choices": [
				{"text": "What's the gossip?", "next": "gossip"},
				{"text": "What about Nino?", "next": "nino"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Busy night?", "next": "n1_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n1_talk": {
			"speaker": "Pino",
			"text": "Sailors, a few lighter crews off the galley. They drink twice as fast as they used to, and pay in whatever they have.",
			"choices": [_BK],
		},
		"night2": {
			"speaker": "Pino",
			"text": "(He stokes his own hearth, the tavern half-lit and the shutters barred.) I've doubled the bar on the door and halved the ale. A man who coughs here doesn't get served twice. Don't take it personally.",
			"choices": [
				{"text": "What's the gossip?", "next": "gossip"},
				{"text": "What about Nino?", "next": "nino"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "You turn people away?", "next": "n2_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n2_talk": {
			"speaker": "Pino",
			"text": "The coughers, aye. God forgive me, I've a tavern to keep and a neck to keep with it.",
			"choices": [_BK],
		},
		"night3": {
			"speaker": "Pino",
			"text": "(He stands in the tavern door with the bolt in his hand, face grey with fatigue.) Last call, and likely the last night -- I'm barring up early. Whoever's still thirsty can drink with the Lord. Quickly, what is it?",
			"choices": [
				{"text": "What's the gossip?", "next": "gossip"},
				{"text": "What about Nino?", "next": "nino"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Will you open tomorrow?", "next": "n3_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n3_talk": {
			"speaker": "Pino",
			"text": "If anyone's left to pour for. I'll pour for the ghosts if I must.",
			"choices": [_BK],
		},
	},

	# ------------------------------------------------------------------------ NINO
	"nino": {
		"night1": {
			"speaker": "Nino",
			"text": "(He's three ales deep at Pino's table, loud as ever, boots up on a stool.) First night ashore for the lighter crews and I'm celebrating being alive. What is it?",
			"choices": [
				{"text": "Seen anything odd?", "next": "sighting"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Heavy work today?", "next": "n1_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n1_talk": {
			"speaker": "Nino",
			"text": "Thirty crates off the San Giorgio's lighter before noon, and not one man willing to look inside the hold. I looked. Rat droppings and... never mind.",
			"choices": [_BK],
		},
		"night2": {
			"speaker": "Nino",
			"text": "(He's slumped on a barrel near the hearth, quieter now, his ale untouched.) Two lads from my gang didn't turn up this morning. The foreman says they've gone home sick. Nobody says what 'sick' means. Go on, ask.",
			"choices": [
				{"text": "Seen anything odd?", "next": "sighting"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Are you afraid?", "next": "n2_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n2_talk": {
			"speaker": "Nino",
			"text": "I'm a dockhand. I'm afraid of the foreman. This is a different thing, and I don't have a name for it yet.",
			"choices": [_BK],
		},
		"night3": {
			"speaker": "Nino",
			"text": "(He sits on the tavern step, a half-empty cup between his feet, staring at the quay.) Pino barred the door on me. First time in three years. Said I looked flushed. I'm just drunk. I'm only drunk... aren't I? What do you want?",
			"choices": [
				{"text": "Seen anything odd?", "next": "sighting"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Are you ill?", "next": "n3_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n3_talk": {
			"speaker": "Nino",
			"text": "Don't. I'll know in the morning. Better to know nothing until then.",
			"choices": [_BK],
		},
	},

	# ------------------------------------------------------------------------ TURI
	"turi": {
		"night1": {
			"speaker": "Turi",
			"text": "(He crouches at the quay edge, coiling a line he has no reason to coil, and his eyes flick from your lantern and away.) Late for a walk. Curfew's near. Say what you came to say and let a tired man be.",
			"choices": [
				{"text": "Why do you smell of citron, out on the rope all day?", "next": "citron", "requires_clue": "nino_turi_sighting"},
				{"text": "What's in the satchel?", "next": "n1_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n1_talk": {
			"speaker": "Turi",
			"text": "My tools and my supper. A dockhand carries both, friend.",
			"choices": [_BK],
		},
		"night2": {
			"speaker": "Turi",
			"text": "(He stands in the shed's doorway, one hand on the latch, a shuttered lantern at his hip.) Nino's at Pino's again, so the shed's mine. Don't linger -- the watch is jumpy tonight. What do you want?",
			"choices": [
				{"text": "Why do you smell of citron, out on the rope all day?", "next": "citron", "requires_clue": "nino_turi_sighting"},
				{"text": "Where do you go at night?", "next": "n2_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n2_talk": {
			"speaker": "Turi",
			"text": "(A beat.) For air. A sailor's habit. The shed's too close, with the hold-stink still in the planks.",
			"choices": [_BK],
		},
		"night3": {
			"speaker": "Turi",
			"text": "(He's at the edge of the infirmary yard, his lantern low, a clinking sack on one shoulder.) You shouldn't be out here either. Whatever you came to say, say it quick, and then forget where you found me. Please.",
			"choices": [
				{"text": "Why do you smell of citron, out on the rope all day?", "next": "citron", "requires_clue": "nino_turi_sighting"},
				{"text": "Why are you here, of all places?", "next": "n3_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n3_talk": {
			"speaker": "Turi",
			"text": "Rope for the tent. They've nobody left to mend the lines. A man can't just stand by, can he?",
			"choices": [_BK],
		},
	},

	# ------------------------------------------------------------------------ COLA
	"cola": {
		"night1": {
			"speaker": "Cola",
			"text": "(Lantern at the lip of the pit, his shovel biting earth.) Nine today, and the first night's the easy one, they tell me. They tell me it gets worse. I don't doubt them. Come to dig, or to watch?",
			"choices": [
				{"text": "Tell me about the dead.", "next": "dead"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Do you ever sleep?", "next": "n1_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n1_talk": {
			"speaker": "Cola",
			"text": "Afternoons, like an owl, in the lee of the pit wall. The dead keep their own hours, and so do I.",
			"choices": [_BK],
		},
		"night2": {
			"speaker": "Cola",
			"text": "(He's at the lazaretto rope with a handcart, a vinegar-soaked rag across his face.) Twenty-two today. The sisters pass them out the back and I carry them to the pit. Lighter work than waiting for the quarantine to end -- not by much. What is it?",
			"choices": [
				{"text": "Tell me about the dead.", "next": "dead"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "Is the pit far from here?", "next": "n2_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n2_talk": {
			"speaker": "Cola",
			"text": "A hundred paces, and every pace feels longer than the one before it.",
			"choices": [_BK],
		},
		"night3": {
			"speaker": "Cola",
			"text": "(He sits on the pit's edge, shovel across his knees, a flask in his hand.) Quit digging an hour ago. The ground can't take any more. I'm a gravedigger, friend, and I've run out of ground. Ask your questions.",
			"choices": [
				{"text": "Tell me about the dead.", "next": "dead"},
				{"text": "Who do you suspect?", "next": "suspect"},
				{"text": "What will you do?", "next": "n3_talk"},
				{"text": "Accuse him of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n3_talk": {
			"speaker": "Cola",
			"text": "Dig wider. What else is there? There's always wider.",
			"choices": [_BK],
		},
	},

	# --------------------------------------------------------------------- SUOR MARIA
	"suor_maria": {
		"night1": {
			"speaker": "Suor Maria",
			"text": "(She wrings out linen between the pallets, sleeves rolled to the elbow.) Fifteen of ours by evening, and two of the sisters have sore throats. It's only the first night, Mother Superior says. May God reward her certainty. What is it?",
			"choices": [
				{"text": "What herbs do you carry?", "next": "herbs"},
				{"text": "Are you ever alone at night?", "next": "alone"},
				{"text": "Are you the secret healer?", "next": "self"},
				{"text": "Who sits with the dying?", "next": "n1_talk"},
				{"text": "Accuse her of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n1_talk": {
			"speaker": "Suor Maria",
			"text": "We take turns -- a sister to each hall and another within call. None of us is left to herself.",
			"choices": [_BK],
		},
		"night2": {
			"speaker": "Suor Maria",
			"text": "(She stands at the quarantine rope with a pot of gruel, a veil tied over her face.) We pass food across the rope; none of us may cross to the town. The harbor master's rule, and I'm afraid he's right. Is it supper you want?",
			"choices": [
				{"text": "What herbs do you carry?", "next": "herbs"},
				{"text": "Are you ever alone at night?", "next": "alone"},
				{"text": "Are you the secret healer?", "next": "self"},
				{"text": "Isn't this dangerous?", "next": "n2_talk"},
				{"text": "Accuse her of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n2_talk": {
			"speaker": "Suor Maria",
			"text": "Everything is. Sister Agnese held this very pot yesterday. This morning she's in the pit.",
			"choices": [_BK],
		},
		"night3": {
			"speaker": "Suor Maria",
			"text": "(She kneels at a pallet, wiping a young face, and rises only slowly.) Most of my sisters have gone to Our Lord. Three of us are left, and the surgeon. Ask what you will, but ask at the bedside. I will not leave them.",
			"choices": [
				{"text": "What herbs do you carry?", "next": "herbs"},
				{"text": "Are you ever alone at night?", "next": "alone"},
				{"text": "Are you the secret healer?", "next": "self"},
				{"text": "Can you rest at all?", "next": "n3_talk"},
				{"text": "Accuse her of being the plague doctor", "action": "accuse"},
				_LV,
			],
		},
		"n3_talk": {
			"speaker": "Suor Maria",
			"text": "I'll rest in Heaven, or tomorrow -- whichever comes first.",
			"choices": [_BK],
		},
	},

	# ------------------------------------------------------------------ SANTUZZA
	"santuzza": {
		"night1": {
			"speaker": "Santuzza",
			"text": "(She sits just inside the rope, wrapped in a grey blanket.) They put me by the door so I can see the harbor. Not that there's much to see in the dark.",
			"choices": [
				{"text": "Who has been tending you?", "next": "visitor"},
				_LV,
			],
		},
		"night2": {
			"speaker": "Santuzza",
			"text": "(She's awake, arms around her knees.) I can't sleep. The coughing on the other pallets keeps me up. I keep counting who has stopped.",
			"choices": [
				{"text": "Who has been tending you?", "next": "visitor"},
				_LV,
			],
		},
		"night3": {
			"speaker": "Santuzza",
			"text": "(She sits upright now, a little colour back in her face.) I walked to the door this evening without holding the wall. The sisters cried. I know it's rude to be hopeful here, but I am.",
			"choices": [
				{"text": "Who has been tending you?", "next": "visitor"},
				_LV,
			],
		},
	},

	# ------------------------------------------------------------ MASKED FIGURE
	"masked_figure": {
		"night1": {
			"speaker": "???",
			"text": "(At the sealed house, a beaked figure kneels by the door, setting a small clay cup on the sill. It rises as your lantern falls on it -- slight, quiet, glass eyes glinting.)",
			"choices": [
				{"text": "Wait! I have the fever -- please, help me!", "next": "flee"},
				{"text": "Who are you?", "next": "flee"},
			],
		},
		"night2": {
			"speaker": "???",
			"text": "(Beyond the lazaretto rope, a beaked figure is pressed against the plank wall, a cloth bundle under one arm. The mask turns toward you slowly. The stillness of it is the stillest thing in the harbor.)",
			"choices": [
				{"text": "Wait! I have the fever -- please, help me!", "next": "flee"},
				{"text": "Who are you?", "next": "flee"},
			],
		},
		"night3": {
			"speaker": "???",
			"text": "(In the lane by the tavern, a beaked figure is hurrying, a shuttered lantern at its hip -- and it stops dead in your light, shoulders rising and falling with a breath that sounds a great deal like a tired man's.)",
			"choices": [
				{"text": "Wait! I have the fever -- please, help me!", "next": "flee"},
				{"text": "Who are you?", "next": "flee"},
			],
		},
	},

	# ------------------------------------------------------------------- AMBIENT
	"enzo": {
		"night1": {
			"speaker": "Enzo",
			"text": "(He hauls a crate off the San Giorgio's lighter by lantern-light.) Night shift, double rate, and nobody wants it. I want it. A man doesn't argue with double rate.",
			"choices": [_LV],
		},
		"night2": {
			"speaker": "Enzo",
			"text": "(He nurses a cup in a corner of the tavern, boots still wet.) The foreman's gone, so I'm drinking to his health. Or his funeral. One or the other.",
			"choices": [_LV],
		},
		"night3": {
			"speaker": "Enzo",
			"text": "(He sits on a sack in the warehouse, rolling a rag between his hands.) Nobody's hauling anything anymore. I'm just sitting where it's warm and where the dead aren't. Don't tell the foreman.",
			"choices": [_LV],
		},
	},
	"rizzo": {
		"night1": {
			"speaker": "Rizzo",
			"text": "(Coiling rope at the quay, eyeing the galleys.) They say the San Giorgio's crew sleep in shifts, because they're afraid of what stirs below. I've heard it too. Scratching. Don't go near.",
			"choices": [_LV],
		},
		"night2": {
			"speaker": "Rizzo",
			"text": "(He's out on the west quay, staring across the dark gulf.) I walked out here so I wouldn't have to smell it. The wind still brings it.",
			"choices": [_LV],
		},
		"night3": {
			"speaker": "Rizzo",
			"text": "(He sits against a bollard with a bundle at his feet.) I'm taking a skiff at first light, whoever says what. A man who can row can be somewhere else.",
			"choices": [_LV],
		},
	},
	"peppe": {
		"night1": {
			"speaker": "Peppe",
			"text": "(He mends a net by lantern-light.) No fish, so nets are all I can mend. Pay me no mind -- sleep's overrated anyway.",
			"choices": [_LV],
		},
		"night2": {
			"speaker": "Peppe",
			"text": "(He stands at the quay edge with a net over one arm.) Two of the fishing families went inland last night. I've half a mind to row after them.",
			"choices": [_LV],
		},
		"night3": {
			"speaker": "Peppe",
			"text": "(He's curled beside a crate in the warehouse, net across his knees, mostly talking to himself.) A roof, at least. I mended the last net today, and now I've nothing to mend, I've nothing to hold onto.",
			"choices": [_LV],
		},
	},
	"micheli": {
		"night1": {
			"speaker": "Micheli",
			"text": "(He sits on the cistern's rim, boots swinging.) I'm supposed to be home. Papà says the ghosts come out at night. I want to see one.",
			"choices": [_LV],
		},
		"night2": {
			"speaker": "Micheli",
			"text": "(He waits on the bakery step, hugging himself against the cold.) Mastro Cecco leaves bread. I'm only checking that none of it goes to waste.",
			"choices": [_LV],
		},
		"night3": {
			"speaker": "Micheli",
			"text": "(He sits on the shed floor beside the straw pallets, wrapped in a stolen scrap of sailcloth.) Papà didn't come home. The dockhands said I could sleep here. It's all right. It's warm.",
			"choices": [_LV],
		},
	},
	"bando": {
		"night1": {
			"speaker": "Bando the Crier",
			"text": "(He bellows across the empty square.) By order of the harbor master, curfew at the evening bell! All doors to be barred, and let no one say Messina kept no order!",
			"choices": [_LV],
		},
		"night2": {
			"speaker": "Bando the Crier",
			"text": "(Hoarse, he cries toward the lazaretto rope.) By order of the harbor master -- sealed doors are not to be opened! Any soul found crossing the rope will go to the pit with the rest!",
			"choices": [_LV],
		},
		"night3": {
			"speaker": "Bando the Crier",
			"text": "(His voice has gone to a whisper.) By order of... (He swallows.) The harbor master's dead, they say. I don't know whose order this is anymore. I keep crying it anyway. It keeps the dark off.",
			"choices": [_LV],
		},
	},
	"donna_pietra": {
		"night1": {
			"speaker": "Donna Pietra",
			"text": "(She clutches her bundle at the head of the west road.) We leave at first light for the Catania road. The mule's ill, but the road is long and our choices are few.",
			"choices": [_LV],
		},
		"night2": {
			"speaker": "Donna Pietra",
			"text": "(Further along the west road now, children asleep against her.) We've made two miles. A man at the toll said the plague has reached Taormina. I called him a liar. He didn't argue.",
			"choices": [_LV],
		},
	},
}
