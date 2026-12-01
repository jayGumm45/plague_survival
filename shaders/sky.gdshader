shader_type sky;
// Procedural sky for the day/night cycle. Every parameter is driven from
// scripts/world/day_night.gd: a zenith-to-horizon gradient, a warm glow on
// the horizon around the sun at sunrise and sunset, the sun's disc, a
// mottled moon, and twinkling stars that fade in after dusk.

uniform vec3 sun_dir = vec3(0.0, 0.5, 0.86);
uniform vec3 moon_dir = vec3(0.0, -1.0, 0.0);

uniform vec3 zenith_color : source_color = vec3(0.3, 0.45, 0.68);
uniform vec3 horizon_color : source_color = vec3(0.68, 0.72, 0.75);
uniform vec3 ground_color : source_color = vec3(0.2, 0.2, 0.2);
uniform vec3 glow_color : source_color = vec3(1.0, 0.5, 0.2);
uniform float glow_strength = 0.0;

uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.85);
uniform float sun_size = 0.03;       // angular radius, radians
uniform float sun_strength = 1.0;

uniform float moon_size = 0.035;
uniform float moon_strength = 0.0;
uniform float star_strength = 0.0;
uniform float star_time = 0.0;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

vec3 stars(vec3 dir) {
	vec3 p = dir * 160.0;
	vec3 cell = floor(p);
	float h = hash13(cell);
	if (h < 0.991) {
		return vec3(0.0);
	}
	vec3 jitter = vec3(hash13(cell + 7.1), hash13(cell + 3.7), hash13(cell + 11.3));
	vec3 centre = cell + 0.25 + jitter * 0.5;
	float size = mix(0.12, 0.3, hash13(cell + 19.9));
	float d = length(p - centre);
	float core = smoothstep(size, 0.0, d);
	float twinkle = 0.7 + 0.3 * sin(star_time * (1.5 + h * 40.0) + h * 300.0);
	// A few warm and a few cool stars among the white ones.
	float tint = hash13(cell + 2.3);
	vec3 col = vec3(1.0);
	if (tint < 0.15) {
		col = vec3(1.0, 0.8, 0.6);
	} else if (tint > 0.85) {
		col = vec3(0.7, 0.8, 1.0);
	}
	return col * core * twinkle * 2.0;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float y = dir.y;

	// Base gradient, bending quickly from horizon colour to zenith.
	vec3 col = mix(horizon_color, zenith_color, pow(clamp(y, 0.0, 1.0), 0.45));

	// Sunrise / sunset band: strongest on the horizon facing the sun.
	vec2 flat_dir = dir.xz;
	vec2 flat_sun = sun_dir.xz;
	float facing = 0.0;
	if (length(flat_dir) > 0.001 && length(flat_sun) > 0.001) {
		facing = dot(normalize(flat_dir), normalize(flat_sun)) * 0.5 + 0.5;
	}
	float band = 1.0 - smoothstep(0.0, 0.5, abs(y));
	float glow = glow_strength * band * (0.25 + 0.75 * pow(facing, 3.0));
	col = mix(col, glow_color, clamp(glow, 0.0, 1.0));

	float cos_sun = dot(dir, sun_dir);
	// Soft halo around the sun, wide and warm near the horizon.
	float halo = pow(max(cos_sun, 0.0), 40.0) * 0.3 + pow(max(cos_sun, 0.0), 600.0) * 1.0;
	col += mix(sun_color, glow_color, clamp(glow_strength, 0.0, 1.0)) * halo * sun_strength;

	// Below the horizon: fade into the ground/fog colour.
	col = mix(col, ground_color, smoothstep(0.0, -0.08, y));

	if (y > 0.0) {
		float night = clamp(star_strength, 0.0, 1.0);
		if (night > 0.0) {
			col += stars(dir) * night * smoothstep(0.0, 0.2, y);
			// The faintest hint of a band of distant stars.
			float milky = value_noise(dir.xz * 6.0 + dir.y * 3.0) * value_noise(dir.zy * 11.0);
			float band_mask = 1.0 - smoothstep(0.0, 0.35, abs(dot(dir, normalize(vec3(0.6, 0.3, -0.75)))));
			col += vec3(0.25, 0.27, 0.38) * milky * band_mask * night * 0.18 * smoothstep(0.0, 0.3, y);
		}

		// Sun disc.
		float sun_disc = smoothstep(cos(sun_size * 1.15), cos(sun_size), cos_sun);
		col = mix(col, sun_color * 3.0, sun_disc * sun_strength);

		// Moon disc, with a slightly mottled face and a soft halo.
		if (moon_strength > 0.0) {
			float cos_moon = dot(dir, moon_dir);
			vec3 right = normalize(cross(moon_dir, vec3(0.0, 1.0, 0.0)));
			vec3 up = cross(right, moon_dir);
			vec2 uv = vec2(dot(dir, right), dot(dir, up)) / moon_size;
			float disc = smoothstep(1.0, 0.92, length(uv)) * step(0.0, cos_moon);
			float mottling = value_noise(uv * 2.5 + 3.0) * 0.6 + value_noise(uv * 6.0) * 0.4;
			vec3 moon_face = vec3(0.92, 0.93, 1.0) * mix(0.68, 1.0, mottling);
			float moon_halo = pow(max(cos_moon, 0.0), 400.0) * 0.35 + pow(max(cos_moon, 0.0), 40.0) * 0.08;
			col += vec3(0.6, 0.68, 0.9) * moon_halo * moon_strength;
			col = mix(col, moon_face * 1.4, disc * moon_strength);
		}
	}

	COLOR = col;
}
