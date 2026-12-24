shader_type spatial;
// A pigeon: three flat pieces, the wings beating while it flies.
render_mode diffuse_lambert, specular_disabled, cull_disabled;
varying float flap;
void vertex() {
	flap = INSTANCE_CUSTOM.x;
	float side = sign(VERTEX.x) * smoothstep(0.02, 0.05, abs(VERTEX.x));
	float beat = sin(TIME * 26.0 + INSTANCE_CUSTOM.y * 40.0) * 0.95 + 0.15;
	float span = abs(VERTEX.x) - 0.03;
	if (side != 0.0) {
		vec2 open = vec2(cos(beat), sin(beat)) * span;
		vec2 shut = vec2(0.25, -0.12) * span;
		vec2 o = mix(shut, open, flap);
		VERTEX.x = side * (0.03 + o.x);
		VERTEX.y += o.y;
	}
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
}
