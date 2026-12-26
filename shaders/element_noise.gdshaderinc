// The paint of all strokes: flat bands of colour with a dark line round them, as in the
// miniatures of Mewar, cut out of flowing noise.
// The value noise is adapted from EDGEFLUX in "godot-4-free-vfx", Copyright (c) 2026 gennai,
// MIT License (full text: documentation/licenses/godot-4-free-vfx_MIT.txt).

float en_hash(vec2 p) {
	p = mod(p, 512.0);
	return fract(sin(mod(p.x + p.y * 57.0, 6283.0) * 12.9898 + 4.1414) * 43758.5453);
}

float en_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(en_hash(i), en_hash(i + vec2(1.0, 0.0)), f.x), mix(en_hash(i + vec2(0.0, 1.0)), en_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Pointed tongues in a row: 1 at a point, 0 between two. They lean back from the edge that leads.
float en_tongue(float x, float lean) {
	float f = fract(x);
	float s = f < lean ? f / lean : (1.0 - f) / (1.0 - lean);
	return s * s * (3.0 - 2.0 * s);
}

// How far the border of the stroke licks out along it, 0..1. `y` bends the tongues.
float en_lick(int kind, float a, float y, float t, float seed) {
	if (kind == 6) return 0.0;
	if (kind == 1) return 0.75 * en_tongue(a * 3.6 - t * 1.2 + seed - y * 0.9, 0.82) + 0.25 * en_tongue(a * 9.0 - t * 2.0, 0.7);
	if (kind == 3) return 0.85 * en_hash(floor(vec2(a * 8.0 + seed, 1.0)));
	if (kind == 5) return 0.9 * en_noise(vec2(a * 26.0 + floor(t * 16.0) * 3.0, seed));
	if (kind == 2) return 0.9 * en_noise(vec2(a * 15.0 - t * 3.0 + seed, 2.0));
	if (kind == 4) return 0.9 * en_noise(vec2(a * 4.0 - t * 0.8 + seed, 2.0));
	float big = en_tongue(a * 4.2 - t * 1.5 + seed + y * 0.8 + 0.5 * en_noise(vec2(a * 5.0, seed)), 0.28);
	float small = en_tongue(a * 9.5 - t * 2.4 + seed * 1.7 + y * 0.9, 0.3);
	return clamp(max(big, small * 0.62), 0.0, 1.0);
}

// The hairs of the brush: the stroke parts into strands towards its end, each running out to a point.
float en_hair(float y, float count, float wave) {
	float f = abs(fract(y * count + wave) * 2.0 - 1.0);
	return f;                              // 0 in the middle of a strand, 1 between two
}

// How much of the stroke is left at a point. `h`: 1 in the heart of it, 0 at its border.
// `a` runs back from the edge that leads, `y` from the cutting side inwards.
// 0 flame  1 water  2 wind and sand  3 stone  4 mist  5 lightning  6 bare steel
float en_shape(int kind, float h, float a, float y, float t, float seed) {
	if (kind == 6) {
		return h - 0.45 * a * en_hair(y, 7.0, seed) - 0.12 * en_noise(vec2(a * 3.0, y * 30.0));
	}
	if (kind == 0) {
		float hair = en_hair(y, 3.6, sin(a * 7.0 - t * 4.0 + seed) * 0.22 + en_noise(vec2(a * 3.0, seed)) * 0.5);
		float n = en_noise(vec2(a * 5.0 - t * 3.0 + seed, y * 9.0));
		return h * 1.12 - a * (0.15 + 0.62 * hair) - 0.22 * n * (0.35 + a);
	}
	if (kind == 1) {
		float hair = en_hair(y, 4.6, sin(a * 6.0 - t * 3.5 + seed) * 0.35);
		return h * 1.08 - 0.10 - (0.22 + 0.5 * a) * pow(hair, 1.6) - 0.10 * en_noise(vec2(a * 9.0 - t * 3.0, y * 6.0 + seed));
	}
	if (kind == 2) {
		// streaks of driven sand with the air showing between them
		float n = en_noise(vec2(a * 2.6 - t * 3.0 + seed, y * 17.0 + sin(a * 9.0 - t * 4.0) * 0.8));
		float m = en_noise(vec2(a * 11.0 - t * 6.0, y * 34.0 + seed));
		return h * 1.05 - 0.10 - 0.85 * n * n - 0.32 * m * (0.5 + a) - 0.25 * a;
	}
	if (kind == 3) {
		vec2 g = vec2(a * 7.0 + seed, y * 4.5);
		g += 0.5 * vec2(en_noise(g * 1.3), en_noise(g * 1.3 + 7.0));
		vec2 c = abs(fract(g) - 0.5);
		float gap = smoothstep(0.34, 0.5, max(c.x, c.y));
		return h * 1.15 - 0.6 * en_hash(floor(g)) * (0.25 + 0.75 * a) - 0.5 * gap * (0.3 + a);
	}
	if (kind == 4) {
		float hair = en_hair(y, 2.6, sin(a * 8.0 - t * 1.4 + seed) * 0.45);
		float c = en_noise(vec2(a * 4.0 - t * 0.8 + seed, y * 5.0));
		return h * 1.05 - 0.05 - (0.30 + 0.45 * a) * hair - 0.55 * c * (0.45 + 0.65 * a);
	}
	float z = en_noise(vec2(a * 9.0 + floor(t * 16.0) * 3.7, seed)) - 0.5;
	float z2 = en_noise(vec2(a * 24.0 + floor(t * 16.0) * 5.1, seed + 9.0)) - 0.5;
	float d = abs(y - 0.30 - z * 0.7 - z2 * 0.3);
	float d2 = abs(y - 0.45 + z * 0.9 - z2 * 0.35);
	return min(h * 1.8, max(0.95 - d * (4.0 + 6.0 * a), 0.55 - d2 * (7.0 + 9.0 * a)) - 0.35 * a);
}

vec4 en_paint(int kind, float h, float a, float y, float t, float seed, vec3 core, vec3 glow, vec3 tail) {
	float v = en_shape(kind, h, a, y, t, seed);
	float e = clamp(fwidth(v), 0.004, 0.12);
	float w = kind == 6 ? 0.0 : 0.075;
	vec3 c = mix(tail * 0.22, tail, smoothstep(w - e, w + e, v));
	c = mix(c, glow, smoothstep(0.20 - e, 0.20 + e, v));
	c = mix(c, mix(glow, core, 0.6), smoothstep(0.42 - e, 0.42 + e, v));
	c = mix(c, core, smoothstep(0.62 - e, 0.62 + e, v));
	c = mix(c, vec3(1.0), (kind == 2 || kind == 3 ? 0.25 : 0.85) * smoothstep(0.84 - e, 0.84 + e, v));
	return vec4(c, smoothstep(0.0, e * 1.5, v) * (kind == 4 ? 0.62 + 0.38 * clamp(v * 2.0, 0.0, 1.0) : 1.0));
}
