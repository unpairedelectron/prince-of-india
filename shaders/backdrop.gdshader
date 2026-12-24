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

void fragment() {
	vec2 uv = UV;
	if (flip) uv.x = 1.0 - uv.x;
	vec4 c = texture(tex, uv);
	float up = 1.0 - UV.y;
	float m = clamp(haze_amount + mist * smoothstep(mist_height, 0.0, up), 0.0, 1.0);
	ALBEDO = mix(c.rgb * gain, haze, m);
	ALPHA = c.a;
}
