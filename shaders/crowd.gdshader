shader_type spatial;
// Men fighting far off: each quad shows one man from a sheet of sixteen moments
// (a cut, then a guard). INSTANCE_CUSTOM: row, phase, blows a second (0 = he
// lies still), 1 = he looks the other way.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D men : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 light : source_color = vec4(1.0);
varying flat vec4 who;

void vertex() {
	who = INSTANCE_CUSTOM;
}

void fragment() {
	float k = who.z > 0.001 ? floor(fract(TIME * who.z + who.y) * 16.0) : floor(who.y * 15.99);
	vec2 uv = vec2(who.w > 0.5 ? 1.0 - UV.x : UV.x, UV.y);
	vec2 cell = clamp(uv, vec2(0.004, 0.006), vec2(0.996, 0.994));
	vec4 c = texture(men, vec2((k + cell.x) / 16.0, (floor(who.x + 0.5) + cell.y) / 4.0));
	vec2 s = (UV - vec2(0.5, 0.962)) / vec2(0.20, 0.022);       // his shadow
	float shade = (1.0 - smoothstep(0.35, 1.0, length(s))) * 0.42 * step(0.001, who.z);
	float a = c.a + shade * (1.0 - c.a);
	ALBEDO = c.rgb * light.rgb * c.a / max(a, 0.001);
	ALPHA = a;
}
