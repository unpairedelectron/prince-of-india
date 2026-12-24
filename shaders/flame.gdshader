shader_type spatial;
// A flame on a card that turns to the camera: noise rising through a teardrop.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float phase = 0.0;
uniform float power = 1.0;

void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	vec4 o = VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	POSITION = PROJECTION_MATRIX * (o + vec4(VERTEX.x * s.x, VERTEX.y * s.y, 0.0, 0.0));
}

void fragment() {
	float up = 1.0 - UV.y;
	float n = texture(noise, vec2(UV.x * 0.7 + phase, UV.y * 0.8 + TIME * 0.9 + phase)).r;
	float m = texture(noise, vec2(UV.x * 1.6 - phase, UV.y * 1.3 + TIME * 1.5)).r;
	float x = (UV.x - 0.5) * 2.0 + (n - 0.5) * 0.9 * up;
	float w = mix(0.62, 0.06, up) * smoothstep(0.0, 0.10, up);
	float f = smoothstep(w, w * 0.25, abs(x)) * smoothstep(0.98, 0.35, up + (m - 0.5) * 0.8);
	vec3 c = mix(vec3(0.95, 0.22, 0.03), vec3(1.0, 0.78, 0.34), smoothstep(0.35, 0.95, f * (1.15 - up * 0.7)));
	ALBEDO = c * f * power;
}
