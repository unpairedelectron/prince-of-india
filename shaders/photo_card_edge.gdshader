shader_type spatial;
// The soft rim of photo_card.gdshader: the card itself is cut hard at 0.30, and what fades
// out beyond the cut is laid over the land here. Only where the men are drawn with everything.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;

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
	if (c.a >= 0.30 || c.a < 0.02) discard;
	ALPHA = c.a / 0.30;
	ALBEDO = c.rgb * COLOR.rgb * tint * mix(1.0, 0.55, smoothstep(0.86, 1.0, UV.y));
}
