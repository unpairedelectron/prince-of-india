// The stroke behind a blade. UV.x: 0 at the steel, 1 where it is gone. UV.y: 0 at its inner
// side, 1 at the outer. COLOR.a: how fast the blade went there.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/element_noise.gdshaderinc"

uniform int kind = 0;
uniform vec4 core : source_color = vec4(1.0);
uniform vec4 glow : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform vec4 tail : source_color = vec4(0.8, 0.1, 0.0, 1.0);
uniform float power = 1.0;

void fragment() {
	float a = UV.x;
	float y = 1.0 - UV.y;
	// the outer third belongs to the tongues; at the steel itself the border is whole
	float rim = kind == 6 ? 0.0 : 0.36 * (1.0 - en_lick(kind, a, y, TIME, 3.0) * smoothstep(0.0, 0.10, a));
	float side = smoothstep(rim, rim + 0.15, y) * (1.0 - smoothstep(0.25, 1.0, y));
	float h = side * pow(1.0 - a, 0.7) * COLOR.a;
	vec4 c = en_paint(kind, h, a, y, TIME, 3.0, core.rgb, glow.rgb, tail.rgb);
	ALBEDO = c.rgb;
	ALPHA = c.a * power;
}
