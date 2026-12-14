extends RefCounted
## Material factory for the village. `Surf.p("stone_pale")` returns a cached
## material built on shaders/surface.gdshader; `Surf.color(c)` a plain
## cached colour (cloth, metal, glass...).

const SHADER := preload("res://shaders/surface.gdshader")

const ASHLAR := 1
const RUBBLE := 2
const PLANKS := 3
const THATCH := 4
const TILES := 5
const COBBLE := 6
const DIRT := 7
const GRASS := 8
const BRICK := 9
const FLAG := 10
const STRAW := 11
const SOD := 12

## name -> {pattern, tile (metres per repeat), a, b, c (gaps/mortar), extras}
const PRESETS: Dictionary = {
	# plaster & daub
	"plaster_cream": {"pattern": 0, "tile": 2.5, "a": Color(0.83, 0.77, 0.62), "b": Color(0.7, 0.62, 0.47), "variation": 0.8},
	"plaster_white": {"pattern": 0, "tile": 2.5, "a": Color(0.88, 0.85, 0.76), "b": Color(0.74, 0.7, 0.6), "variation": 0.8},
	"plaster_ochre": {"pattern": 0, "tile": 2.5, "a": Color(0.78, 0.6, 0.32), "b": Color(0.62, 0.45, 0.24), "variation": 0.8},
	"plaster_green": {"pattern": 0, "tile": 2.5, "a": Color(0.3, 0.4, 0.34), "b": Color(0.2, 0.28, 0.24), "variation": 0.9},
	"daub": {"pattern": 0, "tile": 2.0, "a": Color(0.6, 0.48, 0.32), "b": Color(0.42, 0.32, 0.2), "variation": 1.2},
	"plaster_grey": {"pattern": 0, "tile": 2.5, "a": Color(0.66, 0.63, 0.57), "b": Color(0.5, 0.47, 0.42), "variation": 1.0},
	# Almaliq (Level 3) raw mud-brick -- a strongly saturated burnt-sienna/
	# raw-earth ochre, deliberately far more saturated and red than
	# "plaster_ochre" (the pale washed-out tan the original village and
	# Messina both already touch) so Almaliq's walls read as a visibly
	# different material side by side, not a re-tinted copy.
	"mudbrick_almaliq": {"pattern": 0, "tile": 2.2, "a": Color(0.72, 0.34, 0.13), "b": Color(0.52, 0.22, 0.08), "variation": 1.1},
	"mudbrick_almaliq_dark": {"pattern": 2, "tile": 2.0, "a": Color(0.5, 0.24, 0.09), "b": Color(0.36, 0.16, 0.06), "c": Color(0.24, 0.11, 0.04), "bump": 0.05},
	# stone
	"ashlar_pale": {"pattern": 1, "tile": 2.0, "a": Color(0.72, 0.69, 0.62), "b": Color(0.58, 0.55, 0.5), "c": Color(0.35, 0.33, 0.3), "bump": 0.04},
	"ashlar_grey": {"pattern": 1, "tile": 2.0, "a": Color(0.6, 0.6, 0.6), "b": Color(0.45, 0.46, 0.48), "c": Color(0.3, 0.3, 0.3), "bump": 0.04},
	"rubble": {"pattern": 2, "tile": 2.2, "a": Color(0.6, 0.57, 0.5), "b": Color(0.42, 0.4, 0.36), "c": Color(0.3, 0.28, 0.25), "bump": 0.05},
	"rubble_warm": {"pattern": 2, "tile": 2.2, "a": Color(0.66, 0.56, 0.42), "b": Color(0.48, 0.4, 0.3), "c": Color(0.32, 0.27, 0.2), "bump": 0.05},
	"rubble_dark": {"pattern": 2, "tile": 2.2, "a": Color(0.42, 0.4, 0.38), "b": Color(0.28, 0.27, 0.26), "c": Color(0.18, 0.17, 0.16), "bump": 0.05},
	"brick_red": {"pattern": 9, "tile": 1.5, "a": Color(0.58, 0.28, 0.2), "b": Color(0.42, 0.2, 0.15), "c": Color(0.62, 0.58, 0.5), "bump": 0.015},
	"flagstone": {"pattern": 10, "tile": 3.0, "a": Color(0.5, 0.49, 0.46), "b": Color(0.36, 0.35, 0.33), "c": Color(0.2, 0.19, 0.18), "bump": 0.02},
	"flagstone_warm": {"pattern": 10, "tile": 3.0, "a": Color(0.56, 0.5, 0.42), "b": Color(0.4, 0.35, 0.29), "c": Color(0.22, 0.2, 0.16), "bump": 0.02},
	"cobble": {"pattern": 6, "tile": 2.0, "a": Color(0.5, 0.48, 0.44), "b": Color(0.36, 0.34, 0.31), "c": Color(0.16, 0.14, 0.12), "bump": 0.03},
	# wood
	"plank_weathered": {"pattern": 3, "tile": 2.0, "a": Color(0.62, 0.53, 0.42), "b": Color(0.44, 0.36, 0.28), "c": Color(0.2, 0.16, 0.12), "bump": 0.012},
	"plank_warm": {"pattern": 3, "tile": 2.0, "a": Color(0.6, 0.42, 0.25), "b": Color(0.45, 0.3, 0.17), "c": Color(0.16, 0.1, 0.06), "bump": 0.012},
	"plank_dark": {"pattern": 3, "tile": 2.0, "a": Color(0.28, 0.2, 0.14), "b": Color(0.18, 0.13, 0.09), "c": Color(0.06, 0.04, 0.03), "bump": 0.015},
	"plank_grey": {"pattern": 3, "tile": 2.0, "a": Color(0.6, 0.58, 0.54), "b": Color(0.42, 0.4, 0.37), "c": Color(0.18, 0.16, 0.14), "bump": 0.012},
	"oak": {"pattern": 0, "tile": 0.6, "a": Color(0.27, 0.19, 0.12), "b": Color(0.22, 0.15, 0.09), "variation": 0.5, "bump": 0.004},
	"oak_light": {"pattern": 0, "tile": 0.6, "a": Color(0.46, 0.33, 0.2), "b": Color(0.4, 0.28, 0.17), "variation": 0.5, "bump": 0.004},
	"floor_plank": {"pattern": 3, "tile": 1.6, "a": Color(0.42, 0.32, 0.22), "b": Color(0.28, 0.21, 0.15), "c": Color(0.08, 0.06, 0.04), "bump": 0.01},
	# roofs
	"thatch": {"pattern": 4, "tile": 2.0, "a": Color(0.72, 0.58, 0.3), "b": Color(0.46, 0.36, 0.18), "bump": 0.06, "rough": 1.0},
	"thatch_old": {"pattern": 4, "tile": 2.0, "a": Color(0.5, 0.44, 0.28), "b": Color(0.3, 0.26, 0.15), "bump": 0.06, "rough": 1.0},
	"tile_red": {"pattern": 5, "tile": 2.0, "a": Color(0.66, 0.31, 0.19), "b": Color(0.46, 0.2, 0.12), "c": Color(0.12, 0.07, 0.05), "roundness": 1.0, "bump": 0.04},
	"tile_orange": {"pattern": 5, "tile": 2.0, "a": Color(0.74, 0.45, 0.24), "b": Color(0.53, 0.3, 0.16), "c": Color(0.13, 0.08, 0.05), "roundness": 1.0, "bump": 0.04},
	"slate": {"pattern": 5, "tile": 2.0, "a": Color(0.36, 0.38, 0.42), "b": Color(0.24, 0.26, 0.3), "c": Color(0.08, 0.08, 0.1), "roundness": 0.0, "bump": 0.03},
	"slate_dark": {"pattern": 5, "tile": 2.0, "a": Color(0.25, 0.26, 0.29), "b": Color(0.16, 0.17, 0.2), "c": Color(0.05, 0.05, 0.06), "roundness": 0.0, "bump": 0.03},
	"stone_roof": {"pattern": 5, "tile": 2.0, "a": Color(0.5, 0.48, 0.42), "b": Color(0.36, 0.34, 0.3), "c": Color(0.1, 0.09, 0.08), "roundness": 0.3, "bump": 0.04},
	"shingle": {"pattern": 5, "tile": 2.0, "a": Color(0.45, 0.34, 0.22), "b": Color(0.28, 0.21, 0.14), "c": Color(0.08, 0.06, 0.04), "roundness": 0.0, "stagger_rand": 1.0, "bump": 0.03},
	"sod": {"pattern": 12, "tile": 1.5, "a": Color(0.3, 0.38, 0.17), "b": Color(0.22, 0.2, 0.1), "bump": 0.05},
	# ground & floors
	"dirt": {"pattern": 7, "tile": 3.0, "a": Color(0.44, 0.34, 0.21), "b": Color(0.32, 0.24, 0.14), "c": Color(0.6, 0.58, 0.52)},
	# Pale windblown sand/packed-earth, for Almaliq's streets and ground --
	# sandier and lighter than "dirt" so the whole city floor reads as a
	# steppe oasis, not generic mud.
	"sand_packed": {"pattern": 7, "tile": 3.4, "a": Color(0.64, 0.5, 0.32), "b": Color(0.48, 0.37, 0.23), "c": Color(0.74, 0.66, 0.5)},
	"earth_floor": {"pattern": 7, "tile": 2.0, "a": Color(0.36, 0.28, 0.18), "b": Color(0.26, 0.2, 0.12), "c": Color(0.5, 0.45, 0.38)},
	"straw": {"pattern": 11, "tile": 1.0, "a": Color(0.78, 0.66, 0.34), "b": Color(0.46, 0.36, 0.17)},
	"grass": {"pattern": 8, "tile": 3.0, "a": Color(0.2, 0.27, 0.12), "b": Color(0.3, 0.34, 0.16), "bump": 0.02},
}

