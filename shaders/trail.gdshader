shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// Worn dirt trails and the cobbled market square, drawn as flat meshes just
// above the ground with soft, irregular edges.
//
// mode 0: trail ribbon -- UV.x runs across (0..1), UV.y along (in metres)
// mode 1: round dirt patch (doorsteps, junctions) -- UV centred on (0.5, 0.5)
// mode 2: cobbled disc (market square) -- UV centred on (0.5, 0.5)

uniform int mode = 0;
uniform vec4 dirt_a : source_color = vec4(0.45, 0.35, 0.22, 1.0);
uniform vec4 dirt_b : source_color = vec4(0.33, 0.25, 0.15, 1.0);
uniform vec4 stone_a : source_color = vec4(0.52, 0.5, 0.46, 1.0);
uniform vec4 stone_b : source_color = vec4(0.38, 0.36, 0.33, 1.0);
uniform vec4 gap_col : source_color = vec4(0.17, 0.15, 0.12, 1.0);
uniform float disc_radius = 10.0;

varying vec3 wp;

float h21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
vec2 h22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x),
			mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		s += a * vnoise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return s;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = wp.xz;
	float edge_noise = fbm(q * 0.9) * 0.5 + fbm(q * 4.0) * 0.25;
	float cover;
	if (mode == 0) {
		float u = UV.x;
		float d = min(u, 1.0 - u) * 2.0;           // 0 at the edge, 1 at the centre
		cover = smoothstep(0.05 + edge_noise * 0.55, 0.45 + edge_noise * 0.55, d);
	} else {
		float d = length(UV - vec2(0.5)) * 2.0;     // 0 centre, 1 edge
		cover = 1.0 - smoothstep(0.7 - edge_noise * 0.45, 1.0 - edge_noise * 0.25, d);
	}
	vec3 col;
	if (mode == 2) {
		// cobbles: voronoi on world position, with dirt creeping in at the edge
		vec2 p = q * 3.4;
		vec2 ip = floor(p);
		vec2 fp = fract(p);
		float f1 = 8.0;
		float f2 = 8.0;
		vec2 id = vec2(0.0);
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 g = vec2(float(i), float(j));
				vec2 o = h22(ip + g);
				vec2 r = g + o - fp;
				float dd = dot(r, r);
				if (dd < f1) { f2 = f1; f1 = dd; id = ip + g; }
				else if (dd < f2) { f2 = dd; }
			}
		}
		f1 = sqrt(f1);
		f2 = sqrt(f2);
		float mortar = 1.0 - smoothstep(0.04, 0.14, f2 - f1);
		float dome = 1.0 - smoothstep(0.0, 0.55, f1);
		vec3 sc = mix(stone_a.rgb, stone_b.rgb, h21(id) * 1.4) * (0.72 + 0.4 * dome);
		col = mix(sc, gap_col.rgb, mortar);
		float dirty = smoothstep(0.55, 1.0, length(UV - vec2(0.5)) * 2.0 + edge_noise * 0.3);
		col = mix(col, mix(dirt_a.rgb, dirt_b.rgb, fbm(q * 6.0)), dirty * 0.7);
		ROUGHNESS = 0.9;
	} else {
		float n = fbm(q * 6.0);
		float m = vnoise(q * 50.0);
		col = mix(dirt_a.rgb, dirt_b.rgb, n) * (0.85 + 0.3 * m);
		if (mode == 0) {
			// two shallow wheel ruts and the odd pebble
			float rut = abs(fract(UV.x * 1.0) - 0.5);
			float ruts = smoothstep(0.1, 0.16, abs(rut - 0.18));
			col *= 0.84 + 0.16 * ruts;
		}
		vec2 pc = fract(q * 34.0) - vec2(0.5);
		float peb = step(0.94, h21(floor(q * 34.0))) * (1.0 - smoothstep(0.12, 0.3, length(pc)));
		col = mix(col, stone_a.rgb * 0.8, peb * 0.6);
		ROUGHNESS = 1.0;
	}
	ALBEDO = col;
	ALPHA = cover;
}
