shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Earth split by a blow: jagged lines running out from the middle, hot at
// first, then only dark. Drawn on a flat sheet just above the ground.
uniform float age = 0.0;      // 0 fresh .. 1 gone
uniform float seed = 0.0;
uniform vec3 hot : source_color = vec3(1.0, 0.55, 0.2);

float h(float n) { return fract(sin(n * 91.7 + seed * 17.3) * 43758.5); }

float zig(float r, float k) {
	float a = r * 7.0 + h(k) * 9.0;
	float i = floor(a);
	return mix(h(i + k * 13.0), h(i + 1.0 + k * 13.0), fract(a)) - 0.5;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.2832 + 0.5;
	float open = min(1.0, age * 14.0 + 0.25);
	float line = 0.0;
	for (int k = 0; k < 9; k++) {
		float fk = float(k);
		float at = (fk + 0.7 * h(fk + 3.0)) / 9.0 + zig(r, fk) * 0.055;
		float d = abs(a - at);
		d = min(d, 1.0 - d) * 6.2832 * r;
		float far = (0.55 + 0.45 * h(fk + 40.0)) * open;
		float w = 0.030 * (1.0 - r / far) + 0.002;
		line = max(line, (1.0 - smoothstep(w * 0.5, w, d)) * step(r, far));
	}
	float bowl = (1.0 - smoothstep(0.05, 0.34, r)) * 0.55;
	float fade = 1.0 - smoothstep(0.55, 1.0, age);
	float heat = 1.0 - smoothstep(0.0, 0.22, age);
	ALBEDO = mix(vec3(0.07, 0.045, 0.03), hot * 1.3, heat * line);
	ALPHA = max(line * 0.9, bowl * (1.0 - 0.6 * heat)) * fade;
}
