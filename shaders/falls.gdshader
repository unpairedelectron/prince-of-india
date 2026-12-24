shader_type spatial;
// Falling water: streaks that run down the sheet, white where it breaks up.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 water : source_color = vec3(0.62, 0.72, 0.76);
uniform vec3 foam : source_color = vec3(0.93, 0.96, 0.95);
uniform float speed = 1.0;

void fragment() {
	float a = texture(noise, vec2(UV.x * 1.3, UV.y * 0.10 - TIME * 0.17 * speed)).r;
	float b = texture(noise, vec2(UV.x * 3.7 + 0.3, UV.y * 0.17 - TIME * 0.29 * speed)).r;
	float w = a * 0.5 + b * 0.5;
	float e = min(UV.x, 1.0 - UV.x) * 2.0;
	ALBEDO = mix(water, foam, smoothstep(0.34, 0.66, w));
	ALPHA = smoothstep(0.02, 0.42, e + (w - 0.5) * 0.7) * mix(0.70, 1.0, smoothstep(0.38, 0.56, w));
}
