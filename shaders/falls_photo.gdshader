shader_type spatial;
// The photographed waterfall wall. Rock and ferns stand still; whatever is white in the
// middle of the picture is water, and light runs down it.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 haze : source_color = vec3(0.90, 0.70, 0.52);
uniform float haze_amount = 0.1;
uniform float gain = 1.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec2 part = vec2(0.0, 1.0);     // which stretch of the picture, left to right (or mirrored)
uniform float slope = 0.0;              // its left end breaks off, about here

void fragment() {
	vec2 uv = vec2(mix(part.x, part.y, UV.x), UV.y);
	float mid = smoothstep(0.36, 0.40, uv.x) * smoothstep(0.64, 0.60, uv.x) * smoothstep(0.12, 0.16, uv.y);
	vec4 c = texture(tex, uv);
	float a = texture(noise, vec2(uv.x * 9.0, uv.y * 0.32 - TIME * 0.42)).r;
	float b = texture(noise, vec2(uv.x * 23.0 + 0.3, uv.y * 0.55 - TIME * 0.71)).r;
	// the sheet itself slips a little, so its edge is never the same twice
	mid *= smoothstep(0.16, 0.40, min(c.r, min(c.g, c.b)));
	vec4 d = texture(tex, uv + vec2((a - 0.5) * 0.006, (b - 0.5) * 0.035) * mid);
	c.rgb = mix(c.rgb, d.rgb, mid);
	float white = mid * smoothstep(0.10, 0.45, min(c.r, min(c.g, c.b)));
	c.rgb *= mix(1.0, 0.55 + 0.95 * (a * 0.5 + b * 0.5), white);
	c.a *= step(0.004, uv.y) * step(slope * (0.75 + 0.9 * floor(texture(noise, vec2(0.2, floor(UV.y * 17.0) / 17.0)).r * 8.0) / 8.0), UV.x + 0.0001);
	ALBEDO = mix(c.rgb * gain * tint, haze, haze_amount);
	ALPHA = c.a;
}
