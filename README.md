# Plague Survival

A first-person 3D survival-mystery built in Godot 4.7. You wake up with the
plague in your own village, and you won't live past the **third night**.
Somewhere in the village a healer in a beaked mask is secretly curing the
sick. Work out who they are, prove it to their face, and get the cure
before dawn of the fourth day.

## Controls

| Action | Key |
|---|---|
| Move | `W A S D` |
| Sprint | `Shift`, or double-tap `W` and hold |
| Jump | `Space` (jumping while moving gives a forward burst) |
| Look | Mouse |
| Interact / talk / read | `E` |
| Journal | `J` |
| Map | `M` |
| Close menu | `Esc` |

## Sound and feel

- Footsteps change with the ground: cobbles, dirt trails, grass, boards and
  church flagstones.
- Talking eases the camera in on the speaker.
- Evidence opens in a close-up. Click the ringed details to examine them;
  only the telling detail writes a clue into the journal.
- Music follows the hour (lute by day, a drone at night, dread on the last
  day). **N** turns it off.

- The game opens on four leaves of an illuminated chronicle (click or
  `Space` to turn, `Esc` to skip), and winning unrolls a final one. The
  text lives in `scripts/ui/intro_screen.gd`.

- Dialogue types itself out with a voice pitched per villager. **Click, `E`
  or `Space`** shows the whole line at once.
- New clues arrive as a journal card stamped with a wax seal.
- Accusations get their own staging: a heartbeat, evidence slamming down,
  and a held silence before the verdict.
- The fever worsens over the three days: a red vignette creeping in from
  the screen's sides, coughing, muffled ambience, and the occasional
  unsettling glance down at a sore-marked arm.
- All sounds are generated in code. To replace one, drop a file into
  `audio/` (see `audio/README.txt` for the names).

## Running it

Open the project in Godot 4.7+ and press Play. `Village.tscn` is the main
scene. There's nothing to build; it's pure GDScript + built-in nodes.

Headless logic test (checks every clue is reachable, the schedules, and the
accusation rules):

```
godot --headless --path . res://tests/test_mystery.tscn
```

## Time: the day/night cycle

- You wake on **Day 1 at 07:00**. A day runs dawn to dawn; night is
  **20:00–06:00**. You die at **06:00 on the fourth morning**.
- One in-game hour takes 25 real seconds, so a full day is ~10 minutes and
  a whole run is ~30 minutes. **The clock never pauses for you**: it keeps
  running while you read the journal, talk to someone, or study a book, so
  reading costs time.
- The HUD shows the day, the time, a sun/moon dial, your stamina, and how
  many nights remain. Title cards mark each dawn and nightfall.
- **Almost every building has a bed** (a cot, straw pallet, or in Almaliq a
  low divan). Walk up and press `E` to sleep in any of them; beds are free
  to use and work exactly like the tavern cot below.
- You can **sleep** on the cot in the tavern or **pray** in a church pew
  to skip ahead to nightfall or dawn, or rest for four hours. **Every rest
  skips at least four hours**, so "sleep until nightfall" is only offered
  when nightfall is that far away.
- **Every night is different.** Villagers keep different hours on nights
  1, 2 and 3 (the priest keeps vigil, then makes his rounds, then tolls the
  bell) and open with different words each night as the plague worsens.
  Schedules live in `scripts/data/night_schedule_<level>.gd` and greetings
  in `scripts/data/night_dialogue_<level>.gd`. The table below shows the
  original village's *first* night; test with
  `res://tests/test_beds_nights.tscn`.
- The village changes after dark. Some people move, some disappear, some
  appear, and a few clues only exist at night (or only by day). Street
  lamps come on and you carry a lantern.

## Stamina

You can only do so much before you need to rest. Talking to someone costs
**8** stamina, examining an object or reading a book **5**, and picking
something up **5**; the interact prompt shows the cost. Moving, looking,
the journal and the map are free, and so are the cot and the pew. With
nothing left you can't start new conversations or examine anything until
you rest. A rest of four hours or more restores you completely.

## Finding your way around

The village is built so you can tell places apart and find them again:

