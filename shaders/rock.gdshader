shader_type spatial;
// Sandstone boulders: scanned texture, shading baked in vertex colour, dust on top.
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 dust : source_color = vec3(0.80, 0.58, 0.34);
uniform float grey = 0.0;          // wet slate instead of dry sandstone
varying float up;

void vertex() {
	up = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
}

void fragment() {
	vec3 c = texture(tex, UV).rgb * tint;
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(0.96, 1.0, 1.04), grey);
	c = mix(c, dust, smoothstep(0.55, 1.0, up) * 0.45);
	ALBEDO = c * COLOR.r * 1.2;
	NORMAL_MAP = texture(nrm, UV).rgb;
	ROUGHNESS = 1.0;
}
