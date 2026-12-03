extends Node3D
## Animates a fire built by Prims.flame_glow()/flame()/campfire(): the
## flame's own look comes from the fire shader (see shaders/fire.gdshader),
## and this just flickers any attached light along with it. Each instance
## gets its own random phase so lights don't flicker in sync.

var _lights: Array = []   # [{node: OmniLight3D, energy: float, phase: float}]
var _t_offset: float = 0.0


func _ready() -> void:
	_t_offset = randf() * TAU


func register_light(light: OmniLight3D) -> void:
	_lights.append({"node": light, "energy": light.light_energy, "phase": randf() * TAU})


func _process(_delta: float) -> void:
	if _lights.is_empty():
		return
	var t := Time.get_ticks_msec() * 0.001 + _t_offset
	for l in _lights:
		var lnode: OmniLight3D = l["node"]
		var phase: float = l["phase"]
		var flick := 1.0 + sin(t * 11.0 + phase) * 0.1 + sin(t * 29.0 + phase * 1.3) * 0.06
		lnode.light_energy = l["energy"] * flick
