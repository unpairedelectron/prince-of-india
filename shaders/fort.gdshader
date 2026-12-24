shader_type spatial;
// The fort kit: scripts/side/fort_kit.gd bakes each part's colours and occlusion
// into the vertex colour, so a part is one surface. Alpha says what it is made
// of: 1 = dressed stone (textured), 0.5 = wood (grain), 0.15 = lime-wash (stained
// and patched), 0 = plain.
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
	float lime = smoothstep(0.06, 0.12, COLOR.a) * (1.0 - wood) * (1.0 - stone);
	// each kind of surface reads only the pictures it needs: a street of white walls fills the screen
	vec3 c = COLOR.rgb;
	vec3 bump = vec3(0.5, 0.5, 1.0);
	if (stone > 0.01) {
		vec3 t = texture(tex, UV).rgb;
		t = mix(vec3(dot(t, vec3(0.3, 0.55, 0.15))), t, sat);   // sandstone, not mustard
		t *= t * 2.1 + 0.75;                                   // the joints read from a distance
		c *= mix(vec3(1.0), t, stone);
		bump = texture(nrm, UV).rgb;
	} else if (wood > 0.01) {
		c *= mix(1.0, 0.55 + 1.3 * texture(tex, UV * vec2(2.3, 0.11)).g, wood);
	} else if (lime > 0.01) {             // years of rain and new coats of white
		float old = texture(tex, UV * 0.16).g, run = texture(tex, UV * vec2(0.55, 0.05)).g;
		c *= mix(1.0, 0.80 + 0.34 * old + 0.24 * (run - 0.4), lime);
		c = mix(c, c * vec3(1.0, 0.93, 0.82), lime * smoothstep(0.50, 0.32, old));
	}
	// rain-dark at the foot
	c *= mix(1.0, 0.74 + 0.26 * smoothstep(0.0, 1.5, high), stone);
	ALBEDO = c * tint;
	NORMAL_MAP = bump;
	NORMAL_MAP_DEPTH = 0.9 * stone;
	ROUGHNESS = 1.0;
}
