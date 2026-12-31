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
uniform float rim_strength = 0.85;

uniform float live = 0.0;
#include "surface.gdshaderinc"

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
	// it hangs against the skirt of the coat: sorted a hand's breadth nearer, so the skirt does not come through in specks
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * v;
	// (looked at from behind, on a ladder, nothing else is in front of it: well over the coat)
	float behind = smoothstep(0.3, 0.9, normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, -1.0, 0.0)).xyz).z);
	vec4 n = PROJECTION_MATRIX * (v + vec4(0.0, 0.0, mix(0.09, 0.40, behind) * k, 0.0));
	POSITION.z = n.z / n.w * POSITION.w;
}

void fragment() {
	vec3 c = albedo.rgb * texture(albedo_tex, UV).rgb;
	if (vertex_tint) c *= COLOR.rgb;
	vec3 e = vec3(0.0);
	if (!FRONT_FACING) c *= 0.55;
	if (live > 0.0) {
		float a = texture(surf, UV * vec2(1.1, 0.8)).r, b = texture(surf, UV * 0.3 + 0.1).r;
		c = cotton(c, a, b, UV.y * 1.1 + 0.15);
		NORMAL = raised(NORMAL, VERTEX, a * 0.028 + b * 0.02);
		float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
		e = rim_color * f * f * f * smoothstep(-0.3, 0.7, dot(NORMAL, up) - NORMAL.x * 0.6) * rim_strength * (c + 0.06);
	}
	ALBEDO = c;
	EMISSION = e;
	ROUGHNESS = 1.0;
}

void light() {
	float lit = clamp(dot(NORMAL, LIGHT) * 0.72 + 0.28, 0.0, 1.0) * mix(0.35, 1.0, ATTENUATION);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit;
}
