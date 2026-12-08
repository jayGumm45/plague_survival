extends ColorRect
## The fever on screen: a sickly pulsing edge that closes in as the days
## pass, with a slow heat-haze wobble by the last day.

const CODE := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float fever = 0.0;
uniform float cough = 0.0;
uniform float night = 0.0;

void fragment() {
	float haze = (smoothstep(0.45, 1.0, fever) + cough) * (1.0 + 0.2 * night * fever);
	vec2 d = SCREEN_UV - vec2(0.5);
	float edge = smoothstep(0.25, 0.75, length(d));
	vec2 wobble = vec2(sin(SCREEN_UV.y * 14.0 + TIME * 1.7), cos(SCREEN_UV.x * 11.0 + TIME * 1.3));
	vec2 uv = SCREEN_UV + wobble * 0.004 * haze * edge;
	vec3 col = texture(screen_tex, uv).rgb;
	col = mix(col, texture(screen_tex, uv + d * 0.018 * haze).rgb, 0.5 * edge);
	float pulse = 0.85 + 0.15 * sin(TIME * (2.0 + 3.0 * fever));
	float strength = clamp(edge * (fever * 0.85 + cough * 0.5) * pulse, 0.0, 0.9);
	col = mix(col, vec3(0.16, 0.03, 0.03), strength);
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
