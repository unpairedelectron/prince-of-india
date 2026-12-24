shader_type spatial;
// Thin ink outline (inverted hull), drawn as a next pass behind each surface.
render_mode unshaded, cull_front, depth_draw_opaque;

uniform vec4 ink : source_color = vec4(0.10, 0.06, 0.04, 1.0);
uniform float width = 0.012;

void vertex() {
	// width is in metres whatever the node's scale (imported rigs carry a 100x scale)
	float s = length(MODEL_MATRIX[0].xyz);
	VERTEX += NORMAL * width / max(s, 0.0001);
}

void fragment() {
	ALBEDO = ink.rgb;
}
