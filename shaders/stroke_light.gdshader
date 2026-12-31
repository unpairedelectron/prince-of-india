// The light round a stroke: strongest along the middle of it and at the steel, gone at both borders.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 glow : source_color = vec4(1.0, 0.75, 0.42, 1.0);
uniform float power = 0.5;

void fragment() {
	float y = UV.y * 2.0 - 1.0;
	float side = 1.0 - y * y;
	float k = side * side * side * pow(1.0 - UV.x, 1.6) * smoothstep(0.0, 0.06, UV.x) * COLOR.a;
	ALBEDO = glow.rgb * k * power;
}
