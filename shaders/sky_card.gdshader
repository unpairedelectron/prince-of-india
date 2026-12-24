shader_type spatial;
// Painted sky behind everything, on a distant quad that travels with the camera; clouds drift slowly.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

uniform sampler2D tex : source_color, filter_linear, repeat_enable;
uniform float scroll = 0.0;       // set from the camera: a hint of parallax
uniform vec3 tint : source_color = vec3(1.0);
uniform float span = 0.62;
uniform float top = 0.08;
uniform float bottom = 1.0;
uniform sampler2D tex2 : source_color, filter_linear, repeat_enable;   // the sky it turns into
uniform float turn = 0.0;

void fragment() {
	vec2 uv = vec2(UV.x * span + scroll + TIME * 0.0006, mix(top, bottom, UV.y));
	vec3 c = texture(tex, uv).rgb;
	if (turn > 0.001) c = mix(c, texture(tex2, uv).rgb, turn);
	ALBEDO = c * tint;
}
