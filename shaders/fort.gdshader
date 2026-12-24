shader_type spatial;
// The fort kit: scripts/side/fort_kit.gd bakes each part's colours and occlusion
// into the vertex colour, so a part is one surface. Alpha says what it is made
// of: 1 = dressed stone (textured), 0.5 = wood (grain), 0 = plain.
render_mode diffuse_lambert, specular_disabled, cull_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float sat = 0.72;        // by moonlight stone has little colour
varying float high;

void vertex() {
	high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float stone = smoothstep(0.7, 0.9, COLOR.a);
	float wood = smoothstep(0.2, 0.4, COLOR.a) * (1.0 - stone);
	vec3 t = texture(tex, UV).rgb;
	t = mix(vec3(dot(t, vec3(0.3, 0.55, 0.15))), t, sat);       // sandstone, not mustard
	t *= t * 2.1 + 0.75;                                       // the joints read from a distance
	float grain = 0.55 + 1.3 * texture(tex, UV * vec2(2.3, 0.11)).g;
	vec3 c = COLOR.rgb * mix(mix(vec3(1.0), vec3(grain), wood), t, stone);
	// rain-dark at the foot
	c *= mix(1.0, 0.74 + 0.26 * smoothstep(0.0, 1.5, high), stone);
	ALBEDO = c * tint;
	NORMAL_MAP = texture(nrm, UV).rgb;
	NORMAL_MAP_DEPTH = 0.9 * stone;
	ROUGHNESS = 1.0;
}
