shader_type spatial;
// The flooded river, seen from beside it. It runs along +X; COLOR.r says how
// white the water is there (rapids), UV.y goes from the far bank to the near.
render_mode unshaded, shadows_disabled;

uniform sampler2D ripple : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.15, 0.20, 0.15);
uniform vec3 sky : source_color = vec3(0.62, 0.68, 0.62);
uniform vec3 foam : source_color = vec3(0.92, 0.94, 0.90);
uniform vec2 raft = vec2(-900.0, 0.0);          // where it is, and how fast it goes against the water
uniform float raft_z = 0.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float run = TIME * (2.2 + COLOR.r * 2.4);
	float a = texture(ripple, vec2((at.x - TIME * 2.2) * 0.055, at.z * 0.24)).r;
	float b = texture(ripple, vec2((at.x - TIME * 3.1) * 0.13 + 0.37, at.z * 0.46)).r;
	float w = (a + b) * 0.5;
	float glow = smoothstep(0.40, 0.68, w);
	vec3 c = mix(deep, sky, 0.10 + glow * 0.30 + 0.22 * (1.0 - UV.y));
	float side = min(UV.y, 1.0 - UV.y);
	float bank = smoothstep(0.16, 0.03, side + (a - 0.5) * 0.12) * smoothstep(0.42, 0.62, b);
	float white = COLOR.r * smoothstep(0.52, 0.66, b * 0.6 + a * 0.4);
	// the water the raft pushes aside: along its hull, and trailing behind it
	float dx = at.x - raft.x;
	float hull = smoothstep(4.6, 3.5, abs(dx)) * smoothstep(0.75, 0.0, abs(abs(at.z - raft_z + 0.1) - 1.55));
	float tail = smoothstep(-13.0, -3.6, dx) * step(dx, -3.6) * smoothstep(0.8, 0.0, abs(abs(at.z - raft_z + 0.1) - 1.5 + dx * 0.10));
	float wake = (hull + tail * 0.8) * smoothstep(0.34, 0.60, b) * clamp(0.35 + raft.y * 0.12, 0.0, 1.0);
	c = mix(c, foam, clamp(bank * 0.55 + white * 0.85 + wake * 0.7 + smoothstep(0.70, 0.78, w) * 0.2, 0.0, 0.95));
	ALBEDO = c;
}
