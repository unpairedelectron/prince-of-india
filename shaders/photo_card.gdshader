shader_type spatial;
// An upright photograph of a plant or a rock. The evening sun is already in it, so it is
// not lit again: it only darkens where it meets the ground, sways, and fades into the haze.
render_mode unshaded, cull_disabled, alpha_to_coverage;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
varying flat vec4 cut;

void vertex() {
	cut = INSTANCE_CUSTOM;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = VERTEX.y * VERTEX.y * COLOR.a;
	VERTEX.x += (sin(TIME * 1.5 + w.x * 0.7 + w.z) + 0.5 * sin(TIME * 3.7 + w.x * 2.1)) * 0.014 * k;
}

void fragment() {
	vec4 c = texture(tex, cut.xy + UV * cut.zw);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.30;
	ALPHA_ANTIALIASING_EDGE = 0.45;
	ALPHA_TEXTURE_COORDINATE = (cut.xy + UV * abs(cut.zw)) * vec2(textureSize(tex, 0));
	ALBEDO = c.rgb * COLOR.rgb * tint * mix(1.0, 0.55, smoothstep(0.86, 1.0, UV.y));
}
