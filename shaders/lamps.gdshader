shader_type spatial;
// Clay lamps set afloat: each card is a flame and its glow above the waterline
// and a trembling streak of light below it. All of them in one draw call.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
uniform float lit : hint_range(0.0, 1.0) = 0.0;
varying float mine;
varying float when;

void vertex() {
	mine = INSTANCE_CUSTOM.x;
	when = smoothstep(INSTANCE_CUSTOM.y, INSTANCE_CUSTOM.y + 0.12, lit * 1.12);
	VERTEX.x += 0.10 * sin(TIME * 0.5 + mine * 40.0);
	VERTEX.y += 0.02 * sin(TIME * 1.1 + mine * 17.0);
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 2.0, 1.0 - UV.y);          // the waterline is at 0.6
	float up = p.y - 0.62;
	float flick = 0.86 + 0.14 * sin(TIME * (7.0 + 3.0 * mine) + mine * 50.0);
	float core = exp(-(p.x * p.x * 260.0 + pow(up - 0.045, 2.0) * 420.0));
	float halo = exp(-(p.x * p.x * 9.0 + up * up * 26.0)) * 0.34;
	float wob = p.x + 0.10 * sin(p.y * 46.0 + TIME * 2.6 + mine * 9.0) * (0.62 - p.y);
	float streak = exp(-wob * wob * 150.0) * smoothstep(0.02, 0.58, p.y) * step(p.y, 0.61) * (0.45 + 0.55 * step(0.0, sin(p.y * 62.0 - TIME * 3.0 + mine * 30.0))) * 0.75;
	vec3 c = vec3(1.0, 0.86, 0.55) * core * 1.6 + vec3(1.0, 0.50, 0.16) * (halo + streak);
	ALBEDO = c * flick * when;
}
