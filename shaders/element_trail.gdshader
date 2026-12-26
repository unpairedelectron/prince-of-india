// The trail behind a blade that has an element in it. UV.x: 0 at the blade, 1 where it was.
// UV.y: 0 at its inner end, 1 at the outer.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/element_noise.gdshaderinc"

uniform int kind = 0;
uniform vec4 core : source_color = vec4(1.0);
uniform vec4 glow : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform vec4 tail : source_color = vec4(0.8, 0.1, 0.0, 1.0);
uniform float power = 1.0;

void fragment() {
	float age = UV.x;
	float y = UV.y;
	float cut = 0.55 * pow(age, 0.8);
	float yy = clamp((y - cut) / max(1.0 - cut, 0.001), 0.0, 1.0);
	float body = smoothstep(0.0, 0.3, yy) * smoothstep(1.0, 0.86, y + age * 0.1) * pow(1.0 - age, 1.1) * step(cut, y);
	vec2 m = en_matter(kind, age, 1.0 - yy, TIME, 3.0);
	float edge = exp(-abs(y - 0.80) * 16.0) * pow(1.0 - age, 1.6);
	ALBEDO = (mix(glow.rgb, tail.rgb, smoothstep(0.1, 0.8, age)) * m.x * 1.2 * body + core.rgb * (m.y * 0.6 * body + edge * 0.7)) * power;
}
