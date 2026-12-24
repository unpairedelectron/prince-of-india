shader_type spatial;
// Haldi earth. Vertex colour r = broad light/dark patches (hides the tiling),
// g = how much bare rock shows; the cliff texture covers steep faces.
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock : source_color, filter_linear_mipmap, repeat_enable;
uniform float meadow = 0.0;        // vertex colour b = where grass has grown over the earth
uniform vec3 turf : source_color = vec3(0.30, 0.36, 0.13);
uniform vec3 tint : source_color = vec3(1.0);
uniform float face_gain = 1.0;     // how light its steep faces are
uniform float wet = 0.0;           // rain: darker earth, and pools of sky where the ground lies low
uniform vec3 pool : source_color = vec3(0.60, 0.67, 0.70);

void fragment() {
	vec3 a = texture(soil, UV).rgb;
	vec3 b = texture(rock, UV2).rgb;
	vec3 c = mix(a, b * mix(1.0, face_gain, step(0.99, COLOR.g)), COLOR.g);
	c = mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))), c, 0.62);   // ochre, not orange
	c = mix(c, turf * (0.55 + 0.9 * dot(a, vec3(0.3, 0.55, 0.15))), meadow * COLOR.b * (1.0 - COLOR.g * 0.8));
	c *= COLOR.r * tint * (1.0 - 0.30 * wet);
	float low = wet * (1.0 - COLOR.g) * smoothstep(0.35, 0.05, COLOR.b) * smoothstep(0.80, 0.69, COLOR.r + 0.35 * (a.g - 0.35));
	float graze = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(c, pool, low * (0.12 + 0.75 * graze * graze));
	NORMAL_MAP = texture(soil_n, UV).rgb;
	NORMAL_MAP_DEPTH = 0.9 * (1.0 - COLOR.g) * (1.0 - low);
	ROUGHNESS = 1.0;
}
