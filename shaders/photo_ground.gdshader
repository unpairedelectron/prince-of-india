shader_type spatial;
// ground.gdshader with a photographed soil: two sizes of it, laid at an angle to one
// another and changing places in broad patches, so that the eye finds no pattern.
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock : source_color, filter_linear_mipmap, repeat_enable;
uniform float meadow = 0.0;        // vertex colour b = where grass has grown over the earth
uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;      // seen from above
uniform vec3 turf : source_color = vec3(1.0);
uniform float wet = 0.0;           // rain: darker earth, and pools of sky where the ground lies low
uniform vec3 pool : source_color = vec3(0.60, 0.67, 0.70);
uniform vec3 tint : source_color = vec3(1.0);

void fragment() {
	vec2 u1 = UV * 2.7;
	vec2 u2 = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * UV * 1.6 + 0.31;
	float k = smoothstep(0.70, 0.96, COLOR.r + 0.18 * sin(UV.x * 1.9 + sin(UV.y * 2.7)));
	vec3 a = mix(texture(soil, u2).rgb, texture(soil, u1).rgb, k);
	vec3 b = texture(rock, UV2 * 1.3).rgb;
	float face = step(0.99, COLOR.g);
	// bare stones and dry litter gather away from the trodden middle
	vec3 c = mix(a, b * 0.72, max(face, COLOR.g * 0.55 * smoothstep(0.30, 0.55, b.r)));
	c = mix(c, c * vec3(0.78, 0.74, 0.58), COLOR.b * 0.75 * (1.0 - face));
	float grain = dot(a, vec3(0.3, 0.55, 0.15));
	if (meadow > 0.0) {
		vec3 g = mix(texture(grass, u2 * 0.75).rgb, texture(grass, u1 * 0.8).rgb, k) * turf;
		// it thins out toward the path: the blades that stand highest go last
		float grows = smoothstep(0.0, 0.25, COLOR.b * 1.15 - 0.30 + (g.g - 0.12) * 0.8);
		c = mix(c, g, meadow * grows * (1.0 - face));
		c = mix(c, g, meadow * face * smoothstep(0.42, 0.25, b.r) * 0.6);
	}
	c *= COLOR.r * tint * (1.0 - 0.25 * wet);
	float low = wet * (1.0 - COLOR.g) * smoothstep(0.35, 0.05, COLOR.b) * smoothstep(0.80, 0.69, COLOR.r + 1.2 * (grain - 0.10));
	float graze = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(c, pool, low * (0.10 + 0.70 * graze * graze));
	NORMAL_MAP = mix(texture(soil_n, u2).rgb, texture(soil_n, u1).rgb, k);
	NORMAL_MAP_DEPTH = 1.1 * (1.0 - face) * (1.0 - low);
	ROUGHNESS = 1.0;
}
