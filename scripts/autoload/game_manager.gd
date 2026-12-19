extends Node
## Autoload singleton: owns the in-game clock (a day/night cycle over three
## days) and the overall win/lose state of the current playthrough.
##
## Time is tracked as `game_hours` -- hours since midnight before Day 1.
## A "day" in this game runs dawn to dawn (06:00 -> 06:00), so the night
## after Day 3 still belongs to Day 3. The player dies at dawn of the
## fourth day if they haven't found the plague doctor.

signal time_changed(game_hours: float)
signal day_changed(day: int)
signal period_changed(is_night: bool)
signal game_won
signal game_lost
signal stamina_changed(value: float, max_value: float)

enum State { PLAYING, WON, LOST }

const TOTAL_DAYS: int = 3
const DAY_START_HOUR: float = 6.0
const NIGHT_START_HOUR: float = 20.0
## When the sun's disc crosses the horizon. Visual only -- the sky and the
## HUD dial use these. Sunrise sits just before START_HOURS so a new game
## opens on the sun coming up.
const SUNRISE_HOUR: float = 6.5
const SUNSET_HOUR: float = 19.5
## The player wakes on Day 1 at this hour.
const START_HOURS: float = 7.0
## Dawn of the fourth day -- the plague wins.
const END_HOURS: float = DAY_START_HOUR + 24.0 * TOTAL_DAYS
## Real-world seconds per in-game hour. 25s/hour -> 10 real minutes per
## full day, ~30 minutes for a whole run. The clock never stops for
## conversations, books or the journal -- reading costs you time. It only
## holds still during the rest fade (see `clock_paused`), where the rest
## itself skips the hours.
const REAL_SECONDS_PER_GAME_HOUR: float = 25.0
## In-game hours lost for accusing the wrong person / presenting bad proof.
const WRONG_ACCUSATION_PENALTY_HOURS: float = 4.0

## Stamina: every conversation, examination or pickup spends some, and
## when it runs dry the only way back is to rest. Resting always skips at
## least MIN_REST_HOURS of game time, and each hour restores
## STAMINA_PER_REST_HOUR (so the minimum rest is a full recovery).
const MAX_STAMINA: float = 100.0
const COST_TALK: float = 8.0
const COST_EXAMINE: float = 5.0
const COST_PICKUP: float = 5.0
const MIN_REST_HOURS: float = 4.0
const STAMINA_PER_REST_HOUR: float = 25.0

var state: State = State.PLAYING
var game_hours: float = START_HOURS
## Set true while a menu/dialogue/journal is open so gameplay input stops.
## This does NOT stop the clock.
var input_locked: bool = false
## True only while the rest fade is skipping time.
var clock_paused: bool = false
var stamina: float = MAX_STAMINA
var is_cured: bool = false
var cured_by: String = ""

var _last_day: int = 1
var _last_night: bool = false


func _process(delta: float) -> void:
	if state != State.PLAYING or clock_paused:
		return
	_set_time(game_hours + delta / REAL_SECONDS_PER_GAME_HOUR)


func _set_time(hours: float) -> void:
	game_hours = minf(hours, END_HOURS)
	time_changed.emit(game_hours)
	var day := get_current_day()
	if day != _last_day:
		_last_day = day
		if day <= TOTAL_DAYS:
			day_changed.emit(day)
	var night := is_night()
	if night != _last_night:
		_last_night = night
		period_changed.emit(night)
	if game_hours >= END_HOURS:
		lose_game()


## Skips time forward (resting, penalties). Can kill the player.
func advance_time(hours: float) -> void:
	if state != State.PLAYING:
		return
	_set_time(game_hours + hours)


func can_afford(cost: float) -> bool:
	return stamina >= cost - 0.001


## Spends stamina if there is enough. Returns false (and spends nothing)
## when the player is too tired.
func spend_stamina(cost: float) -> bool:
	if cost <= 0.0:
		return true
	if not can_afford(cost):
		return false
	stamina = maxf(stamina - cost, 0.0)
	stamina_changed.emit(stamina, MAX_STAMINA)
	return true


## Called after a rest of `hours` game hours.
func restore_stamina(hours: float) -> void:
	stamina = minf(stamina + hours * STAMINA_PER_REST_HOUR, MAX_STAMINA)
	stamina_changed.emit(stamina, MAX_STAMINA)


## Hours from now until the clock next reads `target_hour` (0-24).
func hours_until(target_hour: float) -> float:
	var d := fposmod(target_hour - get_hour_of_day(), 24.0)
	return 24.0 if d < 0.01 else d


## 0.0 - 24.0
func get_hour_of_day() -> float:
	return fposmod(game_hours, 24.0)


func is_night() -> bool:
	var h := get_hour_of_day()
	return h >= NIGHT_START_HOUR or h < DAY_START_HOUR


## Which night it is, 1-3: the night after Day N is night N (the small hours
## before dawn still belong to it). By day this is the night just gone, or
## the one coming, whichever the day number says. Drives the per-night
## variation in where villagers are and what they say.
func get_night_number() -> int:
	return clampi(get_current_day(), 1, TOTAL_DAYS)


## Where the sun (or moon) is on its arc: `progress` runs 0 -> 1 from
## rising to setting, and `is_sun` says which body is up.
func get_sky_arc() -> Dictionary:
	var h := get_hour_of_day()
	var day_len := SUNSET_HOUR - SUNRISE_HOUR
	var since_rise := fposmod(h - SUNRISE_HOUR, 24.0)
	if since_rise < day_len:
		return {"is_sun": true, "progress": since_rise / day_len}
	return {"is_sun": false, "progress": (since_rise - day_len) / (24.0 - day_len)}


## 1-indexed. Days run dawn to dawn, so 02:00 after Day 1 is still Day 1.
func get_current_day() -> int:
	return int(floor((game_hours - DAY_START_HOUR) / 24.0)) + 1


func get_hours_remaining() -> float:
	return maxf(END_HOURS - game_hours, 0.0)


## 0.0 (just woke) -> 1.0 (death). Drives the fever's look and sound.
func get_fever() -> float:
	var t := clampf((game_hours - START_HOURS) / (END_HOURS - START_HOURS), 0.0, 1.0)
	return pow(t, 1.3)


func get_clock_string() -> String:
	var h := get_hour_of_day()
	var hour := int(h)
	var minute := int((h - hour) * 60.0)
	return "%02d:%02d" % [hour, minute]


func get_period_name() -> String:
	var h := get_hour_of_day()
	if h >= 20.0 or h < 4.0:
		return "Night"
	if h < 6.0:
		return "Before Dawn"
	if h < 8.0:
		return "Dawn"
	if h < 12.0:
		return "Morning"
	if h < 17.0:
		return "Afternoon"
	return "Evening"


## Called when the player proves who the real plague doctor is.
func cure_player(doctor_name: String = "") -> void:
	if state != State.PLAYING:
		return
	is_cured = true
	cured_by = doctor_name
	state = State.WON
	game_won.emit()


## Called when the third night ends before the player is cured.
func lose_game() -> void:
	if state != State.PLAYING:
		return
	state = State.LOST
	game_lost.emit()


func set_input_locked(locked: bool) -> void:
	input_locked = locked


## Restores a fresh run. The level itself still needs to be reloaded by
## whoever calls this (see EndScreen.gd).
func reset() -> void:
	state = State.PLAYING
	game_hours = START_HOURS
	is_cured = false
	cured_by = ""
	input_locked = false
	clock_paused = false
	stamina = MAX_STAMINA
	stamina_changed.emit(stamina, MAX_STAMINA)
	_last_day = 1
	_last_night = false
