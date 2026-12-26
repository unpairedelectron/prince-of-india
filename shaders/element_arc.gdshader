// A crescent that sweeps along its arc and burns away behind. UV.x along the arc,
// UV.y 0 at the cutting edge, 1 at the inner side.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/element_noise.gdshaderinc"

uniform int kind = 0;
uniform vec4 core : source_color = vec4(1.0);
uniform vec4 glow : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform vec4 tail : source_color = vec4(0.8, 0.1, 0.0, 1.0);
uniform float progress = 0.0;
uniform float len = 0.75;
uniform float seed = 0.0;
uniform float power = 1.0;
uniform bool whole = false;            // a crescent that flies: all of it is there, thin at both ends

void fragment() {
	float u = UV.x;
	float y = UV.y;
	float s;
	float thick;
	if (whole) {
		s = 1.0 - abs(u * 2.0 - 1.0);
		thick = pow(max(sin(u * PI), 0.0), 0.7);
	} else {
		float head = progress * (1.0 + len);
		s = (u - (head - len)) / len;
		float in_it = step(0.0, s) * step(s, 1.0);
		s = clamp(s, 0.0, 1.0);
		thick = in_it * pow(s, 0.55) * smoothstep(1.0, 0.88, s);
	}
	float eaten = thick * (1.0 - 0.55 * (1.0 - s) * en_noise(vec2(u * 9.0 - TIME * 2.0 + seed, y * 3.0)));
	float mask = 1.0 - smoothstep(eaten * 0.7, eaten + 0.001, y);
	vec2 m = en_matter(kind, 1.0 - s, y, TIME, seed);
	float edge = exp(-y * 13.0) * smoothstep(0.05, 0.6, s) * step(0.001, thick);
	ALBEDO = ((mix(tail.rgb, glow.rgb, s) * m.x * 1.15 + core.rgb * m.y * 0.6) * mask + core.rgb * edge * 0.8) * power;
}
