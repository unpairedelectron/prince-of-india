// What the men are made of, shared by painted.gdshader and cloak.gdshader.
// One picture for all (tools/character_pipeline/make_surfaces.py): R creased
// cotton, G worn steel, B hide, A skin. All of it is off where live = 0.

uniform sampler2D surf : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec3 road : source_color = vec3(0.62, 0.47, 0.30);   // the dust of the place

// Tilts the normal by the slope of `h` (metres) across the screen: relief without a second picture.
vec3 raised(vec3 n, vec3 at, float h) {
	vec3 px = dFdx(at), py = dFdy(at);
	vec3 r1 = cross(py, n), r2 = cross(n, px);
	float d = dot(px, r1);
	return normalize(abs(d) * n - sign(d) * (dFdx(h) * r1 + dFdy(h) * r2));
}

// Cotton: darker in the hollows, bleached on the creases, dust of the road up from the hem.
vec3 cotton(vec3 c, float a, float b, float high) {
	c *= mix(0.72, 1.14, a) * mix(0.88, 1.08, b);
	float grey = dot(c, vec3(0.3, 0.55, 0.15));
	c = mix(c, vec3(grey), 0.12 + 0.14 * b);
	float dust = smoothstep(0.95, 0.02, high) * (0.25 + 0.75 * smoothstep(0.25, 0.75, b));
	return mix(c, road * 0.62, dust * 0.52);
}

// The place as a polished thing shows it: earth, a bright haze, the sky.
vec3 mirrored(vec3 r, float blur) {
	float w = 0.06 + 0.30 * blur;
	vec3 e = mix(vec3(0.17, 0.12, 0.08), vec3(0.95, 0.78, 0.58), smoothstep(-w, w, r.y));
	e = mix(e, vec3(0.40, 0.44, 0.52), smoothstep(0.08, 0.55 + 0.3 * blur, r.y));
	return e * (1.0 - 0.35 * r.x);
}
