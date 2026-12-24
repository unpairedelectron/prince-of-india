shader_type spatial;
// River in the gorge: long ripples drawn out along the current tilt a
// reflection of the dusk sky; white water where it meets the rocks.
render_mode unshaded, shadows_disabled, fog_disabled;

uniform sampler2D ripple : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.10, 0.19, 0.23);
uniform vec3 sky : source_color = vec3(0.86, 0.66, 0.50);
uniform vec3 foam : source_color = vec3(0.95, 0.89, 0.80);

void fragment() {
	// UV.x across the stream, UV.y along it
	float a = texture(ripple, UV * vec2(2.6, 11.0) + vec2(0.0, TIME * 0.11)).r;
	float b = texture(ripple, UV * vec2(5.5, 21.0) + vec2(0.37, TIME * 0.19)).r;
	float w = (a + b) * 0.5;
	float glow = smoothstep(0.36, 0.70, w);                 // crests catch the sky
	vec3 c = mix(deep, sky, 0.20 + glow * 0.20 + 0.30 * (1.0 - UV.y));
	float side = min(UV.x, 1.0 - UV.x);
	float bank = smoothstep(0.30, 0.14, side + (a - 0.5) * 0.22);   // broken line of white water
	float fleck = smoothstep(0.64, 0.74, b * 0.65 + a * 0.35);
	c = mix(c, foam, clamp(bank * smoothstep(0.42, 0.62, b) * 0.5 + fleck * 0.28, 0.0, 1.0));
	ALBEDO = c;
}
