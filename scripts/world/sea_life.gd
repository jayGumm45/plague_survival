extends RefCounted
## Procedural sea creatures for the harbor's deep water at "The Port of
## Messina, 1347": a small wandering school of fish and a drifting
## jellyfish, built from the same low-level primitives as the rest of the
## village (see `prims.gd`) instead of any texture/image assets.

const Surf := preload("res://scripts/world/surf.gd")
const Prims := preload("res://scripts/world/prims.gd")


## Spawns a school of fish and a jellyfish (or two) inside the swimmable
## volume centred on `center` with half-extents `extents`, so they're
## reliably inside the harbor's deep water near the quay and galleys.
static func populate(parent: Node3D, center: Vector3, extents: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1347

	var count := 9
	for i in range(count):
		var fish := Fish.new()
		var local_center := center + Vector3(
			rng.randf_range(-extents.x, extents.x),
			rng.randf_range(-extents.y, extents.y),
			rng.randf_range(-extents.z, extents.z))
		fish.setup(local_center,
				Vector3(rng.randf_range(1.5, 3.2), rng.randf_range(0.3, 0.7), rng.randf_range(1.5, 3.2)),
				rng.randf_range(0.5, 0.9), rng.randf_range(0.0, TAU),
				rng.randf_range(0.32, 0.5),
				Color(rng.randf_range(0.3, 0.55), rng.randf_range(0.45, 0.7), rng.randf_range(0.55, 0.75)))
		parent.add_child(fish)

	for j in range(2):
		var jelly := Jellyfish.new()
		var pos := center + Vector3(
			rng.randf_range(-extents.x * 0.7, extents.x * 0.7),
			extents.y * rng.randf_range(0.2, 0.9),
			rng.randf_range(-extents.z * 0.7, extents.z * 0.7))
		jelly.setup(pos, rng.randf_range(0.0, TAU))
		parent.add_child(jelly)


## A single reef fish: a tapered body with a small tail fin that wags,
## wandering a slow figure-of-eight loop around a home point. No
## pathfinding -- just a sine/cosine patrol plus a wiggling tail -- but it
## reads as a live, swimming animal from any angle.
class Fish:
	extends Node3D

	var _center: Vector3
	var _radius: Vector3
	var _speed: float
	var _phase: float
	var _tail: MeshInstance3D

	func setup(center: Vector3, radius: Vector3, speed: float, phase: float,
			body_len: float, color: Color) -> void:
		_center = center
		_radius = radius
		_speed = speed
		_phase = phase
		var mat := Surf.color(color, 0.35)
		Prims.sph(self, body_len * 0.5, mat, Vector3.ZERO, Vector3(1.0, 0.55, 0.42))
		Prims.sph(self, body_len * 0.14, Surf.color(Color(0.05, 0.05, 0.05)), Vector3(body_len * 0.42, body_len * 0.08, 0.0))
		_tail = Prims.prism(self, Vector3(body_len * 0.5, body_len * 0.5, 0.015), mat,
				Vector3(-body_len * 0.52, 0.0, 0.0), Vector3(0, 0, 90))

	func _process(delta: float) -> void:
		_phase += delta * _speed
		var t := _phase
		position = _center + Vector3(sin(t) * _radius.x, sin(t * 0.6) * _radius.y, cos(t * 0.7) * _radius.z)
		var vel := Vector3(cos(t) * _radius.x, cos(t * 0.6) * 0.6 * _radius.y, -sin(t * 0.7) * 0.7 * _radius.z)
		if vel.length() > 0.05:
			look_at(global_position + vel.normalized(), Vector3.UP)
		if _tail:
			_tail.rotation.y = sin(Time.get_ticks_msec() * 0.001 * 9.0 + _phase) * 0.7


## A slow-drifting jellyfish: a translucent dome "bell" that pulses gently
## with a handful of thin, trailing cylinder tentacles, bobbing and drifting
## in a slow loop rather than sitting still.
class Jellyfish:
	extends Node3D

	var _home: Vector3
	var _phase: float
	var _bell: MeshInstance3D

	func setup(home: Vector3, phase: float) -> void:
		_home = home
		_phase = phase
		var bell_mat := Surf.color(Color(0.75, 0.55, 0.75, 0.45), 0.2)
		_bell = Prims.sph(self, 0.4, bell_mat, Vector3.ZERO, Vector3(1.0, 0.6, 1.0))
		var tentacle_mat := Surf.color(Color(0.8, 0.6, 0.8, 0.5), 0.4)
		var n := 6
		for i in range(n):
			var ang := TAU * float(i) / float(n)
			var r := 0.26
			Prims.cyl(self, 0.015, 0.025, 0.7, tentacle_mat,
					Vector3(cos(ang) * r, -0.45, sin(ang) * r), Vector3.ZERO, 5)

	func _process(delta: float) -> void:
		_phase += delta * 0.5
		position = _home + Vector3(sin(_phase * 0.3) * 0.8, sin(_phase * 1.4) * 0.3, cos(_phase * 0.25) * 0.8)
		if _bell:
			var pulse := 1.0 + sin(_phase * 1.4) * 0.08
			_bell.scale = Vector3(pulse, 1.0, pulse)
