extends ColorRect
## The fever on screen: a static (non-moving -- the old UV wobble/haze was
## nauseating and has been removed) deep blood-red bruise at the screen's
## LEFT/RIGHT edges that deepens as the days pass, plus a cough flash and
## a slow desaturation toward grey. No pixel displacement, so this can't
## induce motion sickness the way camera sway or a UV-offset haze would.

const CODE := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float fever = 0.0;
uniform float cough = 0.0;
uniform float night = 0.0;

void fragment() {
	vec3 col = texture(screen_tex, SCREEN_UV).rgb;

	// Weighted toward the horizontal edges ("the sides of the camera"),
	// not a generic radial vignette: x-distance counts for far more than
	// y-distance, so the red gathers at the left/right rather than the
	// corners or top/bottom.
	float dx = abs(SCREEN_UV.x - 0.5) * 2.0;
	float dy = abs(SCREEN_UV.y - 0.5) * 2.0;
	float side = smoothstep(0.35, 0.95, dx * 1.0 + dy * 0.25);

	float pulse = 0.88 + 0.12 * sin(TIME * (1.1 + 1.6 * fever));
	float night_bias = 1.0 + 0.25 * night * fever;
	float strength = clamp(side * fever * pulse * night_bias + cough * 0.4, 0.0, 0.92);

	// Deep, dried-blood red rather than a bright cartoon red -- stays
	// ominous instead of looking like a UI warning flash.
	vec3 sick_red = vec3(0.12, 0.015, 0.02);
	col = mix(col, sick_red, strength);

	float grey = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(col, vec3(grey), fever * 0.3);
	COLOR = vec4(col, 1.0);
}
"""

var _cough: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = CODE
	var mat := ShaderMaterial.new()
	mat.shader = shader
	material = mat
	AudioManager.coughed.connect(func(): _cough = 1.0)


func _process(delta: float) -> void:
	_cough = maxf(_cough - delta * 1.1, 0.0)
	var playing := get_viewport().get_camera_3d() != null and GameManager.state == GameManager.State.PLAYING
	visible = playing
	if playing:
		material.set_shader_parameter("fever", GameManager.get_fever())
		material.set_shader_parameter("cough", _cough)
		material.set_shader_parameter("night", 1.0 if GameManager.is_night() else 0.0)
