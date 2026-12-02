shader_type spatial;
// Procedural surfaces for walls, roofs, floors and ground: stone, planks,
// thatch, tiles, cobbles, dirt... No image files. Patterns are projected
// triplanar in the mesh's own space, so they keep a fixed size in metres
// whatever the shape of the box or roof they're on, and they have a bump
// from the pattern's height so mortar, gaps and tiles catch the light.
//
// pattern: 0 plaster/flat  1 ashlar  2 rubble  3 planks  4 thatch
//          5 tiles/slate/shingles  6 cobbles  7 dirt  8 grass  9 brick
//          10 flagstones  11 straw  12 sod

uniform int pattern = 0;
uniform float tile = 2.0;                 // metres per pattern repeat
uniform vec4 color_a : source_color = vec4(0.62, 0.6, 0.56, 1.0);
uniform vec4 color_b : source_color = vec4(0.42, 0.4, 0.37, 1.0);
uniform vec4 color_c : source_color = vec4(0.2, 0.18, 0.16, 1.0);   // mortar / gaps
uniform float variation = 0.6;
uniform float bump = 0.03;                // relief depth in metres
uniform float rough = 0.95;
uniform float seed = 0.0;
uniform float roundness = 0.0;            // tiles: scalloped bottoms
uniform float stagger_rand = 0.0;         // tiles: random row offsets (shingles)

varying vec3 lp;
varying vec3 ln;

float h11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}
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
void voronoi(vec2 p, out float f1, out float f2, out vec2 id) {
	vec2 ip = floor(p);
	vec2 fp = fract(p);
	f1 = 8.0;
	f2 = 8.0;
	id = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = h22(ip + g + seed);
			vec2 r = g + o - fp;
			float d = dot(r, r);
			if (d < f1) {
				f2 = f1;
				f1 = d;
				id = ip + g;
			} else if (d < f2) {
				f2 = d;
			}
		}
	}
	f1 = sqrt(f1);
	f2 = sqrt(f2);
}

