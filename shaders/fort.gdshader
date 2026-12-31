shader_type spatial;
// The fort kit: scripts/side/fort_kit.gd bakes each part's colours and occlusion
// into the vertex colour, so a part is one surface. Alpha says what it is made
// of: 1 = dressed stone (textured), 0.5 = wood (grain), 0.15 = lime-wash (stained
// and patched), 0.04 = cloth (creased, weathered), 0 = plain.
render_mode diffuse_lambert, specular_disabled, cull_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D lime_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cotton : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float photo = 0.0;       // photographed wall and plaster in place of the painted ones
uniform vec3 tint : source_color = vec3(1.0);
uniform float sat = 0.72;        // by moonlight stone has little colour
varying float high;
varying vec3 place;
varying float flat_up;          // 1 on what one walks on
varying float deep;             // how far behind the line on which they fight

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	high = w.y;
	place = w;
	flat_up = smoothstep(0.85, 0.97, normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y);
	deep = -w.z;
}

void fragment() {
	float stone = smoothstep(0.7, 0.9, COLOR.a);
	float wood = smoothstep(0.2, 0.4, COLOR.a) * (1.0 - stone);
	float lime = smoothstep(0.06, 0.12, COLOR.a) * (1.0 - wood) * (1.0 - stone);
	// each kind of surface reads only the pictures it needs: a street of white walls fills the screen
	vec3 c = COLOR.rgb;
	vec3 bump = vec3(0.5, 0.5, 1.0);
	float paved = photo * stone * step(0.5, flat_up);
	if (paved > 0.5) {
		// worn slabs underfoot: the grain lies in the ground, not along the picture of a wall
		vec2 g = place.xz;
		vec3 p = texture(lime_tex, g * 0.31).rgb;
		float broad = texture(lime_tex, g.yx * 0.047 + 0.3).g;
		float worn = texture(lime_tex, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * g * 0.93).g;
		vec3 mean = vec3(0.729, 0.682, 0.663);      // of the picture
		c *= 0.96 * max(pow(p / mean, vec3(1.8)) * pow(broad / mean.g, 3.2) * pow(worn / mean.g, 1.3), vec3(0.62));
	} else if (stone > 0.01) {
		vec3 t = texture(tex, UV).rgb;
		t = mix(vec3(dot(t, vec3(0.3, 0.55, 0.15))), t, sat * (1.0 - 0.35 * photo));   // sandstone, not mustard
		t *= mix(t * 2.1 + 0.75, (t * 1.1 + 1.45) * vec3(0.93, 1.0, 1.02), photo);                 // the joints read from a distance
		c *= mix(vec3(1.0), t, stone);
		if (photo > 0.5) {
			// four hundred monsoons: laid over the wall as a whole, so that no course of stones looks like the next
			vec2 g = vec2(place.x + place.z * 0.7, place.y);
			float old = texture(lime_tex, g * 0.043 + 0.17, 3.0).g / 0.682;
			float run = texture(lime_tex, g * vec2(0.23, 0.021), 2.0).g / 0.682;
			float age = clamp(pow(old, 5.0) * pow(run, 3.6), 0.55, 1.35);
			c *= mix(1.0, age, stone);
			c = mix(c, c * vec3(0.86, 1.02, 0.84), stone * smoothstep(0.95, 0.60, age));      // moss where the wet stands
		}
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
	// feet have polished them: looked at along the ground they take a little of the sky
	float graze = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	c = mix(c, c * 1.12 + vec3(0.020, 0.019, 0.020), paved * smoothstep(0.55, 0.95, graze));
	ALBEDO = c * tint;
	NORMAL_MAP = bump;
	NORMAL_MAP_DEPTH = 0.9 * stone * (1.0 - paved) * (1.0 - 0.45 * air);
	ROUGHNESS = 1.0;
}
