shader_type spatial;
// Haldi earth. Vertex colour r = broad light/dark patches (hides the tiling),
// g = how much bare rock shows; the cliff texture covers steep faces.
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);

void fragment() {
	vec3 a = texture(soil, UV).rgb;
	vec3 b = texture(rock, UV2).rgb;
	vec3 c = mix(a, b, COLOR.g);
	c = mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))), c, 0.62);   // ochre, not orange
	ALBEDO = c * COLOR.r * tint;
	NORMAL_MAP = texture(soil_n, UV).rgb;
	NORMAL_MAP_DEPTH = 0.9 * (1.0 - COLOR.g);
	ROUGHNESS = 1.0;
}
