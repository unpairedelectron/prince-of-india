// Value noise, and the sweep of a slash and of a blade's trail.
// Adapted from EDGEFLUX in "godot-4-free-vfx", Copyright (c) 2026 gennai, MIT License
// (full text: documentation/licenses/godot-4-free-vfx_MIT.txt).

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

// What each element is made of. `along` runs back from the edge that leads, `across` from the
// cutting side inwards. Returns how much there is of it; .y is how much of its bright core.
// 0 flame  1 water  2 wind and sand  3 stone and glowing cracks  4 mist  5 lightning
vec2 en_matter(int kind, float along, float across, float t, float seed) {
	if (kind == 0) {
		float n = en_noise(vec2(along * 7.0 - t * 5.0 + seed, across * 3.0 + t));
		float m = en_noise(vec2(along * 17.0 - t * 9.0, across * 7.0 + seed));
		float b = smoothstep(0.25 + across * 0.5, 0.75, n * 0.65 + m * 0.35 + 0.3 * (1.0 - along));
		return vec2(b, smoothstep(0.55, 0.95, b) * (1.0 - across));
	} else if (kind == 1) {
		float w = across * 9.0 + sin(along * 11.0 - t * 7.0 + seed) * 0.8;
		float band = pow(0.5 + 0.5 * sin(w * 2.2), 3.0);
		float foam = smoothstep(0.62, 0.8, en_noise(vec2(along * 24.0 - t * 6.0, across * 12.0 + seed)));
		return vec2(0.45 + 0.55 * band, max(foam * 0.8, band * band * 0.7));
	} else if (kind == 2) {
		float s = en_noise(vec2(along * 4.0 - t * 8.0 + seed, across * 26.0));
		return vec2(smoothstep(0.42, 0.85, s), smoothstep(0.8, 0.95, s) * 0.5);
	} else if (kind == 3) {
		float n = en_noise(vec2(along * 13.0 + seed, across * 6.0));
		float crack = 1.0 - smoothstep(0.0, 0.10, abs(n - 0.5));
		return vec2(0.35 + 0.4 * step(0.45, n), crack);
	} else if (kind == 4) {
		float n = en_noise(vec2(along * 3.0 - t * 1.6 + seed, across * 3.0 + t * 0.7));
		return vec2(smoothstep(0.2, 0.8, n) * 0.75, smoothstep(0.75, 0.95, n) * 0.4);
	}
	float z = en_noise(vec2(along * 11.0 + floor(t * 22.0) * 3.7, seed)) - 0.5;
	float z2 = en_noise(vec2(along * 23.0 + floor(t * 22.0) * 5.1, seed + 9.0)) - 0.5;
	float d = abs(across - 0.35 - z * 0.7 - z2 * 0.3);
	return vec2(exp(-d * 7.0) * 0.8, exp(-d * 34.0) * 1.6);
}
