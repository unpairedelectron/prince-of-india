// A crescent that sweeps along its arc and breaks up behind. UV.x along the arc,
// UV.y 0 at the cutting edge, 1 at the inner side.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/element_noise.gdshaderinc"

uniform int kind = 0;
uniform vec4 core : source_color = vec4(1.0);
uniform vec4 glow : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform vec4 tail : source_color = vec4(0.8, 0.1, 0.0, 1.0);
uniform float progress = 0.0;
uniform float seed = 0.0;
uniform float power = 1.0;
uniform bool whole = false;            // a crescent that flies: all of it is there, thin at both ends

void fragment() {
	float u = UV.x;
	float ends = pow(max(sin(u * PI), 0.0), 0.6);
	float a;
	float there = 1.0;
	if (whole) {
		a = abs(u * 2.0 - 1.0) * 0.6;
	} else {
		// drawn in the first third of its time from end to end, then it goes, the oldest first
		float head = smoothstep(0.0, 0.34, progress) * 1.12;
		there = smoothstep(0.0, 0.10, head - u);
		float gone = clamp((progress - 0.34) / 0.66, 0.0, 1.0);
		a = clamp(gone * 1.25 + (1.0 - u) * 0.45 * (1.0 - gone), 0.0, 1.0);
	}
	float y = UV.y / max(ends, 0.02);       // narrower towards both ends
	float rim = 0.24 * (1.0 - en_lick(kind, (1.0 - u) * 1.3, UV.y * 2.0, TIME, seed));
	float side = smoothstep(rim, rim + 0.10, y) * (1.0 - smoothstep(0.22, 1.0, y));
	float h = side * there * (1.0 - a * a) * smoothstep(0.0, 0.25, ends);
	vec4 c = en_paint(kind, h, a, y, TIME, seed, core.rgb, glow.rgb, tail.rgb);
	ALBEDO = c.rgb;
	ALPHA = c.a * clamp(power, 0.0, 1.0);
}