- **Every building looks different**: a gothic stone church (buttresses,
  lancet windows with coloured glass, a rose window, an apse and a belfry
  tower with a spire), a jettied half-timbered tavern, a bakery with a
  striped awning and a brick oven, a stone library, a crenellated manor, a
  smithy under an open porch, stables with horses, a great barn, a
  watermill with a turning wheel, and seven different homes (a sod-roofed
  hovel, a thatched cottage, a cruck house, a stone cottage, a boarded-up
  plague house, a jettied townhouse and a plank shack). All of them are
  furnished inside.
- **Signs**: each named building has a painted board over its door and a
  swinging hanging sign with an emblem (a loaf, a mug, an anvil...).
- **Trails** link every building, and the market square is cobbled.
- **Signposts** with arrow boards stand at the square and the crossroads,
  pointing to each place. `M` opens the map.
- **Rats** scuttle along the trails and nose around the food buildings.
  They scatter if you come near, and more come out after dark.

## How the mystery works

Seven villagers can be accused:

| Villager | Where by day | Where at night |
|---|---|---|
| Father Aldric, priest | Church | Church (vigil) |
| Mira, herbalist | Herbalist's hut | Tavern |
| Old Tomas, gravedigger | Gravedigger's shed | Graveyard, with a lantern |
| Beatrice, baker | Bakery | ? |
| Edgar Vance, apothecary | Apothecary (far NW) | ? |
| Brother Anselm, librarian | Library | Library |
| Hal, tavern keeper | Tavern | Tavern |

There's also **Agnes Cole**, a recovering patient in the crossed house on
the south road. On some nights a **beaked figure** turns up there too.

Clues come in three kinds, and the journal (`J`) sorts them into tabs:

- **Evidence**: things you examine in the world (slates, ledgers, a mask,
  an oven, a brazier...).
- **Testimony**: what people tell you. Everyone suspects *someone*, and
  most people point at two others. Hal will gossip about every villager if
  you ask him about them one by one. Some dialogue options only appear
  once you've found a related clue, so go back and talk to people again.
- **Books & Records**: the **Library** (east of the square) has a lending
  ledger and four books. They give you the background you need to read
  the other clues correctly.

The journal is an open book: pick a ribbon bookmark (or use the left and right
arrow keys), then an entry. Unread entries are marked in red.

The **Suspects** tab lists every clue that mentions each villager. You can
mark each one *Undecided / Suspicious / Prime suspect / Cleared*. The game
never scores suspicion for you.

### Accusing someone

Choose *Accuse* in a conversation and they challenge you three times. Only journal entries that concern the accused are offered. Each
time you present one clue from your journal as proof of:

1. their **medical learning**,
2. that they've actually **healed the sick**, and
3. that **they** are the one behind the **mask**.

You only find out whether it worked after all three. Accuse the wrong
person, or bring the right person the wrong proof, and you're put in the
stocks: **4 in-game hours lost**. You can withdraw an accusation at any
point before the third piece of proof without penalty.

<details>
<summary><b>Spoiler: the solution</b></summary>

**Beatrice the baker** is the plague doctor. She trained at the medical
school of Salerno, which admitted women, and she smuggles her cure into
the crossed houses inside her charity bread.

