shader_type spatial;
// Character shading: texture x vertex colour, soft wrapped sunlight, cool
// shadows and a warm rim from the low sun so figures read against the land.
render_mode specular_disabled, cull_back;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform bool vertex_tint = false;
uniform vec3 rim_color : source_color = vec3(1.0, 0.72, 0.42);
uniform float rim_strength = 1.5;
uniform float metal = 0.0;
// Trousers and coat-tails under a skirt (marked by tailor.py: 32 is taken off
// UV.x) are sorted this many metres further away, so that a rising knee does
// not come through the cloth. 0 in the saddle, where the skirt is parted.
uniform float tuck = 0.14;
uniform float live = 0.0;         // 1 in the chapters with photographed land: rim light, reflections and relief are drawn
uniform int kind = 0;             // 0 plain, 1 cotton, 2 steel and gilt (hide where it is dark and brown), 3 skin, 4 the hide of an elephant
uniform float weave = 0.0;        // how strongly the picture's light and dark stand up as relief: thread, rings, chased steel

#include "surface.gdshaderinc"

varying float high;               // above his feet
varying float hide;
varying float worn;

void vertex() {
	high = VERTEX.y;
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * v;
	if (UV.x < -20.0) {
		UV.x += 32.0;
		vec4 b = PROJECTION_MATRIX * (v - vec4(0.0, 0.0, tuck, 0.0));
		POSITION.z = b.z / b.w * POSITION.w;
	}
}

void fragment() {
	vec3 c = albedo.rgb * texture(albedo_tex, UV).rgb;
	if (vertex_tint) c *= COLOR.rgb;
	hide = 0.0;
	worn = 0.5;
	float met = metal;
	if (live > 0.0) {
		float h = dot(c, vec3(0.35, 0.5, 0.15)) * weave * 0.012;
		if (kind == 1) {
			float a = texture(surf, UV * 0.75).r, b = texture(surf, UV * 0.21 + 0.37).r;
			c = cotton(c, a, b, high);
			h += a * 0.020 + b * 0.012;
		} else if (kind == 2) {
			float top = max(c.r, max(c.g, c.b)), low = min(c.r, min(c.g, c.b));
			hide = smoothstep(0.35, 0.55, (top - low) / max(top, 0.001)) * smoothstep(0.30, 0.20, top);
			vec4 t = texture(surf, UV * 2.0);
			worn = mix(t.g, t.b, hide);
			met = metal * (1.0 - hide);
			h += mix(t.g * 0.0009, t.b * 0.0045, hide);
			// old gilding is browner than new, worn hide greyer
			c *= mix(mix(0.55, 1.05, t.g) * vec3(0.96, 0.92, 0.90), vec3(mix(0.7, 2.1, t.b)), hide);
		} else if (kind == 3) {
			worn = texture(surf, UV * 5.0).a;
			c *= mix(vec3(0.86, 0.79, 0.75), vec3(0.96, 0.90, 0.86), worn);
			c = mix(c, vec3(dot(c, vec3(0.4, 0.45, 0.15))), 0.20);
			h += worn * 0.0006;
		} else if (kind == 4) {           // dry, grey, folded all over
			float a = texture(surf, UV * 1.3).b, b = texture(surf, UV * 0.3 + 0.2).r;
			c = mix(c, vec3(dot(c, vec3(0.3, 0.5, 0.2))), 0.45) * mix(0.72, 1.10, a) * mix(0.80, 1.10, b);
			c = mix(c, road * 0.55, 0.30 * b * smoothstep(2.4, 0.2, high));
			h += a * 0.016;
		}
		NORMAL = raised(NORMAL, VERTEX, h);
	}
	ALBEDO = c * (1.0 - mix(0.35, 0.62, live) * met);
	ROUGHNESS = 1.0;
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float rim = f * f * f * smoothstep(-0.3, 0.7, dot(NORMAL, up) - NORMAL.x * 0.6);
	vec3 e = rim_color * rim * rim_strength * (c + 0.12) * (kind == 3 ? 0.7 : 1.0);
	if (metal > 0.0) {
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		e += c * mirrored(r, 1.0 - worn) * met * 0.72;
		e += mirrored(r, 1.0) * hide * (0.015 + 0.10 * f * f) * worn;
	}
	e += c * vec3(0.060, 0.056, 0.070);       // the open sky fills his shaded side: dark cloth keeps its folds
	EMISSION = e * live;
}

void light() {
	float raw = dot(NORMAL, LIGHT);
	float shade = mix(0.35, 1.0, ATTENUATION);
	vec3 lit = vec3(clamp(raw * 0.72 + 0.28, 0.0, 1.0));
	if (live > 0.0 && kind == 3) {
		// light goes a little way into skin and comes out red at the edge of the shadow
		lit = clamp((raw + vec3(0.36, 0.26, 0.22)) / vec3(1.36, 1.26, 1.22), 0.0, 1.0);
	}
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit * shade;
	float n = max(dot(NORMAL, normalize(VIEW + LIGHT)), 0.0);
	if (metal > 0.0) {
		float s = mix(pow(n, 34.0) * 0.5, (pow(n, 90.0) * 1.1 + pow(n, 14.0) * 0.14) * (0.35 + worn), live) * (1.0 - hide);
		s += hide * pow(n, 18.0) * 0.10 * worn;
		SPECULAR_LIGHT += LIGHT_COLOR * s * metal * ATTENUATION;
	} else if (live > 0.0 && kind == 3) {
		SPECULAR_LIGHT += LIGHT_COLOR * (pow(n, 22.0) * 0.075 * (0.4 + worn) + pow(n, 70.0) * 0.05) * ATTENUATION;
	}
}
