shader_type spatial;
// foliage.gdshader for the wet forest: many more leaves under a flat sky, so they are lit
// by the corner and take no shadows. Draws in about half the time.
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap, vertex_lighting, shadows_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float sway = 0.05;
uniform float root = 0.0;         // height below which nothing moves

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = max(0.0, VERTEX.y - root);
	float g = sin(TIME * 1.7 + w.x * 0.55 + w.z * 0.4) + 0.45 * sin(TIME * 4.1 + w.x * 1.9);
	VERTEX.x += g * sway * k;
	VERTEX.z += g * sway * 0.35 * k;
}

void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb * COLOR.r * tint;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ROUGHNESS = 1.0;
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
}
