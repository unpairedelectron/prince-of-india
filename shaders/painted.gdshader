shader_type spatial;
// "Painted" character shading for the 2.5D game: the real model's texture,
// lit in soft bands (warm light, cool shadow) with a rim of light, so the
// realistic MakeHuman characters sit in a hand-painted world.
render_mode diffuse_lambert, specular_disabled;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_tex = false;
uniform vec4 shadow_tint : source_color = vec4(0.42, 0.40, 0.58, 1.0);
uniform float band_soft = 0.12;
uniform float rim_strength = 0.35;
uniform vec4 rim_color : source_color = vec4(1.0, 0.86, 0.6, 1.0);
uniform float metal = 0.0;

void fragment() {
	vec4 c = albedo;
	if (has_tex) {
		c *= texture(albedo_tex, UV);
	}
	ALBEDO = c.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;   // hair cards and lashes: cut out, stays in the opaque pass
	ROUGHNESS = 1.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = rim_color.rgb * rim * rim_strength * c.rgb;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(0.05 - band_soft, 0.05 + band_soft, ndl) * ATTENUATION;
	vec3 shade = mix(shadow_tint.rgb, vec3(1.0), lit);
	DIFFUSE_LIGHT += shade * LIGHT_COLOR / PI * (0.75 + 0.25 * lit);
	if (metal > 0.0) {
		vec3 h = normalize(VIEW + LIGHT);
		float spec = pow(max(dot(NORMAL, h), 0.0), 40.0);
		SPECULAR_LIGHT += step(0.5, spec) * LIGHT_COLOR * metal * 0.6;
	}
}
