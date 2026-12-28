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
// the first sky's own cut: where along it the picture begins (the moon out from behind the bars),
// and how much more or less of it is shown across and down (the moon round)
uniform vec4 cut = vec4(0.0, 1.0, 1.0, 0.0);      // along, width, height, down

void fragment() {
	vec2 uv = vec2(UV.x * span + scroll + TIME * 0.0006, mix(top, bottom, UV.y));
	vec3 c = texture(tex, vec2(uv.x + UV.x * span * (cut.y - 1.0) + cut.x, top + (uv.y - top) * cut.z + cut.w)).rgb;
	if (turn > 0.001) c = mix(c, texture(tex2, uv).rgb, turn);
	ALBEDO = c * tint;
}
