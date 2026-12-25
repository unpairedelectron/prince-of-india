shader_type spatial;
// A parallax backdrop strip rendered in Blender (tools/environment_pipeline).
// Light is already in the picture; here it only gets distance haze and a bank
// of mist along its foot. One texture read, no lighting: cheap on phones.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 haze : source_color = vec3(0.90, 0.70, 0.52);
uniform float haze_amount = 0.3;
uniform float mist = 0.5;
uniform float mist_height = 0.35;
uniform float gain = 1.0;
uniform bool flip = false;
uniform vec3 tint : source_color = vec3(1.0);
uniform float glow = 0.0;       // lit windows and fires keep their own light when the rest is dark
uniform float ends = 0.0;       // how much of each end fades out, so that one picture runs into the next
uniform float slope = 0.0;      // how much of each end runs down into the ground, as a range of hills does
uniform float slide = 0.0;      // drifts sideways (cloud)

uniform vec2 tilt = vec2(0.0);  // how far its left and right ends are raised, to follow the land

void vertex() {
	VERTEX.y += mix(tilt.x, tilt.y, UV.x);
}

void fragment() {
	vec2 uv = UV;
	if (flip) uv.x = 1.0 - uv.x;
	uv.x = slide != 0.0 ? fract(uv.x + TIME * slide) : uv.x;
	if (slope > 0.0) {
		float e = min(smoothstep(0.0, slope, UV.x), smoothstep(1.0, 1.0 - slope, UV.x));
		uv.y -= (1.0 - e) * 0.62;
	}
	vec4 c = texture(tex, uv);
	c.a *= step(0.004, uv.y);
	float lamp = glow * smoothstep(0.25, 0.5, c.r - c.b);
	float up = 1.0 - UV.y;
	float m = clamp(haze_amount + mist * smoothstep(mist_height, 0.0, up), 0.0, 1.0);
	ALBEDO = mix(mix(c.rgb * gain * tint, haze, m), c.rgb, lamp);
	ALPHA = ends > 0.0 ? c.a * smoothstep(0.0, ends, UV.x) * smoothstep(1.0, 1.0 - ends, UV.x) : c.a;
}
