shader_type spatial;
// A bank of morning mist lying across the ground: one soft card, one noise read.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(0.72, 0.79, 0.87);
uniform float amount = 0.5;
uniform float phase = 0.0;

void fragment() {
	float n = texture(noise, vec2(UV.x * 1.4 + phase + TIME * 0.006, UV.y * 0.35 + phase)).r;
	float edge = smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x);
	float up = 1.0 - UV.y;
	ALBEDO = color;
	ALPHA = amount * edge * smoothstep(1.0, 0.25, up + (n - 0.5) * 0.9) * smoothstep(0.0, 0.2, up) * smoothstep(1.0, 0.6, up) * (0.55 + 0.6 * n);
}
