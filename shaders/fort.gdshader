shader_type spatial;
// The fort kit: scripts/side/fort_kit.gd bakes each part's colours and occlusion
// into the vertex colour, so a part is one surface. Alpha says what it is made
// of: 1 = dressed stone (textured), 0.5 = wood (grain), 0.15 = lime-wash (stained
// and patched), 0.04 = cloth (creased, weathered), 0 = plain.
render_mode diffuse_lambert, specular_disabled, cull_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D lime_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cotton : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float photo = 0.0;       // photographed wall and plaster in place of the painted ones
uniform vec3 tint : source_color = vec3(1.0);
uniform float sat = 0.72;        // by moonlight stone has little colour
varying float high;
varying float deep;             // how far behind the line on which they fight

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	high = w.y;
	deep = -w.z;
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
		t = mix(vec3(dot(t, vec3(0.3, 0.55, 0.15))), t, sat * (1.0 - 0.35 * photo));   // sandstone, not mustard
		t *= mix(t * 2.1 + 0.75, (t * 1.1 + 1.45) * vec3(0.93, 1.0, 1.02), photo);                 // the joints read from a distance
		c *= mix(vec3(1.0), t, stone);
		bump = texture(nrm, UV).rgb;
	} else if (wood > 0.01) {
		c *= mix(1.0, 0.55 + 1.3 * texture(tex, UV * vec2(2.3, 0.11)).g, wood);
	} else if (lime > 0.01 && photo > 0.5) {
		vec3 p = texture(lime_tex, UV * 0.42).rgb;
		float big = texture(lime_tex, UV.yx * 0.071).g, run = texture(tex, UV * vec2(0.55, 0.05)).g;
		c *= mix(vec3(1.0), pow(p / vec3(0.49, 0.43, 0.40), vec3(1.8)) * (0.72 + 0.62 * big) * (0.90 + 0.30 * run) * vec3(0.37, 0.35, 0.32), lime);
	} else if (lime > 0.01) {             // years of rain and new coats of white
		float old = texture(tex, UV * 0.16).g, run = texture(tex, UV * vec2(0.55, 0.05)).g;
		c *= mix(1.0, 0.80 + 0.34 * old + 0.24 * (run - 0.4), lime);
		c = mix(c, c * vec3(1.0, 0.93, 0.82), lime * smoothstep(0.50, 0.32, old));
	}
	if (photo > 0.5 && COLOR.a > 0.02 && COLOR.a < 0.06) {      // tents and hangings: creased, bleached, dusty below
		float a = texture(cotton, UV * 0.55).r, b = texture(cotton, UV * 0.13 + 0.4).r;
		c *= mix(0.55, 1.05, a) * mix(0.70, 1.08, b);
		c = mix(c, vec3(0.20, 0.15, 0.10), 0.45 * smoothstep(1.2, 0.0, high) * b);
	}
	// rain-dark at the foot
	c *= mix(1.0, 0.74 + 0.26 * smoothstep(0.0, 1.5, high), stone);
	// the walls stand back from the men in front of them: less contrast, less light
	float air = smoothstep(1.6, 7.0, deep);
	c = mix(c, vec3(dot(c, vec3(0.32, 0.50, 0.18))) * vec3(0.98, 0.95, 0.93), 0.30 * air) * (1.0 - (0.24 - 0.17 * lime) * air);      // white walls stay white
	ALBEDO = c * tint;
	NORMAL_MAP = bump;
	NORMAL_MAP_DEPTH = 0.9 * stone * (1.0 - 0.45 * air);
	ROUGHNESS = 1.0;
}