- **Learning:** the library ledger shows the *Salernitan Rule of Health*
  was borrowed three times by a *sheaf of wheat*, which is the bakers'
  guild mark (*Rule of the Bakers' Guild*, and the bakery sign is "The
  Wheat Sheaf"). Hal says she came from "Salerno way". The Salerno book
  has flour between its pages.
- **Healing:** her bakery slate lists the houses she brings bread to:
  Cole, Fletcher, Mott, and Miller (who refused). Tomas's burial tally and
  Aldric's rounds say exactly Cole, Fletcher and Mott survived, and Miller
  died. Agnes says the bird smells of warm crust and asks whether she's
  eaten her bread.
- **The mask:** the discarded mask in Tomas's shed is stuffed with
  caraway and aniseed. The treatise lists what normally goes in a beak and
  doesn't include them, while the herbal and the bakers' rule say bakers
  use them. At night Beatrice is gone, the beaked figure (short and slight)
  is out, and her oven is stone cold, even though she claims she bakes all
  night.

Accepted proof is defined in `DialogueDatabase.DOCTOR_PROOF`.

Red herrings: **Edgar** (nightshade buyer, candle burning all night, a
serpent-and-staff ring, out at night) is a quack whose customers all die,
and the ring is just his guild ring. **Aldric** (studied in Paris, took
*On Anatomy*) burned the book. **Mira** has herb knowledge but sits in the
tavern every night. **Tomas** owns the mask but found it in the compost
heap. **Anselm** is nearly blind and never leaves the library.
</details>

## Architecture

```
scripts/
  autoload/
    game_manager.gd      # the clock (day/night, 3 days), resting, win/lose state
    journal_manager.gd   # clue database, discovery times, player's suspect marks
  data/
    dialogue_database.gd # every NPC tree + "object" trees (books, oven...) + doctor proof
  player/player.gd       # FPS movement, mouse look, interact raycast, night lantern
  npc/npc.gd             # villager: dialogue, day/night position & presence, lantern
  npc/character_rig.gd   # procedural villager body, faces, idle animations
  npc/npc_looks.gd       # each villager's look and personality
  interactables/
    clue_item.gd         # a one-time pickup (the ring)
    inspectable.gd       # anything you examine/read; builds its own collider
  world/
    village_decor.gd     # lays the village out; signs, graveyard, lamps, trees
    architecture.gd      # builds a walkable building: shell, roof, windows, doors
    story_buildings.gd   # church, shed, herb hut, bakery, apothecary, library, tavern, manor
    farm_buildings.gd    # smithy, stables, barn, mill and the seven cottages
    furnish.gd / prims.gd# furniture, props and mesh helpers
    surf.gd              # material presets for shaders/surface.gdshader
    trails.gd            # trail network, cobbled square, signposts
    rat.gd / rat_manager.gd
    day_night.gd         # sun/moon/sky/fog/street lamps driven by the clock
  ui/                    # HUD + sky dial, journal tabs, dialogue/confrontation, end screen
shaders/
  surface.gdshader       # procedural stone/plank/thatch/tile/cobble/grass... materials
  trail.gdshader         # dirt trails and the cobbled square
tests/test_mystery.tscn  # headless smoke test of the mystery logic and the world
tests/preview_shots.tscn # dev tool: screenshots of villagers, buildings, trails
tests/perf_probe.tscn    # dev tool: draw calls and frame time from a few viewpoints
```

The look of the world needs no image files: walls, roofs, floors and ground
use one procedural shader (`surface.gdshader`) that projects patterns in
metres, so a stone wall has the same block size on any building.

Three autoloads drive everything:
- **GameManager**: the clock and win/lose state. Nothing else owns time.
  Emits `time_changed`, `day_changed`, `period_changed(is_night)`.
- **JournalManager**: which clues have been found (and when), plus the
  player's own verdicts. It's pure data and doesn't know who the doctor is.
- **UIManager**: a scene-based autoload that owns the HUD, journal,
  dialogue box, and end screen. Any NPC or object talks to it
  (`UIManager.start_dialogue(...)`, `UIManager.rest_for(...)`).

Who the doctor is lives in the level: exactly one NPC in `Village.tscn`
(Beatrice) has `is_doctor` checked. An accusation succeeds only if that
flag is true **and** the three presented clues match that NPC's entry in
`DialogueDatabase.DOCTOR_PROOF`.

## Extending it

- **Add a clue**: add an entry to `CLUE_DB` in `journal_manager.gd` (title,
  journal summary, kind, and who it's `about`). Then grant it with
  `give_clue` on a dialogue node or choice, or place an Inspectable /
  ClueItem in the level.
- **Add something to examine**: add a `StaticBody3D` with
  `inspectable.gd` to `Village.tscn`, set `size`, `tree_id` and
  `presence` (always / day only / night only), and add the matching tree
  to `DialogueDatabase._OBJECTS`.
- **Add an NPC**: instance `NPC.tscn`, set `npc_id`, `display_name`, and
  optionally `use_night_position` / `night_position`, `presence` and
  `carries_lantern`. Then add a tree to `DialogueDatabase._TREES` (use a
  `"night"` node for after-dark dialogue).
- **Change who the doctor is**: move `is_doctor` to another NPC, give them
  a `DOCTOR_PROOF` entry plus `confess` and `confess2` nodes, and rewrite
  the clues so they point at them.
- **Tune pacing**: `GameManager.REAL_SECONDS_PER_GAME_HOUR` sets the run
  length, and `WRONG_ACCUSATION_PENALTY_HOURS` sets how much a bad
  accusation costs.
