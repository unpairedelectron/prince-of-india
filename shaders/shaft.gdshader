shader_type spatial;
// A shaft of sun through leaves and spray: one soft slanting card, added to the picture.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(1.0, 0.90, 0.66);
uniform float amount = 0.0;
uniform float phase = 0.0;

void fragment() {
	float n = texture(noise, vec2(UV.x * 1.1 + phase + TIME * 0.008, 0.2 + phase)).r;
	float edge = smoothstep(0.0, 0.35, UV.x) * smoothstep(1.0, 0.65, UV.x);
	ALBEDO = color * amount * edge * smoothstep(0.30, 0.68, n) * smoothstep(0.0, 0.10, UV.y) * smoothstep(1.0, 0.25, UV.y);
}
