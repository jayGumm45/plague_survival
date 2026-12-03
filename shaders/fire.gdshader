shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A stylized flame: a scrolling noise texture warps the flame's edge and
// eats into its tapered top, so it breaks into animated licking tongues
// instead of a smooth, static cone. A heat gradient (white-hot core,
// through yellow and orange, to dark red) colors it by height.

uniform sampler2D noise_tex : hint_default_white, repeat_enable;
uniform sampler2D ramp_tex : hint_default_white;
uniform float speed : hint_range(0.0, 5.0) = 1.3;
uniform float distortion : hint_range(0.0, 1.0) = 0.4;
uniform float brightness : hint_range(0.0, 10.0) = 3.0;
uniform float time_offset = 0.0;

void fragment() {
	// QuadMesh UV has v=0 at the top and v=1 at the bottom, the opposite
	// of what the flame math below wants (base at v=0, tip at v=1), so
	// flip it here rather than untangling every use below.
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	float t = (TIME + time_offset) * speed;

	float n = texture(noise_tex, uv * vec2(1.2, 1.0) + vec2(0.0, -t)).r;
	float n2 = texture(noise_tex, uv * vec2(2.0, 1.6) + vec2(0.4, -t * 1.5)).r;

	// Narrows toward the top so the flame tapers to a point; the noise
	// then eats into that taper so the tip breaks into licking tongues
	// instead of staying a smooth cone.
	float taper = 1.0 - uv.y;
	float width_limit = mix(0.48, 0.03, pow(uv.y, 0.7));
	float dist_from_center = abs(uv.x - 0.5 + (n - 0.5) * distortion * uv.y);
	float body = 1.0 - smoothstep(width_limit * 0.6, width_limit, dist_from_center);
	float ragged_top = smoothstep(0.15, 0.85, taper + (n2 - 0.5) * 0.6);
	float alpha = body * ragged_top;

	vec3 col = texture(ramp_tex, vec2(clamp(uv.y + (n2 - 0.5) * 0.1, 0.0, 1.0), 0.5)).rgb;
	ALBEDO = col;
	EMISSION = col * brightness;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