static var _shader_cache: Dictionary = {}
static var _color_cache: Dictionary = {}


## A named preset, optionally tinted (multiplies colours a and b).
static func p(preset: String, tint: Color = Color.WHITE) -> ShaderMaterial:
	var key := "%s|%s" % [preset, tint]
	if _shader_cache.has(key):
		return _shader_cache[key]
	var d: Dictionary = PRESETS[preset]
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("pattern", d["pattern"])
	m.set_shader_parameter("tile", d.get("tile", 2.0))
	m.set_shader_parameter("color_a", d["a"] * tint)
	m.set_shader_parameter("color_b", d["b"] * tint)
	m.set_shader_parameter("color_c", d.get("c", Color(0.15, 0.13, 0.11)))
	m.set_shader_parameter("variation", d.get("variation", 0.6))
	m.set_shader_parameter("bump", d.get("bump", 0.03))
	m.set_shader_parameter("rough", d.get("rough", 0.95))
	m.set_shader_parameter("roundness", d.get("roundness", 0.0))
	m.set_shader_parameter("stagger_rand", d.get("stagger_rand", 0.0))
	m.set_shader_parameter("seed", float(key.hash() % 97))
	_shader_cache[key] = m
	return m


## A plain coloured material (cloth, iron, glass...).
static func color(c: Color, rough: float = 0.85, metal: float = 0.0, emit: float = 0.0) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s" % [c, rough, metal, emit]
	if _color_cache.has(key):
		return _color_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = Color(c.r, c.g, c.b)
		m.emission_energy_multiplier = emit
	_color_cache[key] = m
	return m


static func iron() -> StandardMaterial3D:
	return color(Color(0.16, 0.15, 0.15), 0.5, 0.6)
