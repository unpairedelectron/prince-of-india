shader_type canvas_item;
// The painted land, washed with the colour of whoever holds it.
uniform vec2 aspect = vec2(2.249, 1.0);
uniform int count = 0;
uniform vec2 at[8];
uniform float side[8];              // -1 Mughal, 1 Mewar, 0 nobody
uniform float size[8];              // how far the hold reaches; grows when a place is won
uniform vec3 mewar : source_color = vec3(0.70, 0.13, 0.07);
uniform vec3 mughal : source_color = vec3(0.10, 0.27, 0.19);

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	vec2 p = UV * aspect;
	float n = (noise(p * 14.0) - 0.5) * 0.050 + (noise(p * 46.0) - 0.5) * 0.018;
	float red = -1.0, green = -1.0;  // how deep inside each side's land
	for (int i = 0; i < count; i++) {
		float d = size[i] - distance(p, at[i]) + n;
		if (side[i] > 0.5) red = max(red, d);
		else if (side[i] < -0.5) green = max(green, d);
	}
	float px = fwidth(p.x) * 1.5 + 0.0008;
	float r = smoothstep(-px, px, red) * step(green, red);
	float g = smoothstep(-px, px, green) * step(red, green);
	float lum = dot(c, vec3(0.35, 0.5, 0.15));
	c = mix(c, mewar * (0.35 + lum * 1.35), r * 0.44);
	c = mix(c, mughal * (0.45 + lum * 1.5), g * 0.42);
	// an inked line along each border, darker colour bleeding inwards
	float er = exp(-abs(red) / 0.0035) + 0.45 * r * exp(-red / 0.016);
	float eg = exp(-abs(green) / 0.0035) + 0.45 * g * exp(-green / 0.016);
	c = mix(c, mewar * 0.62, clamp(er, 0.0, 1.0) * 0.8 * step(green, red + 0.004));
	c = mix(c, mughal * 0.62, clamp(eg, 0.0, 1.0) * 0.8 * step(red, green + 0.004));
	// cloud shadow drifting over the hills
	float s = smoothstep(0.52, 0.78, noise(p * 2.6 + vec2(TIME * 0.018, TIME * 0.006)) * 0.7 + noise(p * 6.0 + TIME * 0.02) * 0.3);
	c *= 1.0 - 0.20 * s;
	vec2 v = SCREEN_UV - 0.5;
	c = mix(c, vec3(0.09, 0.04, 0.08), smoothstep(0.32, 0.80, length(v * vec2(1.0, 1.15))) * 0.75);
	COLOR = vec4(c, 1.0);
}
