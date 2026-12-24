shader_type spatial;
// The awning over the lower court: a dyed cloth that sags between its posts, and,
// once the rope is cut, comes down over whoever stands under it.
render_mode diffuse_lambert, specular_disabled, cull_disabled;

uniform vec3 color_a : source_color = vec3(0.40, 0.055, 0.035);
uniform vec3 color_b : source_color = vec3(0.72, 0.60, 0.42);
uniform float drop : hint_range(0.0, 1.0) = 0.0;
uniform float hang = 2.7;
uniform vec4 men[4];             // x, z, how high he holds it up, unused
varying vec2 at;

float shape(vec2 p) {
	vec2 u = p / vec2(4.0, 2.45);
	float up = hang - 0.34 * (1.0 - u.x * u.x) * (1.0 - u.y * u.y * 0.6) + 0.05 * sin(TIME * 1.3 + p.x * 0.8) * (1.0 - u.x * u.x);
	float down = 0.05 + 0.05 * sin(p.x * 5.1 + p.y * 2.0) + 0.05 * sin(p.y * 7.3 - p.x * 1.7);
	for (int i = 0; i < 4; i++) {
		float id = float(i) * 2.1;                               // they are fighting to get out
		vec2 d = p - men[i].xy - 0.10 * vec2(sin(TIME * 5.3 + id), cos(TIME * 4.1 + id)) * step(0.6, men[i].z);
		down = max(down, men[i].z * (0.95 + 0.07 * sin(TIME * 7.7 + id)) * exp(-pow(length(d * vec2(1.0, 0.8)) / 0.60, 2.2)) + 0.05 * sin(atan(d.y, d.x) * 7.0) * men[i].z * exp(-dot(d, d)));
	}
	return mix(up, down, drop);
}

void vertex() {
	vec2 p = VERTEX.xz;
	at = p;
	float h = shape(p);
	vec3 dx = vec3(0.12, shape(p + vec2(0.12, 0.0)) - h, 0.0);
	vec3 dz = vec3(0.0, shape(p + vec2(0.0, 0.12)) - h, 0.12);
	VERTEX.y = h;
	NORMAL = normalize(cross(dz, dx));
}

void fragment() {
	float band = smoothstep(0.44, 0.50, abs(fract(at.x * 0.62) - 0.5) * 2.0);
	vec3 c = mix(color_b, color_a, band);
	c *= 0.93 + 0.07 * sin(at.x * 23.0 + 2.0 * sin(at.y * 3.0));
	ALBEDO = c * (FRONT_FACING ? 1.0 : 0.62);
	ROUGHNESS = 1.0;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