void surf(vec2 uv, out vec3 col, out float h) {
	vec3 a = color_a.rgb;
	vec3 b = color_b.rgb;
	vec3 c = color_c.rgb;
	if (pattern == 0) {
		float n = fbm(uv * 5.0 + seed);
		float m = fbm(uv * 21.0);
		col = mix(a, b, clamp((n - 0.35) * variation * 3.0, 0.0, 1.0)) * (0.9 + 0.2 * m);
		h = n * 0.5 + m * 0.5;
	} else if (pattern == 1) {            // ashlar blocks
		float rows = 4.0;
		float ry = uv.y * rows;
		float rid = floor(ry);
		vec2 bb = vec2(uv.x * 2.2 + h11(rid + seed) * 7.0, ry);
		vec2 f = fract(bb);
		vec2 id = floor(bb);
		float e = min(min(f.x, 1.0 - f.x) / 2.2, min(f.y, 1.0 - f.y) / rows);
		float mortar = 1.0 - smoothstep(0.004, 0.012, e);
		float n = fbm(uv * 17.0 + id);
		vec3 bc = mix(a, b, h21(id + seed) * variation * 2.0) * (0.82 + 0.36 * n);
		col = mix(bc, c, mortar);
		h = smoothstep(0.0, 0.03, e) * (0.7 + 0.3 * n);
	} else if (pattern == 2) {            // rubble
		float f1, f2;
		vec2 id;
		voronoi(uv * 4.5, f1, f2, id);
		float e = f2 - f1;
		float mortar = 1.0 - smoothstep(0.03, 0.11, e);
		float n = fbm(uv * 23.0);
		vec3 sc = mix(a, b, h21(id) * variation * 2.0) * (0.78 + 0.44 * n);
		col = mix(sc, c, mortar);
		h = smoothstep(0.0, 0.3, e) * (0.6 + 0.4 * n);
	} else if (pattern == 3) {            // vertical planks
		float x = uv.x * 8.0;
		float pid = floor(x);
		float fx = fract(x);
		float gap = 1.0 - smoothstep(0.0, 0.04, min(fx, 1.0 - fx));
		float grain = fbm(vec2(x * 7.0 + pid * 13.0, uv.y * 2.5 + pid));
		float shade = h21(vec2(pid, seed));
		vec3 pc = mix(a, b, shade * variation * 2.0) * (0.78 + 0.44 * grain);
		float jy = uv.y * 1.3 + h21(vec2(pid, 3.0)) * 5.0;
		float joint = 1.0 - smoothstep(0.0, 0.015, abs(fract(jy) - 0.5) - 0.485);
		col = mix(pc, c, max(gap, joint * 0.6));
		h = (1.0 - gap) * (0.6 + 0.4 * grain) - joint * 0.2;
	} else if (pattern == 4) {            // thatch
		float s = vnoise(vec2(uv.x * 70.0, uv.y * 4.0));
		float s2 = vnoise(vec2(uv.x * 26.0 + 3.0, uv.y * 11.0));
		float band = fract(uv.y * 5.0);
		float sh = smoothstep(0.0, 0.3, band);
		col = mix(a, b, s * 0.55 + s2 * 0.45) * (0.5 + 0.5 * sh);
		h = s * 0.4 + s2 * 0.3 + sh * 0.5;
	} else if (pattern == 5) {            // tiles / slate / shingles
		float rows = 6.0;
		float ry = uv.y * rows;
		float rid = floor(ry);
		float off = mix(mod(rid, 2.0) * 0.5, h11(rid + seed), stagger_rand);
		float cols = 5.0;
		float rx = uv.x * cols + off;
		vec2 f = vec2(fract(rx), fract(ry));
		vec2 id = vec2(floor(rx), rid);
		float edge_y = roundness * 0.32 * pow(2.0 * abs(f.x - 0.5), 2.0);
		float dist = f.y - edge_y;
		float n = fbm(uv * 20.0 + id);
		vec3 tc = mix(a, b, h21(id + seed) * variation * 2.0) * (0.8 + 0.4 * n);
		tc *= 0.62 + 0.38 * smoothstep(0.0, 0.45, dist);
		float side = 1.0 - smoothstep(0.0, 0.05, min(f.x, 1.0 - f.x));
		col = mix(tc, c, side * 0.7);
		h = smoothstep(-0.02, 0.18, dist) * (0.55 + 0.45 * n) * (1.0 - side * 0.5);
	} else if (pattern == 6) {            // cobbles
		float f1, f2;
		vec2 id;
		voronoi(uv * 7.0, f1, f2, id);
		float e = f2 - f1;
		float mortar = 1.0 - smoothstep(0.03, 0.13, e);
		float dome = 1.0 - smoothstep(0.0, 0.55, f1);
		float n = fbm(uv * 30.0);
		vec3 sc = mix(a, b, h21(id) * variation * 2.0) * (0.7 + 0.4 * dome) * (0.85 + 0.3 * n);
		col = mix(sc, c, mortar);
		h = smoothstep(0.0, 0.3, e) * (0.4 + 0.6 * dome);
	} else if (pattern == 7) {            // dirt
		float n = fbm(uv * 7.0 + seed);
		float m = vnoise(uv * 55.0);
		float peb = step(0.93, h21(floor(uv * 38.0)));
		col = mix(a, b, n) * (0.85 + 0.3 * m);
		col = mix(col, color_c.rgb, peb * 0.5);
		h = n * 0.5 + m * 0.3 + peb * 0.3;
	} else if (pattern == 8) {            // grass
		float n = fbm(uv * 4.0 + seed);
		float blades = vnoise(uv * 80.0);
		float patch = fbm(uv * 1.3 + 40.0);
		col = mix(a, b, n * 0.7 + patch * 0.5) * (0.78 + 0.4 * blades);
		h = blades * 0.5;
	} else if (pattern == 9) {            // brick
		float rows = 12.0;
		float ry = uv.y * rows;
		float rid = floor(ry);
		vec2 bb = vec2(uv.x * 4.5 + mod(rid, 2.0) * 0.5, ry);
		vec2 f = fract(bb);
		vec2 id = floor(bb);
		float e = min(min(f.x, 1.0 - f.x) / 4.5, min(f.y, 1.0 - f.y) / rows);
		float mortar = 1.0 - smoothstep(0.003, 0.009, e);
		float n = fbm(uv * 25.0 + id);
		vec3 bc = mix(a, b, h21(id + seed) * variation * 2.0) * (0.85 + 0.3 * n);
		col = mix(bc, c, mortar);
		h = smoothstep(0.0, 0.02, e) * (0.7 + 0.3 * n);
	} else if (pattern == 10) {           // flagstones
		float f1, f2;
		vec2 id;
		voronoi(uv * 1.7, f1, f2, id);
		float e = f2 - f1;
		float mortar = 1.0 - smoothstep(0.02, 0.07, e);
		float n = fbm(uv * 12.0);
		vec3 sc = mix(a, b, h21(id) * variation * 2.0) * (0.82 + 0.36 * n);
		col = mix(sc, c, mortar);
		h = smoothstep(0.0, 0.2, e) * (0.7 + 0.3 * n);
	} else if (pattern == 11) {           // straw
		float s1 = vnoise(vec2(uv.x * 45.0, uv.y * 6.0));
		float s2 = vnoise(vec2(uv.x * 6.0 + 9.0, uv.y * 45.0));
		float s = max(s1, s2);
		col = mix(b, a, s) * (0.8 + 0.3 * fbm(uv * 9.0));
		h = s * 0.6;
	} else {                              // sod / turf
		float n = fbm(uv * 9.0 + seed);
		float m = vnoise(uv * 40.0);
		col = mix(a, b, n) * (0.8 + 0.4 * m);
		h = n * 0.7 + m * 0.3;
	}
}

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}

void fragment() {
	vec3 nrm = abs(normalize(ln));
	vec3 w = pow(nrm, vec3(5.0));
	w /= (w.x + w.y + w.z);
	vec3 col = vec3(0.0);
	float h = 0.0;
	vec3 c1;
	float h1;
	if (w.x > 0.04) {
		surf(lp.zy / tile, c1, h1);
		col += c1 * w.x;
		h += h1 * w.x;
	}
	if (w.y > 0.04) {
		surf(lp.xz / tile, c1, h1);
		col += c1 * w.y;
		h += h1 * w.y;
	}
	if (w.z > 0.04) {
		surf(lp.xy / tile, c1, h1);
		col += c1 * w.z;
		h += h1 * w.z;
	}
	// Fade detail to a flat average with distance so fine patterns don't shimmer.
	float px = length(fwidth(lp)) / tile;
	float aa = smoothstep(0.05, 0.22, px);
	vec3 avg = mix(color_a.rgb, color_b.rgb, 0.45) * 0.88;
	col = mix(col, avg, aa);
	h *= (1.0 - aa);

	ALBEDO = col;
	ROUGHNESS = rough;

	vec3 sx = dFdx(VERTEX);
	vec3 sy = dFdy(VERTEX);
	vec3 r1 = cross(sy, NORMAL);
	vec3 r2 = cross(NORMAL, sx);
	float det = dot(sx, r1);
	float hh = h * bump;
	vec3 grad = sign(det) * (dFdx(hh) * r1 + dFdy(hh) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad);
}
