shader_type spatial;
// Clear figures (Settings): the figure once more, a little larger and in one
// colour, so that a bright edge stands round him. As wide far away as near.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 colour : source_color = vec3(0.2, 0.7, 1.0);
uniform float wide = 2.6;         // points on a picture 720 high

void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 n = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v.xyz += n * wide * -v.z / (360.0 * abs(PROJECTION_MATRIX[1][1]));
	POSITION = PROJECTION_MATRIX * v;
	// sorted behind all of him: it shows only where he ends, never on his chest or his face
	vec4 b = PROJECTION_MATRIX * (v - vec4(0.0, 0.0, 0.9, 0.0));
	POSITION.z = b.z / b.w * POSITION.w;
}

void fragment() {
	ALBEDO = colour;
}
