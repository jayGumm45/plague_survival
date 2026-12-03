extends Node3D
## Animates a fire built by Prims.flame_glow()/flame()/campfire(): the flame
## cones sway and pulse in size, and any light flickers with them. Each
## instance gets its own random phase so fires don't flicker in sync.

var _flames: Array = []   # [{node: MeshInstance3D, scale: Vector3, rot_z: float, phase: float}]
var _lights: Array = []   # [{node: OmniLight3D, energy: float, phase: float}]
var _t_offset: float = 0.0


func _ready() -> void:
	_t_offset = randf() * TAU


func register_flame(mesh: MeshInstance3D) -> void:
	_flames.append({"node": mesh, "scale": mesh.scale, "rot_z": mesh.rotation_degrees.z, "phase": randf() * TAU})


func register_light(light: OmniLight3D) -> void:
	_lights.append({"node": light, "energy": light.light_energy, "phase": randf() * TAU})


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001 + _t_offset
	for f in _flames:
		var node: MeshInstance3D = f["node"]
		var phase: float = f["phase"]
		var flick := 1.0 + sin(t * 7.0 + phase) * 0.14 + sin(t * 17.0 + phase * 1.7) * 0.07
		var base: Vector3 = f["scale"]
		node.scale = Vector3(base.x, base.y * flick, base.z)
		node.rotation_degrees.z = f["rot_z"] + sin(t * 2.3 + phase) * 5.0
	for l in _lights:
		var lnode: OmniLight3D = l["node"]
		var phase2: float = l["phase"]
		var flick2 := 1.0 + sin(t * 11.0 + phase2) * 0.1 + sin(t * 29.0 + phase2 * 1.3) * 0.06
		lnode.light_energy = l["energy"] * flick2
