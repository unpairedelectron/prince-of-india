shader_type spatial;
// River in the gorge: two scrolling ripples tilt a reflection of the dusk sky.
render_mode unshaded, shadows_disabled, fog_disabled;

uniform sampler2D ripple : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.13, 0.22, 0.27);
uniform vec3 sky : source_color = vec3(0.93, 0.72, 0.52);
uniform vec3 foam : source_color = vec3(0.98, 0.90, 0.78);

void fragment() {
	vec2 n = texture(ripple, UV * vec2(3.0, 14.0) + vec2(0.0, TIME * 0.10)).rg + texture(ripple, UV * vec2(5.0, 23.0) + vec2(0.3, TIME * 0.17)).rg - 1.0;
	float f = clamp(0.36 + n.x * 0.9 + n.y * 0.7 + 0.30 * (1.0 - UV.y), 0.0, 1.0);
	vec3 c = mix(deep, sky, f * 0.8);
	c = mix(c, foam, smoothstep(0.86, 1.0, f + n.x * 0.35) * 0.7);
	float edge = smoothstep(0.10, 0.0, min(UV.x, 1.0 - UV.x));
	ALBEDO = mix(c, foam, edge * 0.45);
}
