shader_type spatial;
// Waving banner cloth: wave grows from the pole (UV.x = 0) to the free edge.
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform vec4 color : source_color = vec4(0.9, 0.45, 0.1, 1.0);
uniform vec4 emblem : source_color = vec4(1.0, 0.85, 0.4, 1.0);
uniform float phase = 0.0;

void vertex() {
	float k = UV.x;
	float w = sin(TIME * 4.0 + phase - UV.x * 6.0) * 0.18 * k + sin(TIME * 7.3 + phase + UV.y * 3.0) * 0.04 * k;
	VERTEX.z += w;
	VERTEX.y -= k * k * 0.12;
}

void fragment() {
	vec3 c = color.rgb;
	// a sun disc emblem and a hem stripe
	float d = distance(UV, vec2(0.45, 0.5));
	c = mix(c, emblem.rgb, smoothstep(0.17, 0.15, d) * (1.0 - smoothstep(0.08, 0.06, d) * 0.6));
	c = mix(c, emblem.rgb, step(0.9, UV.y));
	float shade = 0.85 + 0.15 * sin(TIME * 4.0 + phase - UV.x * 6.0);
	ALBEDO = c * shade;
	ROUGHNESS = 0.9;
}
