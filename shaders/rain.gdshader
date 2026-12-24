shader_type canvas_item;
// Rain between the eye and the scene: two sheets of fine streaks, one near, one far.
render_mode unshaded;

uniform float amount = 0.0;
uniform float slant = 0.10;
uniform float wide = 2.0;          // picture width over height
uniform vec3 tone : source_color = vec3(0.80, 0.87, 0.92);

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.13);
}

float sheet(vec2 uv, float cols, float rows, float speed) {
	uv.x += uv.y * slant;
	float c = floor(uv.x * cols);
	float r = hash(vec2(c, 7.0));
	float y = uv.y * rows - TIME * speed * (0.85 + 0.3 * r) + r * 13.0;
	float q = hash(vec2(c, mod(floor(y), 512.0)));
	float x = abs(fract(uv.x * cols) - 0.3 - 0.4 * q);
	float f = fract(y);
	return step(0.45, q) * smoothstep(0.10, 0.0, x) * smoothstep(0.0, 0.7, f) * smoothstep(1.0, 0.85, f);
}

void fragment() {
	vec2 uv = vec2(UV.x * wide, UV.y);
	float near = sheet(uv, 34.0, 2.2, 5.2);
	float far = sheet(uv + vec2(3.7, 0.0), 78.0, 4.4, 7.6);
	COLOR = vec4(tone, amount * (near * 0.24 + far * 0.17));
}
