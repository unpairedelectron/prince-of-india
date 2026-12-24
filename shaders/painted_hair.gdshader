shader_type spatial;
// Hair and eyebrow cards: painted.gdshader with an alpha cut.
// shadows and a warm rim from the low sun so figures read against the land.
render_mode specular_disabled, cull_disabled;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform bool vertex_tint = false;
uniform vec3 rim_color : source_color = vec3(1.0, 0.72, 0.42);
uniform float rim_strength = 0.55;
uniform float metal = 0.0;

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	vec3 c = albedo.rgb * t.rgb;
	// small on screen, the strands average away below the cut: give it back
	vec2 px = UV * vec2(textureSize(albedo_tex, 0));
	float mip = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
	ALPHA = clamp(t.a * (1.0 + mip * 0.3), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	if (vertex_tint) c *= COLOR.rgb;
	ALBEDO = c * (1.0 - 0.35 * metal);
	ROUGHNESS = 1.0;
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float rim = f * f * f * smoothstep(-0.3, 0.7, dot(NORMAL, up) - NORMAL.x * 0.6);
	vec3 e = rim_color * rim * rim_strength * (c + 0.12);
	if (metal > 0.0) {
		// polished steel: a cheap fake of the bright horizon in the dusk sky
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float band = smoothstep(-0.25, 0.12, r.y) * (1.0 - 0.55 * smoothstep(0.12, 0.8, r.y));
		e += c * mix(vec3(0.16, 0.12, 0.12), vec3(1.05, 0.82, 0.58), band) * metal * 0.75;
	}
}

void light() {
	float ndl = dot(NORMAL, LIGHT) * 0.72 + 0.28;
	float lit = clamp(ndl, 0.0, 1.0);
	lit *= mix(0.35, 1.0, ATTENUATION);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit;
	if (metal > 0.0) {
		float s = pow(max(dot(NORMAL, normalize(VIEW + LIGHT)), 0.0), 34.0);
		SPECULAR_LIGHT += LIGHT_COLOR * s * metal * 0.5 * ATTENUATION;
	}
}
