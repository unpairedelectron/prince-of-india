shader_type spatial;
// Cloak: painted.gdshader plus cloth motion. UV.y = 1 at the shoulders, 0 at the hem (as imported).
// `stream` (0..1) lifts the cloth back and up with speed.
// Shading: texture x vertex colour, soft wrapped sunlight, cool
// shadows and a warm rim from the low sun so figures read against the land.
render_mode specular_disabled, cull_disabled;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform bool vertex_tint = false;
uniform vec3 rim_color : source_color = vec3(1.0, 0.72, 0.42);
uniform float rim_strength = 0.55;
uniform float metal = 0.0;

uniform float stream = 0.0;
uniform float near_side = 1.0;   // which edge faces the camera, so we see cloth and not its rim

void vertex() {
	float k = 1.0 - UV.y;            // 0 where it is pinned, 1 at the free edge
	float t = TIME * mix(1.8, 9.0, stream);
	float wave = sin(t - k * 5.0 + UV.x * 2.0) * 0.6 + sin(t * 1.7 - k * 9.0 + UV.x * 5.0) * 0.4;
	float len = k * 1.02;
	// the cloth bends more and more along its length instead of swinging like a board
	float a = max(stream, 0.02) * 2.0;
	float back = (1.0 - cos(a * k)) / a * 1.02;
	float drop = sin(a * k) / a * 1.02;
	VERTEX.y += len - drop;
	VERTEX.z -= back;
	VERTEX.y += (wave * mix(0.0, 0.13, stream) + VERTEX.x * near_side * stream * 0.9) * k;
	VERTEX.z -= abs(wave) * k * mix(0.03, 0.07, stream);
	VERTEX.x += wave * k * 0.03;
}

void fragment() {
	vec3 c = albedo.rgb * texture(albedo_tex, UV).rgb;
	if (vertex_tint) c *= COLOR.rgb;
	ALBEDO = c * (1.0 - 0.35 * metal);
	ROUGHNESS = 1.0;
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	if (!FRONT_FACING) ALBEDO *= 0.55;
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float rim = f * f * f * smoothstep(-0.3, 0.7, dot(NORMAL, up) - NORMAL.x * 0.6);
	vec3 e = rim_color * rim * rim_strength * (c + 0.12);
	if (metal > 0.0) {
		// polished steel: a cheap fake of the bright horizon in the dusk sky
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float band = smoothstep(-0.25, 0.12, r.y) * (1.0 - 0.55 * smoothstep(0.12, 0.8, r.y));
		e += c * mix(vec3(0.16, 0.12, 0.12), vec3(1.05, 0.82, 0.58), band) * metal * 0.75;
	}
}

void light() {
	float ndl = dot(NORMAL, LIGHT) * 0.72 + 0.28;
	float lit = clamp(ndl, 0.0, 1.0);
	lit *= mix(0.35, 1.0, ATTENUATION);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit;
	if (metal > 0.0) {
		float s = pow(max(dot(NORMAL, normalize(VIEW + LIGHT)), 0.0), 34.0);
		SPECULAR_LIGHT += LIGHT_COLOR * s * metal * 0.5 * ATTENUATION;
	}
}
