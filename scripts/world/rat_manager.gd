extends Node3D
## Keeps the village's rats: a handful by day, more after dark, plus a few
## that nose around inside the grain and food buildings. They follow the
## trails (see rat.gd) and scatter when the player comes near.

const Rat := preload("res://scripts/world/rat.gd")

var _night_rats: Array = []


## `trail_points`: Array of Vector3 along the trails; `indoor`: [{pos, radius}]
## spots inside buildings where a rat or two lives.
func setup(trail_points: Array, indoor: Array, seed_value: int = 99) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var spots: Array = trail_points.duplicate()
	var count_day := 8
	var count_night := 8
	for i in range(count_day + count_night):
		if spots.is_empty():
			break
		var home: Vector3 = spots[rng.randi() % spots.size()]
		var rat := _make(home, 22.0, spots)
		if i >= count_day:
			_night_rats.append(rat)
	for ind in indoor:
		var pos: Vector3 = ind["pos"]
		_make(pos, float(ind.get("radius", 2.0)), [pos + Vector3(1.0, 0, 0.5), pos + Vector3(-1.0, 0, -0.5), pos + Vector3(0.5, 0, -1.2), pos + Vector3(-0.8, 0, 1.0)])
	GameManager.period_changed.connect(_on_period_changed)
	_on_period_changed(GameManager.is_night())


func _make(home: Vector3, radius: float, spots: Array) -> Node3D:
	var rat = Rat.new()
	rat.home = home
	rat.roam_radius = radius
	rat.spots = spots
	add_child(rat)
	rat.position = Vector3(home.x, 0.15, home.z)
	return rat


## The extra rats only come out after dark.
func _on_period_changed(is_night: bool) -> void:
	for r in _night_rats:
		r.visible = is_night
		r.process_mode = Node.PROCESS_MODE_INHERIT if is_night else Node.PROCESS_MODE_DISABLED
