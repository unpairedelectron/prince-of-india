// Lines of speed drawn in from the border of the picture, and for a moment the whole picture
// in two inks, as a drawn film shows the blow that counts. One held moment, never a flicker.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float lines = 0.0;             // 0..1
uniform float ink = 0.0;               // 0..1
uniform vec2 centre = vec2(0.5, 0.5);
uniform float wide = 2.0;              // of the screen
uniform float beat = 0.0;
uniform vec4 paper : source_color = vec4(1.0, 0.90, 0.68, 1.0);
uniform vec4 dark : source_color = vec4(0.16, 0.02, 0.03, 1.0);

float h1(float n) { return fract(sin(n * 91.7 + 3.1) * 4375.85); }

void fragment() {
	vec2 d = (UV - centre) * vec2(wide, 1.0);
	float r = length(d);
	float an = atan(d.y, d.x) / 6.28318 + 0.5;
	float line = 0.0;
	for (int i = 0; i < 2; i++) {
		float n = 90.0 + 70.0 * float(i);
		float id = floor(an * n);
		float k = h1(id + beat * 17.0 + float(i) * 40.0);
		float from = 0.62 + 0.55 * k;
		float thick = clamp((r - from) * 1.1, 0.0, 0.42);
		float off = abs(fract(an * n) - 0.5);
		line = max(line, step(0.55, k) * (1.0 - smoothstep(thick - 0.05, thick + 0.02, off)) * step(from, r));
	}
	vec3 pic = texture(screen, SCREEN_UV).rgb;
	float lum = dot(pic, vec3(0.3, 0.55, 0.15));
	vec3 two = mix(dark.rgb, paper.rgb, smoothstep(0.30, 0.36, lum));
	two = mix(two, mix(dark.rgb, paper.rgb, 0.35), 0.0);
	vec3 c = mix(pic, two, ink);
	c = mix(c, mix(paper.rgb, dark.rgb, ink), line * lines);
	COLOR = vec4(c, 1.0);
}
