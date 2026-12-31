shader_type spatial;
// The lake at Udaipur. Long ripples turn the light: near the lens you look down
// into dark water, far off it is all sky, and the white town hangs in it upside
// down (one mirrored look-up of the backdrop strip). No lights, no screen copy.
render_mode unshaded, shadows_disabled, fog_disabled;

uniform sampler2D ripple : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D town : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 town_at = vec4(0.0, 100.0, 0.0, 20.0);   // left edge, width, foot, height
uniform float town_z = -60.0;
uniform sampler2D wood : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 wood_at = vec4(1e6, 1e6, 58.0, 20.0);     // the woods to either side of the town: where each begins, a card's width, its height
uniform vec3 town_tint : source_color = vec3(1.0);
uniform vec3 deep : source_color = vec3(0.05, 0.12, 0.14);
uniform vec3 low : source_color = vec3(0.98, 0.84, 0.62);     // the sky near the hills
uniform vec3 high : source_color = vec3(0.42, 0.56, 0.62);    // and higher up
uniform vec3 hill : source_color = vec3(0.45, 0.42, 0.42);    // the far shore's own reflection
uniform vec3 sun_dir = vec3(-0.35, 0.12, -0.93);
uniform vec3 sun_color : source_color = vec3(1.0, 0.90, 0.66);
uniform float glitter = 1.0;
uniform float slide = 0.0;                                    // how far the shore still is: the water runs past the boat
uniform vec4 hulls[4];                                        // x, half length, z, half beam: a boat sits in the water, not on it
uniform vec2 quay = vec2(1000.0, 3.0);                        // from this x on, the ghat's edge at this z
uniform vec3 haze : source_color = vec3(0.94, 0.83, 0.66);    // what the far water is lost in
varying vec3 w;

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 v = w - CAMERA_POSITION_WORLD;
	float far = length(v);
	v /= far;
	vec2 p = vec2(w.x - slide, w.z);
	vec2 a = texture(ripple, p * vec2(0.050, 0.130) + TIME * vec2(0.006, 0.013)).rg;
	vec2 b = texture(ripple, p * vec2(0.133, 0.310) + TIME * vec2(-0.011, 0.021)).rg;
	vec2 r = (a - 0.5) * 1.1 + (b - 0.5) * 0.9;
	float calm = 1.0 / (1.0 + far * 0.020);
	vec3 n = normalize(vec3(r.x * 0.16 * calm, 1.0, r.y * 0.30 * calm));
	vec3 m = reflect(v, n);
	m.y = abs(m.y) + 0.004;
	float up = clamp(m.y / length(m), 0.0, 1.0);
	vec3 c = mix(low, high, smoothstep(0.03, 0.42, up));
	c = mix(hill, c, smoothstep(0.045, 0.085, up));
	if (m.z < -0.02) {                                        // the town, mirrored
		vec3 h = w + m * ((town_z - w.z) / m.z);
		vec2 uv = vec2((h.x - town_at.x - slide) / town_at.y, 1.0 - (h.y - town_at.z) / town_at.w);
		float along = uv.x;                                   // the shore is this picture and the same turned round
		uv.x = uv.x > 1.0 ? abs(2.0 - uv.x) : abs(uv.x);
		if (along > -0.17 && along < 2.17 && uv.y > 0.0 && uv.y < 0.985) {
			vec4 t = texture(town, uv);
			c = mix(c, t.rgb * town_tint, t.a * 0.86 * smoothstep(-0.17, -0.12, along) * smoothstep(2.17, 2.12, along));
		}
		float into = h.x - slide - (along < 1.0 ? wood_at.x : wood_at.y);
		float whole = wood_at.z * 3.0;
		float tall = 1.0 - (h.y + 1.6) / wood_at.w;
		if (into > 0.0 && into < whole && tall > 0.0 && tall < 0.985) {
			float k = into / wood_at.z;
			float u = fract(k);
			vec4 t = textureLod(wood, vec2(mod(floor(k), 2.0) > 0.5 ? 1.0 - u : u, tall), 1.5);
			float thin = along < 1.0 ? smoothstep(whole, whole - 12.0, into) : smoothstep(0.0, 12.0, into);
			c = mix(c, mix(t.rgb * town_tint, haze, 0.22), t.a * 0.80 * thin);
		}
	}
	float f = 0.10 + 0.90 * pow(1.0 - clamp(dot(-v, n), 0.0, 1.0), 3.0);
	c = mix(deep, c, f);
	// the sun's road: narrow, broken by every ripple, brightest far out
	vec2 to_sun = normalize(sun_dir.xz), go = normalize(v.xz);
	float side = go.x * to_sun.y - go.y * to_sun.x;
	float road = exp(-pow(abs(side + r.x * 0.05) / (0.020 + 0.055 * calm), 1.5)) * step(0.0, dot(to_sun, go));
	float glint = smoothstep(0.44, 0.74, b.y + (a.y - 0.5) * 0.7);
	c += sun_color * glitter * road * (0.10 + 0.95 * glint * smoothstep(8.0, 60.0, far)) * mix(1.0, 0.55, smoothstep(120.0, 380.0, far));
	c = mix(c, haze, smoothstep(90.0, 400.0, far) * 0.85);
	// hulls and the quay: a dark seam, and a broken line of foam that comes and goes
	float edge = 9.0;
	for (int i = 0; i < 4; i++) {
		vec2 q = (w.xz - hulls[i].xz) / max(hulls[i].yw, vec2(0.01));
		float k = pow(pow(abs(q.x), 3.2) + pow(abs(q.y), 3.2), 1.0 / 3.2);
		edge = min(edge, (k - 0.86) * hulls[i].w);
	}
	edge = min(edge, max(abs(w.z - quay.y + 9.0) - 9.0, quay.x - w.x));
	if (edge < 1.6) {
		c *= mix(0.42, 1.0, smoothstep(0.0, 1.5, edge));
		float line = smoothstep(0.30, 0.10, abs(edge - 0.20 - (a.x - 0.5) * 0.7));
		c = mix(c, low * 0.96 + 0.05, line * smoothstep(0.50, 0.62, b.y) * 0.55);
	}
	c *= mix(1.0, 0.42, smoothstep(2.5, 11.0, w.z));          // the near water is almost black
	ALBEDO = c;
}
