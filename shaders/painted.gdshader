shader_type spatial;
// Character shading: texture x vertex colour, soft wrapped sunlight, cool
// shadows and a warm rim from the low sun so figures read against the land.
render_mode specular_disabled, cull_back;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform bool vertex_tint = false;
uniform vec3 rim_color : source_color = vec3(1.0, 0.72, 0.42);
uniform float rim_strength = 0.55;
uniform float metal = 0.0;
// Trousers and coat-tails under a skirt (marked by tailor.py: 32 is taken off
// UV.x) are sorted this many metres further away, so that a rising knee does
// not come through the cloth. 0 in the saddle, where the skirt is parted.
uniform float tuck = 0.14;
uniform float live = 0.0;         // 1 in the chapters with photographed land: rim light, reflections and relief are drawn
uniform float weave = 0.0;        // how strongly the picture's light and dark stand up as relief: thread, rings, chased steel

void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * v;
	if (UV.x < -20.0) {
		UV.x += 32.0;
		vec4 b = PROJECTION_MATRIX * (v - vec4(0.0, 0.0, tuck, 0.0));
		POSITION.z = b.z / b.w * POSITION.w;
	}
}

void fragment() {
	vec3 c = albedo.rgb * texture(albedo_tex, UV).rgb;
	if (vertex_tint) c *= COLOR.rgb;
	if (weave * live > 0.0) {
		// the slope of the picture across the screen tilts the surface: relief without a second picture
		float h = dot(c, vec3(0.35, 0.5, 0.15));
		vec3 px = dFdx(VERTEX), py = dFdy(VERTEX);
		vec3 r1 = cross(py, NORMAL), r2 = cross(NORMAL, px);
		float d = dot(px, r1);
		vec3 g = sign(d) * (dFdx(h) * r1 + dFdy(h) * r2) * weave * 0.012;
		NORMAL = normalize(abs(d) * NORMAL - g);
	}
	ALBEDO = c * (1.0 - 0.35 * metal);
	ROUGHNESS = 1.0;
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float rim = f * f * f * smoothstep(-0.3, 0.7, dot(NORMAL, up) - NORMAL.x * 0.6);
	vec3 e = rim_color * rim * rim_strength * (c + 0.12);
	if (metal > 0.0) {
		// polished steel: dark earth below, a bright horizon, the dusk sky above, brightest toward the sun
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float band = smoothstep(-0.10, 0.10, r.y) * (1.0 - 0.62 * smoothstep(0.10, 0.7, r.y)) * (1.0 - 0.35 * r.x);
		e += c * mix(vec3(0.16, 0.12, 0.12), vec3(1.05, 0.82, 0.58), band) * metal * 0.75;
	}
	EMISSION = e * live;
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
